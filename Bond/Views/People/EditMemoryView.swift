//
//  EditMemoryView.swift
//  Bond
//
//  Edit things to remember about a person
//

import SwiftUI
import SwiftData
import PhotosUI

struct EditMemoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @FocusState private var isTextFocused: Bool

    @Bindable var memory: Memory

    @State private var selectedType: MemoryType
    @State private var text: String
    @State private var selectedTags: Set<String>
    @State private var showTypeSelector = false
    @State private var photosData: [Data]
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var isLoadingPhotos = false
    @State private var previewingPhotoIndex: Int?

    init(memory: Memory) {
        self.memory = memory
        _selectedType = State(initialValue: memory.type)
        _text = State(initialValue: memory.text)
        _selectedTags = State(initialValue: Set(memory.tags))
        _photosData = State(initialValue: memory.photosData)
    }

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

                        // Last updated
                        Text(memory.updatedAt.formatted(date: .abbreviated, time: .omitted))
                            .font(.bondCaption)
                            .foregroundColor(.bondTextMuted)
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
                                TextEditor(text: $text)
                                    .font(.system(size: 17))
                                    .foregroundColor(.white)
                                    .scrollContentBackground(.hidden)
                                    .focused($isTextFocused)
                                    .frame(minHeight: 200)
                                    .onChange(of: text) { oldValue, newValue in
                                        handleTextChange(oldValue: oldValue, newValue: newValue)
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
            .navigationTitle("Edit")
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
            .fullScreenCover(item: Binding(
                get: { previewingPhotoIndex.map { PhotoViewerItem(index: $0) } },
                set: { previewingPhotoIndex = $0?.index }
            )) { item in
                PhotoViewerView(photosData: photosData, initialIndex: item.index)
            }
            .onAppear {
                isTextFocused = true
            }
        }
        .preferredColorScheme(.dark)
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
        memory.type = selectedType
        memory.text = text.trimmingCharacters(in: .whitespaces)
        memory.tags = Array(selectedTags)
        memory.photosData = photosData
        memory.updatedAt = Date()

        try? modelContext.save()
        haptic(.success)
        dismiss()
    }
}

#Preview {
    EditMemoryView(memory: Memory.preview)
        .modelContainer(for: [Person.self, Memory.self, ImportantDate.self], inMemory: true)
}
