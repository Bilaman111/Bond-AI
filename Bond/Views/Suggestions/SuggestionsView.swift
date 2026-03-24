//
//  SuggestionsView.swift
//  Bond
//
//  AI-powered suggestions for a person
//

import SwiftUI
import PhotosUI

struct SuggestionsView: View {
    @Environment(\.dismiss) private var dismiss
    private var suggestionService: SuggestionService { SuggestionService.shared }
    private var locationService: LocationService { LocationService.shared }
    @Environment(\.modelContext) private var modelContext

    let person: Person
    let initialCategory: SuggestionCategory?

    @State private var selectedCategory: SuggestionCategory

    init(person: Person, initialCategory: SuggestionCategory? = nil) {
        self.person = person
        self.initialCategory = initialCategory
        self._selectedCategory = State(initialValue: initialCategory ?? .text)
    }
    @State private var suggestions: [Suggestion] = []
    @State private var isLoading = false
    @State private var error: SuggestionError?
    @State private var showingLocationPicker = false

    // Screenshot-based text suggestions
    @State private var selectedScreenshotPhoto: PhotosPickerItem?
    @State private var screenshotData: Data?
    @State private var selectedTone: ChatIntent = .calm
    @State private var isLoadingScreenshot = false

    // Track current request to prevent race conditions
    @State private var currentRequestID: UUID?

    // AI Chat
    @State private var showingAIChat = false
    @State private var floatingButtonPosition: CGPoint = CGPoint(x: UIScreen.main.bounds.width - 50, y: UIScreen.main.bounds.height - 200)

    /// Available categories based on person's gender/relationship
    private var availableCategories: [SuggestionCategory] {
        if person.showMenstrualCycleFeatures {
            return SuggestionCategory.allCases
        } else {
            return SuggestionCategory.allCases.filter { $0 != .periodCare }
        }
    }

    var body: some View {
        ZStack {
            Color.bondBackground
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header
                    headerView

                    // Category selector
                    categorySelector

                    // Title
                    titleSection

                    // Suggestion cards
                    if isLoading {
                        loadingView
                    } else if let error {
                        errorView(error)
                    } else if suggestions.isEmpty {
                        // For text category, don't show allSwipedState - the UI is in titleSection
                        if selectedCategory != .text {
                            allSwipedState
                        }
                    } else {
                        suggestionCardsView
                    }

                    Spacer(minLength: 40)
                }
            }

            // Floating AI Chat Button
            floatingChatButton
        }
        .onAppear {
            // Request location on first appear if using current location
            if locationService.useCurrentLocation && locationService.currentCity.isEmpty {
                locationService.requestLocation()
            }
            // Don't auto-load for text category - need screenshot first
            if selectedCategory != .text {
                loadSuggestions()
            }
        }
        .sheet(isPresented: $showingLocationPicker) {
            BouncySheetContent {
                LocationPickerView(
                    onSelect: { city in
                        locationService.selectCity(city)
                        showingLocationPicker = false
                        if selectedCategory == .date {
                            loadSuggestions()
                        }
                    },
                    onUseCurrentLocation: {
                        locationService.useDeviceLocation()
                        showingLocationPicker = false
                        if selectedCategory == .date {
                            loadSuggestions()
                        }
                    }
                )
            }
            .presentationCornerRadius(32)
        }
        .sheet(isPresented: $showingAIChat) {
            AIChatSheet(
                person: person,
                category: selectedCategory,
                isPresented: $showingAIChat
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(32)
        }
    }

    // MARK: - Floating Chat Button
    private var floatingChatButton: some View {
        GeometryReader { geometry in
            ZStack {
                // Outer glow
                Circle()
                    .fill(selectedCategory.cardBackgroundColor.opacity(0.3))
                    .frame(width: 72, height: 72)
                    .blur(radius: 8)

                // Main button
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [selectedCategory.cardBackgroundColor, selectedCategory.cardBackgroundColor.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)
                    .shadow(color: selectedCategory.cardBackgroundColor.opacity(0.5), radius: 16, x: 0, y: 8)
                    .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)

                Image(systemName: "sparkles")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(.white)
            }
            .position(floatingButtonPosition)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        // Constrain to screen bounds with padding
                        let newX = min(max(value.location.x, 40), geometry.size.width - 40)
                        let newY = min(max(value.location.y, 100), geometry.size.height - 100)
                        floatingButtonPosition = CGPoint(x: newX, y: newY)
                    }
                    .onEnded { value in
                        // Snap to nearest edge
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            let midX = geometry.size.width / 2
                            if floatingButtonPosition.x < midX {
                                floatingButtonPosition.x = 50
                            } else {
                                floatingButtonPosition.x = geometry.size.width - 50
                            }
                        }
                    }
            )
            .onTapGesture {
                haptic(.medium)
                showingAIChat = true
            }
            .onAppear {
                // Set initial position based on actual geometry
                floatingButtonPosition = CGPoint(
                    x: geometry.size.width - 50,
                    y: geometry.size.height - 150
                )
            }
        }
        .pulse(scale: 1.08, duration: 2.0)
    }

    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20))
                    .foregroundColor(.bondTextSecondary)
            }

            Spacer()

            HStack(spacing: 12) {
                PersonAvatar(person: person, size: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text("For \(person.name)")
                        .font(.bondHeadline)
                        .foregroundColor(.white)

                    Text(person.relationshipType.displayName)
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }
            }

            Spacer()

            Button {
                // Settings
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 20))
                    .foregroundColor(.bondTextSecondary)
                    .frame(width: 40, height: 40)
                    .background(Color.bondCard)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Category Selector
    private var categorySelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(availableCategories, id: \.self) { category in
                    Button {
                        selectedCategory = category
                        loadSuggestions()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: category.icon)
                                .font(.system(size: 16))

                            Text(category.displayName)
                                .font(.bondSubhead)
                        }
                        .foregroundColor(selectedCategory == category ? .black : .bondTextSecondary)
                        .padding(.horizontal, 20)
                        .frame(height: 44)
                        .background(
                            Capsule()
                                .fill(selectedCategory == category ? Color.bondPrimary : Color.bondCard)
                        )
                        .overlay(
                            Capsule()
                                .stroke(selectedCategory == category ? Color.clear : Color.bondBorder, lineWidth: 1)
                        )
                    }
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.vertical, 16)
    }

    // MARK: - Title Section
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Location picker for date ideas
            if selectedCategory == .date {
                HStack {
                    Button {
                        showingLocationPicker = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 12))
                            Text(locationService.effectiveCity)
                                .font(.bondCaption)
                                .lineLimit(1)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10))
                        }
                        .foregroundColor(.bondTextSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.bondCard)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.bondBorder, lineWidth: 1))
                    }
                    Spacer()
                }
            }

            // Screenshot upload section for text suggestions
            if selectedCategory == .text {
                screenshotUploadSection
            }

            // Subtitle
            if selectedCategory == .date {
                Text("Date ideas in your city")
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
            } else if selectedCategory != .text {
                Text(selectedCategory.subtitle)
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
            }

        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
    }

    // MARK: - Screenshot Upload Section
    private var screenshotUploadSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Screenshot upload area
            PhotosPicker(
                selection: $selectedScreenshotPhoto,
                matching: .screenshots
            ) {
                screenshotPreviewContent
            }
            .onChange(of: selectedScreenshotPhoto) { _, newValue in
                loadScreenshot(from: newValue)
            }

            // Tone selector
            VStack(alignment: .leading, spacing: 8) {
                Text("RESPONSE TONE")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
                    .textCase(.uppercase)
                    .tracking(1.5)

                HStack(spacing: 8) {
                    ForEach(ChatIntent.allCases, id: \.self) { tone in
                        Button {
                            haptic(.light)
                            selectedTone = tone
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: tone.icon)
                                    .font(.system(size: 12))
                                Text(tone.displayName)
                                    .font(.bondCaption)
                            }
                            .foregroundColor(selectedTone == tone ? .black : .bondTextSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(selectedTone == tone ? tone.color : Color.bondCard)
                            )
                            .overlay(
                                Capsule()
                                    .stroke(selectedTone == tone ? Color.clear : Color.bondBorder, lineWidth: 1)
                            )
                        }
                    }
                }
            }

            // Generate button - always visible
            Button {
                haptic(.medium)
                loadSuggestions()
            } label: {
                Text("Get reply suggestions")
                    .font(.bondSubhead)
                    .foregroundColor(screenshotData != nil ? .white : .bondTextMuted)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        screenshotData != nil
                            ? AnyShapeStyle(LinearGradient(
                                colors: [selectedTone.color, selectedTone.color.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                            : AnyShapeStyle(Color.bondCard)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(screenshotData != nil ? Color.clear : Color.bondBorder, lineWidth: 1)
                    )
            }
            .disabled(screenshotData == nil)
            .premiumButton(scale: 0.97)
        }
    }

    @ViewBuilder
    private var screenshotPreviewContent: some View {
        if isLoadingScreenshot {
            screenshotLoadingView
        } else if let data = screenshotData, let uiImage = UIImage(data: data) {
            screenshotImagePreview(uiImage)
        } else {
            screenshotPlaceholder
        }
    }

    private var screenshotLoadingView: some View {
        VStack(spacing: 12) {
            BouncingDotsLoader(dotSize: 8)
            Text("Loading screenshot...")
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 280)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    private func screenshotImagePreview(_ uiImage: UIImage) -> some View {
        ZStack(alignment: .topTrailing) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.bondAccentTeal, lineWidth: 2)
                )

            // Change button
            HStack(spacing: 4) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 10))
                Text("Change")
                    .font(.bondMicro)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.6))
            .clipShape(Capsule())
            .padding(8)
        }
    }

    private var screenshotPlaceholder: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.bondAccentTeal.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "message.badge.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.bondAccentTeal)
            }

            VStack(spacing: 8) {
                Text("Upload your conversation")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text("Share your last few messages and we'll suggest a thoughtful response")
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }

            // Tap hint
            HStack(spacing: 6) {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 14))
                Text("Tap to select from photos")
                    .font(.bondCaption)
            }
            .foregroundColor(.bondTextMuted.opacity(0.7))
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 280)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, style: StrokeStyle(lineWidth: 1, dash: [8]))
        )
    }

    private func loadScreenshot(from item: PhotosPickerItem?) {
        guard let item = item else { return }

        isLoadingScreenshot = true
        suggestions = []

        Task {
            if let data = try? await item.loadTransferable(type: Data.self) {
                await MainActor.run {
                    screenshotData = data
                    isLoadingScreenshot = false
                    haptic(.success)
                }
            } else {
                await MainActor.run {
                    isLoadingScreenshot = false
                }
            }
        }
    }

    // MARK: - Loading View
    private var loadingView: some View {
        VStack(spacing: 32) {
            // Premium bouncing dots loader
            BouncingDotsLoader(color: .bondAccentTeal, dotSize: 12)

            VStack(spacing: 8) {
                Text("Generating suggestions...")
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text("Crafting personalized ideas for \(person.name)")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: - Error View
    private func errorView(_ error: SuggestionError) -> some View {
        VStack(spacing: 24) {
            Image(systemName: error.icon)
                .font(.system(size: 48))
                .foregroundColor(.bondTextMuted)

            VStack(spacing: 8) {
                Text(error.title)
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text(error.message)
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
            }

            Button {
                loadSuggestions()
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Retry")
                }
                .font(.bondSubhead)
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .frame(height: 48)
                .background(Color.bondCard)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.bondBorder, lineWidth: 1))
            }
        }
        .padding(48)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - All Swiped State
    private var allSwipedState: some View {
        VStack(spacing: 32) {
            Spacer()
                .frame(height: 40)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [selectedCategory.cardBackgroundColor.opacity(0.3), selectedCategory.cardBackgroundColor.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: selectedCategory.icon)
                    .font(.system(size: 50))
                    .foregroundColor(selectedCategory.cardBackgroundColor)
            }

            VStack(spacing: 12) {
                Text("Ready for more \(selectedCategory == .date ? "date ideas" : "gift ideas")?")
                    .font(.bondTitle2)
                    .foregroundColor(.white)

                Text("Tap below to generate fresh suggestions\npersonalized for your connection")
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }

            // Generate more button
            Button {
                haptic(.medium)
                loadSuggestions()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text("Generate Ideas")
                }
                .font(.bondHeadline)
                .foregroundColor(.white)
                .padding(.horizontal, 40)
                .padding(.vertical, 18)
                .background(
                    LinearGradient(
                        colors: [selectedCategory.cardBackgroundColor, selectedCategory.cardBackgroundColor.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(Capsule())
                .shadow(color: selectedCategory.cardBackgroundColor.opacity(0.5), radius: 20, x: 0, y: 10)
            }
            .premiumButton(scale: 0.95)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 350)
        .padding(.horizontal, 24)
    }

    // MARK: - Suggestion Cards (Tinder-style Stack)
    private var suggestionCardsView: some View {
        VStack(spacing: 20) {
            // Cards stack
            ZStack {
                ForEach(Array(suggestions.enumerated().reversed()), id: \.element.id) { index, suggestion in
                    if index < 3 {
                        SwipeableCard(
                            suggestion: suggestion,
                            category: selectedCategory,
                            isTopCard: index == 0,
                            onSwipeLeft: {
                                removeTopCard()
                            },
                            onSwipeRight: {
                                saveSuggestion(suggestions[0])
                                removeTopCard()
                            }
                        )
                        .offset(y: CGFloat(index) * 5)
                        .scaleEffect(1 - CGFloat(index) * 0.02)
                        .zIndex(Double(suggestions.count - index))
                    }
                }
            }

            // Action buttons below card
            if !suggestions.isEmpty {
                swipeActionButtons
                    .padding(.top, 8)
            }
        }
        .padding(.bottom, 20)
    }

    // MARK: - Swipe Action Buttons
    private var swipeActionButtons: some View {
        HStack(spacing: 80) {
            // Skip button (X)
            Button {
                haptic(.light)
                withAnimation(.smoothSpring) {
                    removeTopCard()
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.bondAccentCoral)
                    .frame(width: 60, height: 60)
                    .background(
                        Circle()
                            .fill(Color.bondCard)
                    )
            }
            .premiumButton(scale: 0.9)

            // Save button (Checkmark)
            Button {
                haptic(.success)
                saveSuggestion(suggestions[0])
                withAnimation(.smoothSpring) {
                    removeTopCard()
                }
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.bondAccentTeal)
                    .frame(width: 60, height: 60)
                    .background(
                        Circle()
                            .fill(Color.bondCard)
                    )
            }
            .premiumButton(scale: 0.9)
        }
    }

    // MARK: - Remove Top Card
    private func removeTopCard() {
        guard !suggestions.isEmpty else { return }
        suggestions.removeFirst()
    }

    // MARK: - Save Suggestion
    private func saveSuggestion(_ suggestion: Suggestion) {
        let saved = SavedSuggestion(
            text: suggestion.content,
            category: selectedCategory,
            personName: person.name
        )
        modelContext.insert(saved)
        haptic(.success)

        // Track suggestion saved
        AnalyticsService.shared.trackSuggestion(action: "saved", category: selectedCategory.rawValue)
    }

    // MARK: - Load Suggestions
    private func loadSuggestions() {
        // Always clear previous suggestions when switching categories
        suggestions = []
        error = nil
        isLoading = false

        // For text category, require screenshot first
        if selectedCategory == .text && screenshotData == nil {
            currentRequestID = nil
            return
        }

        // Generate unique ID for this request to prevent race conditions
        let requestID = UUID()
        currentRequestID = requestID
        isLoading = true

        // Track suggestion requested
        AnalyticsService.shared.trackSuggestion(action: "requested", category: selectedCategory.rawValue)

        Task {
            do {
                let result: [Suggestion]

                if selectedCategory == .text, let screenshot = screenshotData {
                    // Use vision for text suggestions with screenshot
                    result = try await suggestionService.generateTextSuggestionsFromScreenshot(
                        for: person,
                        screenshotData: screenshot,
                        tone: selectedTone
                    )
                } else {
                    // Include location for date category
                    let location: String? = selectedCategory == .date
                        ? locationService.effectiveCity
                        : nil

                    result = try await suggestionService.generateSuggestions(
                        for: person,
                        category: selectedCategory,
                        location: location
                    )
                }

                await MainActor.run {
                    // Only update if this is still the current request (user hasn't switched tabs)
                    guard currentRequestID == requestID else { return }
                    suggestions = result
                    isLoading = false
                }
            } catch let serviceError as SuggestionServiceError {
                await MainActor.run {
                    guard currentRequestID == requestID else { return }
                    isLoading = false
                    switch serviceError {
                    case .offline:
                        error = .offline
                    case .rateLimit:
                        error = .rateLimit
                    case .serverError:
                        error = .serverError
                    }
                }
            } catch {
                await MainActor.run {
                    guard currentRequestID == requestID else { return }
                    isLoading = false
                    self.error = .serverError
                }
            }
        }
    }
}

// MARK: - Swipeable Card (Tinder-style)
struct SwipeableCard: View {
    let suggestion: Suggestion
    let category: SuggestionCategory
    let isTopCard: Bool
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void

    @State private var offset: CGSize = .zero
    @State private var isCopied = false
    @Environment(\.openURL) private var openURL

    private let swipeThreshold: CGFloat = 100

    // Only text suggestions need copy functionality
    private var showCopyButton: Bool {
        category == .text
    }

    private var swipeDirection: SwipeDirection? {
        if offset.width > swipeThreshold { return .right }
        if offset.width < -swipeThreshold { return .left }
        return nil
    }

    var body: some View {
        ZStack {
            // Card content
            cardContent
                .overlay(swipeOverlay)
        }
        .offset(x: offset.width, y: offset.height * 0.3)
        .rotationEffect(.degrees(Double(offset.width / 25)))
        .gesture(isTopCard ? dragGesture : nil)
    }

    // MARK: - Card Content
    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top row - share button
            HStack {
                Spacer()

                Button {
                    // Share action
                    let activityVC = UIActivityViewController(
                        activityItems: [suggestion.content],
                        applicationActivities: nil
                    )
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let window = windowScene.windows.first,
                       let rootVC = window.rootViewController {
                        rootVC.present(activityVC, animated: true)
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            .padding(.bottom, 16)

            // Category label
            Text(category.categoryLabel)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
                .padding(.bottom, 6)

            // Main suggestion text - smaller font
            Text(suggestion.content)
                .font(.system(size: 16, weight: .bold, design: .serif))
                .italic()
                .foregroundColor(.white)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 14)

            // Rationale - full text visible
            if !suggestion.rationale.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 9))
                        .padding(.top, 2)
                    Text(suggestion.rationale)
                        .font(.system(size: 11))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundColor(.white.opacity(0.6))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.bottom, 10)
            }

            // Source URL button for date ideas
            if let sourceURL = suggestion.sourceURL, let url = URL(string: sourceURL) {
                Button {
                    openURL(url)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "link")
                            .font(.system(size: 9))
                        Text("Website")
                            .font(.system(size: 11, weight: .medium))
                            .underline()
                    }
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .padding(.bottom, 10)
            }

            // Copy button only for text suggestions
            if showCopyButton {
                Button {
                    copyToClipboard()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11))
                        Text(isCopied ? "Copied!" : "Copy Text")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 280, alignment: .topLeading)
        .background(category.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: category.cardBackgroundColor.opacity(0.3), radius: 12, x: 0, y: 6)
        .padding(.horizontal, 20)
    }

    // MARK: - Swipe Overlay (Like/Nope indicators)
    private var swipeOverlay: some View {
        ZStack {
            // LIKE indicator (right swipe)
            if offset.width > 0 {
                HStack {
                    VStack {
                        Text("SAVE")
                            .font(.system(size: 32, weight: .black))
                            .foregroundColor(.bondAccentTeal)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.bondAccentTeal, lineWidth: 4)
                            )
                            .rotationEffect(.degrees(-15))
                            .opacity(Double(offset.width / swipeThreshold).clamped(to: 0...1))
                        Spacer()
                    }
                    .padding(.top, 40)
                    .padding(.leading, 40)
                    Spacer()
                }
            }

            // NOPE indicator (left swipe)
            if offset.width < 0 {
                HStack {
                    Spacer()
                    VStack {
                        Text("SKIP")
                            .font(.system(size: 32, weight: .black))
                            .foregroundColor(.bondAccentCoral)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.bondAccentCoral, lineWidth: 4)
                            )
                            .rotationEffect(.degrees(15))
                            .opacity(Double(-offset.width / swipeThreshold).clamped(to: 0...1))
                        Spacer()
                    }
                    .padding(.top, 40)
                    .padding(.trailing, 40)
                }
            }
        }
    }

    // MARK: - Drag Gesture
    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = value.translation
            }
            .onEnded { value in
                if let direction = swipeDirection {
                    // Swipe out
                    withAnimation(.smoothSpring) {
                        offset = CGSize(
                            width: direction == .right ? 500 : -500,
                            height: value.translation.height
                        )
                    }

                    // Trigger action after animation starts
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        if direction == .right {
                            haptic(.success)
                            onSwipeRight()
                        } else {
                            haptic(.light)
                            onSwipeLeft()
                        }
                    }
                } else {
                    // Snap back
                    withAnimation(.smoothSpring) {
                        offset = .zero
                    }
                }
            }
    }

    private func copyToClipboard() {
        UIPasteboard.general.string = suggestion.content
        haptic(.light)
        isCopied = true

        // Track suggestion copied
        AnalyticsService.shared.trackSuggestion(action: "copied", category: category.rawValue)

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isCopied = false
        }
    }
}

// MARK: - Swipe Direction
private enum SwipeDirection {
    case left, right
}

// MARK: - Double Clamping Extension
private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        return min(max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - Models
struct Suggestion: Identifiable {
    let id = UUID()
    let title: String?
    let content: String
    let rationale: String
    let sourceURL: String?  // For date ideas - link to venue/activity

    init(title: String? = nil, content: String, rationale: String, sourceURL: String? = nil) {
        self.title = title
        self.content = content
        self.rationale = rationale
        self.sourceURL = sourceURL
    }
}

enum SuggestionCategory: String, CaseIterable {
    case text = "text"
    case date = "date"
    case gift = "gift"
    case periodCare = "periodCare"

    var displayName: String {
        switch self {
        case .text: return "Get a reply"
        case .date: return "Date ideas"
        case .gift: return "Gift ideas"
        case .periodCare: return "Period care"
        }
    }

    /// Shorter name for filter chips (Favorites tab)
    var filterName: String {
        switch self {
        case .text: return "Replies"
        case .date: return "Date ideas"
        case .gift: return "Gift ideas"
        case .periodCare: return "Period care"
        }
    }

    var icon: String {
        switch self {
        case .text: return "message.fill"
        case .date: return "cup.and.saucer.fill"
        case .gift: return "gift.fill"
        case .periodCare: return "heart.circle.fill"
        }
    }

    var title: String {
        switch self {
        case .text: return "Get a reply"
        case .date: return "Date ideas"
        case .gift: return "Gift ideas"
        case .periodCare: return "Period care tips"
        }
    }

    var subtitle: String {
        switch self {
        case .text: return "Curated for low-pressure check-ins"
        case .date: return "Fun activities to do together"
        case .gift: return "Thoughtful gift suggestions"
        case .periodCare: return "Be supportive during their cycle"
        }
    }

    // Vibrant card background colors
    var cardBackgroundColor: Color {
        switch self {
        case .text: return Color(red: 0.2, green: 0.6, blue: 0.86)      // Bright blue
        case .date: return Color(red: 0.18, green: 0.72, blue: 0.60)    // Teal green
        case .gift: return Color(red: 0.78, green: 0.28, blue: 0.62)    // Magenta pink
        case .periodCare: return Color(red: 0.70, green: 0.45, blue: 0.75) // Soft purple
        }
    }

    // Category label for cards
    var categoryLabel: String {
        switch self {
        case .text: return "message"
        case .date: return "date idea"
        case .gift: return "gift idea"
        case .periodCare: return "care tip"
        }
    }
}

enum SuggestionError {
    case offline
    case rateLimit
    case serverError

    var icon: String {
        switch self {
        case .offline: return "wifi.slash"
        case .rateLimit: return "clock.badge.exclamationmark"
        case .serverError: return "exclamationmark.triangle"
        }
    }

    var title: String {
        switch self {
        case .offline: return "You're offline"
        case .rateLimit: return "Too many requests"
        case .serverError: return "Something went wrong"
        }
    }

    var message: String {
        switch self {
        case .offline: return "Connect to the internet to get suggestions."
        case .rateLimit: return "Try again in a moment."
        case .serverError: return "Please try again."
        }
    }
}

// MARK: - Location Picker View
struct LocationPickerView: View {
    @Environment(\.dismiss) private var dismiss
    private var locationService: LocationService { LocationService.shared }

    let onSelect: (String) -> Void
    let onUseCurrentLocation: () -> Void

    @State private var searchText = ""

    var filteredCities: [String] {
        if searchText.isEmpty {
            return LocationService.popularCities
        }
        return LocationService.popularCities.filter {
            $0.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // Search field
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.bondTextMuted)
                            TextField("Search city...", text: $searchText)
                                .font(.bondBody)
                                .foregroundColor(.white)
                        }
                        .padding(16)
                        .background(Color.bondCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.bondBorder, lineWidth: 1)
                        )

                        // Use current location button
                        Button {
                            onUseCurrentLocation()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "location.fill")
                                    .foregroundColor(.bondPrimary)
                                    .frame(width: 40, height: 40)
                                    .background(Color.bondPrimary.opacity(0.2))
                                    .clipShape(Circle())

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Use Current Location")
                                        .font(.bondSubhead)
                                        .foregroundColor(.white)

                                    if locationService.isLoadingLocation {
                                        Text("Getting location...")
                                            .font(.bondCaption)
                                            .foregroundColor(.bondTextMuted)
                                    } else if !locationService.currentCity.isEmpty {
                                        Text(locationService.currentCity)
                                            .font(.bondCaption)
                                            .foregroundColor(.bondTextMuted)
                                    }
                                }

                                Spacer()

                                if locationService.useCurrentLocation {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.bondPrimary)
                                }
                            }
                            .padding(16)
                            .background(Color.bondCard)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(locationService.useCurrentLocation ? Color.bondPrimary : Color.bondBorder, lineWidth: 1)
                            )
                        }

                        // Section header
                        Text("Popular Cities")
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                            .textCase(.uppercase)
                            .tracking(1.5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 8)

                        // City list
                        VStack(spacing: 0) {
                            ForEach(filteredCities, id: \.self) { city in
                                Button {
                                    onSelect(city)
                                } label: {
                                    HStack {
                                        Text(city)
                                            .font(.bondBody)
                                            .foregroundColor(.white)

                                        Spacer()

                                        if locationService.selectedCity == city && !locationService.useCurrentLocation {
                                            Image(systemName: "checkmark")
                                                .foregroundColor(.bondPrimary)
                                        }
                                    }
                                    .padding(.vertical, 14)
                                    .padding(.horizontal, 16)
                                }

                                if city != filteredCities.last {
                                    Divider()
                                        .background(Color.bondBorder)
                                }
                            }
                        }
                        .background(Color.bondCard)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.bondBorder, lineWidth: 1)
                        )

                        // Custom city input hint
                        if !searchText.isEmpty && filteredCities.isEmpty {
                            Button {
                                onSelect(searchText)
                            } label: {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.bondPrimary)
                                    Text("Use \"\(searchText)\"")
                                        .font(.bondSubhead)
                                        .foregroundColor(.white)
                                    Spacer()
                                }
                                .padding(16)
                                .background(Color.bondCard)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.bondBorder, lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Select Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.bondTextSecondary)
                }
            }
        }
    }
}

#Preview {
    SuggestionsView(person: Person.preview)
}

#Preview("Location Picker") {
    LocationPickerView(onSelect: { _ in }, onUseCurrentLocation: {})
}
