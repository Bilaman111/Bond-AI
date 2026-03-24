//
//  AddMemoryView.swift
//  Bond
//
//  Add things to remember about a person
//

import SwiftUI
import PhotosUI

struct AddMemoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var celebrationManager: CelebrationManager
    @FocusState private var isTextFocused: Bool

    let person: Person

    @State private var selectedType: MemoryType = .note
    @State private var text = ""
    @State private var selectedTags: Set<String> = []
    @State private var showTypeSelector = false
    @State private var photosData: [Data] = []
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var isLoadingPhotos = false
    @State private var previewingPhotoIndex: Int?

    private var isValid: Bool {
        !text.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Type selector button
                    HStack {
                        Button {
                            haptic(.light)
                            showTypeSelector = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: selectedType.icon)
                                    .foregroundColor(selectedType.color)
                                Text(selectedType.displayName)
                                    .font(.bondSubhead)
                                    .foregroundColor(.white)
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 12))
                                    .foregroundColor(.bondTextMuted)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.bondCard)
                            .clipShape(Capsule())
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                    // Main content area - scrollable with text and inline photos
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 0) {
                                // Inline photos at top - Apple Notes style
                                if !photosData.isEmpty || isLoadingPhotos {
                                    inlinePhotosSection
                                        .padding(.horizontal, 16)
                                        .padding(.top, 16)
                                }

                                // Text editor below photos - write underneath
                                ZStack(alignment: .topLeading) {
                                    TextEditor(text: $text)
                                        .font(.system(size: 17))
                                        .foregroundColor(.white)
                                        .scrollContentBackground(.hidden)
                                        .focused($isTextFocused)
                                        .frame(minHeight: 200)
                                        .onChange(of: text) { oldValue, newValue in
                                            handleTextChange(oldValue: oldValue, newValue: newValue)
                                        }

                                    // Placeholder when empty
                                    if text.isEmpty {
                                        Text(photosData.isEmpty ? placeholderText : "Add a caption or notes...")
                                            .font(.system(size: 17))
                                            .foregroundColor(.bondTextMuted)
                                            .padding(.horizontal, 5)
                                            .padding(.top, 8)
                                            .allowsHitTesting(false)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.top, photosData.isEmpty ? 16 : 12)
                                .id("textEditor")
                            }
                        }
                        .onTapGesture {
                            isTextFocused = true
                        }
                    }
                    .frame(maxHeight: .infinity)

                    // Formatting toolbar
                    formattingToolbar

                    // Tags bar at bottom
                    tagsBar
                }
            }
            .onChange(of: selectedPhotos) { _, newValue in
                loadPhotos(from: newValue)
            }
            .fullScreenCover(item: Binding(
                get: { previewingPhotoIndex.map { PhotoViewerItem(index: $0) } },
                set: { previewingPhotoIndex = $0?.index }
            )) { item in
                PhotoViewerView(photosData: photosData, initialIndex: item.index)
            }
            .navigationTitle("Add Memory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.bondTextSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveMemory()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(isValid ? .bondAccentTeal : .bondTextMuted)
                    .disabled(!isValid)
                }
            }
            .sheet(isPresented: $showTypeSelector) {
                BouncySheetContent {
                    TypeSelectorSheet(selectedType: $selectedType)
                }
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(32)
            }
            .onAppear {
                isTextFocused = true
            }
        }
        .preferredColorScheme(.dark)
    }

    private var placeholderText: String {
        switch selectedType {
        case .preference:
            return "What do they love?\n\nExamples:\n• \"Oat milk latte, extra hot\"\n• \"Allergic to shellfish\"\n• \"Loves hiking and true crime podcasts\""
        case .note:
            return "Things you don't want to forget...\n\nExamples:\n• \"Their dog's name is Max\"\n• \"Met them at Sarah's wedding\"\n• \"Hates surprise parties\""
        case .giftIdea:
            return "Gift ideas they'd actually love...\n\nExamples:\n• \"Wants a Kindle Paperwhite\"\n• \"Mentioned loving that candle brand\"\n• \"Collects vintage vinyl records\""
        case .conversationTopic:
            return "Things to bring up next time...\n\nExamples:\n• \"Ask how their job interview went\"\n• \"Follow up on their mom's surgery\"\n• \"They wanted book recommendations\""
        }
    }

    // MARK: - Inline Photos Section (Apple Notes style)
    private var inlinePhotosSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Loading indicator
            if isLoadingPhotos {
                HStack {
                    BouncingDotsLoader(dotSize: 6)
                    Text("Adding photos...")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }
                .padding(.vertical, 8)
            }

            // Photo grid - inline with content
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 8),
                GridItem(.flexible(), spacing: 8)
            ], spacing: 8) {
                ForEach(Array(photosData.enumerated()), id: \.offset) { index, data in
                    if let uiImage = UIImage(data: data) {
                        ZStack(alignment: .topTrailing) {
                            // Tappable photo for preview
                            Button {
                                haptic(.light)
                                previewingPhotoIndex = index
                            } label: {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(height: 120)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }

                            // Delete button
                            Button {
                                haptic(.light)
                                withAnimation(.smoothSpring) {
                                    if index < photosData.count {
                                        photosData.remove(at: index)
                                    }
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(.white)
                                    .background(Circle().fill(Color.black.opacity(0.5)))
                            }
                            .padding(6)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Formatting Toolbar
    private var formattingToolbar: some View {
        HStack(spacing: 4) {
            // Title/Header
            FormatButton(icon: "textformat.size.larger", label: "Title") {
                insertAtNewLine("# ")
            }

            // Bold
            FormatButton(icon: "bold", label: "Bold") {
                wrapSelection(with: "**")
            }

            Divider()
                .frame(height: 24)
                .background(Color.bondBorder)

            // Bullet list
            FormatButton(icon: "list.bullet", label: "Bullet") {
                insertAtNewLine("• ")
            }

            // Numbered list
            FormatButton(icon: "list.number", label: "Number") {
                insertNumberedItem()
            }

            // Checklist
            FormatButton(icon: "checklist", label: "Check") {
                insertAtNewLine("☐ ")
            }

            Divider()
                .frame(height: 24)
                .background(Color.bondBorder)

            // Photo picker button
            PhotosPicker(
                selection: $selectedPhotos,
                maxSelectionCount: 10,
                matching: .images
            ) {
                Image(systemName: "photo")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
            }

            Spacer()

            // Dismiss keyboard
            Button {
                isTextFocused = false
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
                    .font(.system(size: 18))
                    .foregroundColor(.bondTextMuted)
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.bondCard)
    }

    // MARK: - Load Photos
    private func loadPhotos(from items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }

        isLoadingPhotos = true

        Task {
            var newPhotos: [Data] = []

            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    newPhotos.append(data)
                }
            }

            await MainActor.run {
                photosData.append(contentsOf: newPhotos)
                selectedPhotos = []
                isLoadingPhotos = false
                haptic(.success)
            }
        }
    }

    // MARK: - Tags Bar
    private var tagsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Memory.predefinedTags, id: \.self) { tag in
                    Button {
                        haptic(.light)
                        if selectedTags.contains(tag) {
                            selectedTags.remove(tag)
                        } else {
                            selectedTags.insert(tag)
                        }
                    } label: {
                        Text(tag)
                            .font(.bondCaption)
                            .foregroundColor(selectedTags.contains(tag) ? .black : .bondTextSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(selectedTags.contains(tag) ? Color.white : Color.bondCard)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(Color.bondBackground)
    }

    // MARK: - Formatting Actions
    private func insertAtNewLine(_ prefix: String) {
        haptic(.light)
        if text.isEmpty {
            text = prefix
        } else if text.hasSuffix("\n") {
            text += prefix
        } else {
            text += "\n" + prefix
        }
    }

    private func insertNumberedItem() {
        haptic(.light)
        // Count existing numbered items to determine next number
        let lines = text.components(separatedBy: "\n")
        var nextNumber = 1

        for line in lines.reversed() {
            if let match = line.range(of: #"^(\d+)\. "#, options: .regularExpression) {
                if let num = Int(line[match].dropLast(2)) {
                    nextNumber = num + 1
                    break
                }
            }
        }

        insertAtNewLine("\(nextNumber). ")
    }

    private func wrapSelection(with marker: String) {
        haptic(.light)
        // For simplicity, just add markers at cursor position
        // In a full implementation, you'd wrap selected text
        text += marker + marker
    }

    // MARK: - Auto-continue Lists (Notes-like behavior)
    private func handleTextChange(oldValue: String, newValue: String) {
        // Only process if user added a newline
        guard newValue.count > oldValue.count,
              newValue.hasSuffix("\n") || (newValue.last == "\n" && !oldValue.hasSuffix("\n")) else {
            return
        }

        let lines = newValue.components(separatedBy: "\n")
        guard lines.count >= 2 else { return }

        // Get the line before the new empty line
        let previousLineIndex = lines.count - 2
        let previousLine = lines[previousLineIndex]

        // Check if previous line is an empty list item (just the prefix)
        let emptyBullet = previousLine == "• " || previousLine == "- " || previousLine == "•" || previousLine == "-"
        let emptyCheckbox = previousLine == "☐ " || previousLine == "☑ " || previousLine == "☐" || previousLine == "☑"
        let isEmptyNumberedItem = isEmptyNumberedLine(previousLine)

        if emptyBullet || emptyCheckbox || isEmptyNumberedItem {
            // Remove the empty list item - go back to plain text
            var newLines = lines
            newLines[previousLineIndex] = ""
            text = newLines.joined(separator: "\n")
            return
        }

        // Check if previous line starts with a list prefix and continue it
        if previousLine.hasPrefix("• ") || previousLine.hasPrefix("- ") {
            // Continue bullet list
            text = newValue + "• "
        } else if previousLine.hasPrefix("☐ ") || previousLine.hasPrefix("☑ ") {
            // Continue checklist
            text = newValue + "☐ "
        } else if let nextNumber = extractNumberFromLine(previousLine) {
            // Continue numbered list
            text = newValue + "\(nextNumber + 1). "
        }
    }

    /// Check if line is just a number prefix with no content (e.g., "1. " or "1.")
    private func isEmptyNumberedLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        // Match patterns like "1.", "1. ", "12.", "12. "
        return trimmed.range(of: #"^\d+\.?$"#, options: .regularExpression) != nil
    }

    /// Extract the number from a numbered line (e.g., "1. Hello" returns 1)
    private func extractNumberFromLine(_ line: String) -> Int? {
        // Match "1. ", "2. ", "10. ", etc. at the start of the line
        guard let match = line.range(of: #"^(\d+)\. "#, options: .regularExpression) else {
            return nil
        }
        let matchedText = String(line[match]) // e.g., "1. "
        let numberPart = matchedText.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        return Int(numberPart)
    }

    // MARK: - Actions
    private func saveMemory() {
        let memory = Memory(
            type: selectedType,
            text: text.trimmingCharacters(in: .whitespaces),
            tags: Array(selectedTags),
            photos: photosData,
            person: person
        )

        modelContext.insert(memory)

        // Trigger celebration feedback
        celebrationManager.memoryAdded()

        // Prompt for notification permission if we haven't asked yet
        // This catches users who completed onboarding before this feature
        Task {
            if DailyNotificationManager.shared.shouldAskForPermission {
                _ = await DailyNotificationManager.shared.requestPermissionAndEnable()
            }
        }

        dismiss()
    }
}

// MARK: - Format Button
struct FormatButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }
}

// MARK: - Type Selector Sheet
struct TypeSelectorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedType: MemoryType

    var body: some View {
        NavigationStack {
            List {
                ForEach(MemoryType.allCases, id: \.self) { type in
                    Button {
                        selectedType = type
                        haptic(.light)
                        dismiss()
                    } label: {
                        HStack(spacing: 16) {
                            Image(systemName: type.icon)
                                .font(.system(size: 20))
                                .foregroundColor(type.color)
                                .frame(width: 32)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(type.displayName)
                                    .font(.bondSubhead)
                                    .foregroundColor(.primary)

                                Text(typeDescription(for: type))
                                    .font(.bondCaption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if selectedType == type {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.bondAccentTeal)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Note Type")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    private func typeDescription(for type: MemoryType) -> String {
        switch type {
        case .note: return "General notes"
        case .preference: return "Things they like or prefer"
        case .giftIdea: return "Gift ideas to remember"
        case .conversationTopic: return "Things to talk about"
        }
    }
}

// MARK: - Flow Layout
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.width ?? 0, subviews: subviews, spacing: spacing)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x,
                                       y: bounds.minY + result.positions[index].y),
                          proposal: .unspecified)
        }
    }

    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var currentX: CGFloat = 0
            var currentY: CGFloat = 0
            var lineHeight: CGFloat = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)

                if currentX + size.width > maxWidth && currentX > 0 {
                    currentX = 0
                    currentY += lineHeight + spacing
                    lineHeight = 0
                }

                positions.append(CGPoint(x: currentX, y: currentY))
                lineHeight = max(lineHeight, size.height)
                currentX += size.width + spacing
            }

            self.size = CGSize(width: maxWidth, height: currentY + lineHeight)
        }
    }
}

#Preview {
    AddMemoryView(person: Person.preview)
}
