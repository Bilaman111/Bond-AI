//
//  OnboardingView.swift
//  Bond
//
//  Premium onboarding experience
//

import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Onboarding Step
enum OnboardingStep: Int, CaseIterable {
    case welcome = 0
    case features = 1
    case toRemember = 2
    case profile = 3
    case addPerson = 4
    case addDetail = 5
}

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var currentStep: OnboardingStep = .welcome

    // User data
    @State private var userName = ""
    @State private var userBirthdayMonth: Int = Calendar.current.component(.month, from: Date())
    @State private var userBirthdayDay: Int = Calendar.current.component(.day, from: Date())
    @State private var hasSetUserBirthday = false

    // Person data
    @State private var personName = ""
    @State private var personPhoneNumber = ""
    @State private var selectedRelationship: RelationshipType = .friend
    @State private var customRelationshipLabel = ""
    @State private var selectedGender: Gender? = nil
    @State private var personBirthdayMonth: Int = Calendar.current.component(.month, from: Date())
    @State private var personBirthdayDay: Int = Calendar.current.component(.day, from: Date())
    @State private var hasSetPersonBirthday = false
    @State private var showRelationshipPicker = false
    @State private var showGenderPicker = false

    // Photo data
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var personPhotoData: Data?
    @State private var photoToCrop: UIImage?
    @State private var showingCropper = false
    @State private var isLoadingPhoto = false

    // Detail step data
    @State private var selectedDetailType: DetailType? = nil
    @State private var preferenceNote = ""
    @State private var importantDateTitle = ""
    @State private var importantDate = Date()
    @State private var showInsight = false

    // Animation states
    @State private var isAnimating = false

    // Created person reference
    @State private var createdPerson: Person?

    enum DetailType: String, CaseIterable {
        case preference
        case importantDate
    }

    var body: some View {
        GeometryReader { geometry in
            let isIPad = geometry.size.width > 600
            let maxContentWidth: CGFloat = isIPad ? 500 : .infinity

            ZStack {
                // Background
                Color.bondBackground
                    .ignoresSafeArea()

                // Content
                TabView(selection: $currentStep) {
                    welcomeView
                        .tag(OnboardingStep.welcome)

                    featuresView
                        .tag(OnboardingStep.features)

                    toRememberView
                        .tag(OnboardingStep.toRemember)

                    profileView
                        .tag(OnboardingStep.profile)

                    addPersonView
                        .tag(OnboardingStep.addPerson)

                    addDetailView
                        .tag(OnboardingStep.addDetail)
                }
                .frame(maxWidth: maxContentWidth)
                .frame(maxWidth: .infinity)
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: currentStep)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                isAnimating = true
            }
            // Track onboarding started
            AnalyticsService.shared.track(.onboardingStarted)
            AnalyticsService.shared.trackOnboardingStep("welcome")
        }
        .onChange(of: currentStep) { _, newStep in
            // Track each step view
            AnalyticsService.shared.trackOnboardingStep(stepName(for: newStep))
        }
    }

    // MARK: - Screen 1: Welcome
    private var welcomeView: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 60)

            // Logo and app name
            HStack(spacing: 10) {
                Image("bond_logo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 40)

                Text("Bond")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.white)
            }
            .opacity(isAnimating ? 1 : 0)
            .offset(y: isAnimating ? 0 : -10)

            Spacer().frame(height: 40)

            // People circles illustration with photos
            PeoplePhotosView()
                .opacity(isAnimating ? 1 : 0)
                .scaleEffect(isAnimating ? 1 : 0.9)
                .animation(.easeOut(duration: 0.5).delay(0.3), value: isAnimating)

            Spacer().frame(height: 40)

            // Headline with colored words
            VStack(spacing: 4) {
                Text("Stay close to the")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)

                HStack(spacing: 8) {
                    Text("people")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.bondAccentTeal)
                    Text("that")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)
                    Text("matter.")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.bondAccentCoral)
                }
            }
            .multilineTextAlignment(.center)
            .opacity(isAnimating ? 1 : 0)
            .offset(y: isAnimating ? 0 : 10)
            .animation(.easeOut(duration: 0.5).delay(0.4), value: isAnimating)

            Spacer().frame(height: 20)

            // Subtext - Updated copy
            Text("Bond helps you remember the little things\nthat make your people feel valued.")
                .font(.system(size: 16))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .opacity(isAnimating ? 1 : 0)
                .animation(.easeOut(duration: 0.5).delay(0.5), value: isAnimating)

            Spacer()

            // Get Started button
            OnboardingPrimaryButton(title: "Get started") {
                haptic(.medium)
                withAnimation {
                    currentStep = .features
                }
            }
            .padding(.horizontal, 24)
            .opacity(isAnimating ? 1 : 0)
            .offset(y: isAnimating ? 0 : 20)
            .animation(.easeOut(duration: 0.5).delay(0.6), value: isAnimating)

            Spacer().frame(height: 50)
        }
    }

    // MARK: - Screen 2: Features
    private var featuresView: some View {
        VStack(spacing: 0) {
            // Top indicator line
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white.opacity(0.3))
                .frame(width: 40, height: 4)
                .padding(.top, 12)

            Spacer().frame(height: 32)

            // Title
            Text("How Bond Helps")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            Spacer().frame(height: 8)

            Text("Your personal relationship assistant.")
                .font(.system(size: 16))
                .foregroundColor(.white.opacity(0.6))

            Spacer().frame(height: 60)

            // Feature cards
            VStack(spacing: 16) {
                FeatureCardView(
                    icon: "brain.head.profile",
                    iconColor: .bondAccentTeal,
                    backgroundColor: Color(red: 0.1, green: 0.2, blue: 0.2),
                    title: "Memories",
                    description: "Save their favorites, pet peeves, and little details. The more you add, the better your suggestions."
                )

                FeatureCardView(
                    icon: "bell.fill",
                    iconColor: .bondAccentCoral,
                    backgroundColor: Color(red: 0.2, green: 0.12, blue: 0.12),
                    title: "Remind",
                    description: "Get reminders for birthdays, important dates, and create custom reminders so you never miss a moment."
                )

                FeatureCardView(
                    icon: "lightbulb.fill",
                    iconColor: Color(red: 0.85, green: 0.85, blue: 0.8),
                    backgroundColor: Color(red: 0.18, green: 0.16, blue: 0.14),
                    title: "Suggest",
                    description: "Get thoughtful ideas for texting, dates, and meaningful connection."
                )
            }
            .padding(.horizontal, 24)

            Spacer()

            // Page indicators
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.white.opacity(0.3))
                    .frame(width: 8, height: 8)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [.bondAccentTeal, .bondAccentCoral],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 24, height: 8)

                Circle()
                    .fill(Color.white.opacity(0.3))
                    .frame(width: 8, height: 8)
            }
            .padding(.bottom, 20)

            // Continue button
            OnboardingPrimaryButton(title: "Continue", showArrow: true) {
                haptic(.medium)
                withAnimation {
                    currentStep = .toRemember
                }
            }
            .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
    }

    // MARK: - Screen 3: To Remember (Value Proposition)
    private var toRememberView: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 60)

            // Icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.bondAccentTeal.opacity(0.2), Color.bondAccentCoral.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "brain.head.profile")
                    .font(.system(size: 48))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.bondAccentTeal, .bondAccentCoral],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            Spacer().frame(height: 32)

            // Title
            Text("The More You Remember,\nThe Better Bond Gets")
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            Spacer().frame(height: 24)

            // Bullet points
            VStack(alignment: .leading, spacing: 16) {
                ToRememberBullet(text: "Their coffee order and favorite restaurants")
                ToRememberBullet(text: "Pet peeves and quirks")
                ToRememberBullet(text: "Special moments and inside jokes")
                ToRememberBullet(text: "Gift ideas and wishlists")
            }
            .padding(.horizontal, 32)

            Spacer().frame(height: 24)

            // Bottom message
            Text("The more details you add, the smarter\nyour suggestions become.")
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            Spacer()

            // Continue button
            OnboardingPrimaryButton(title: "Got it", showArrow: true) {
                haptic(.medium)
                withAnimation {
                    currentStep = .profile
                }
            }
            .padding(.horizontal, 24)

            Spacer().frame(height: 50)
        }
    }

    // MARK: - Screen 4: Profile
    private var profileView: some View {
        VStack(spacing: 0) {
            // Header
            OnboardingHeader(
                showBack: true,
                progress: 0.4,
                onBack: {
                    withAnimation { currentStep = .toRemember }
                }
            )

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Title
                    HStack(spacing: 8) {
                        Text("About")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.white)

                        Text("You")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.bondAccentTeal, .bondAccentCoral],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)

                    Spacer().frame(height: 12)

                    // Subtitle
                    Text("We'll help you remember the moments that matter and suggest thoughtful ways to connect.")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.6))
                        .lineSpacing(3)
                        .padding(.horizontal, 24)

                    Spacer().frame(height: 32)

                    // Name field
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 4) {
                            Text("YOUR NAME")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.bondAccentTeal)
                                .tracking(1)
                            Text("*")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.bondAccentCoral)
                        }

                        OnboardingTextField(
                            text: $userName,
                            placeholder: "Your name"
                        )
                    }
                    .padding(.horizontal, 24)

                    Spacer().frame(height: 24)

                    // Birthday section
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 4) {
                            Text("YOUR BIRTHDAY")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.bondAccentTeal)
                                .tracking(1)
                            Text("*")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.bondAccentCoral)
                        }

                        OnboardingBirthdayPicker(
                            month: $userBirthdayMonth,
                            day: $userBirthdayDay,
                            hasSet: $hasSetUserBirthday
                        )
                    }
                    .padding(.horizontal, 24)

                    // Zodiac card
                    if hasSetUserBirthday {
                        Spacer().frame(height: 20)

                        OnboardingZodiacCard(
                            month: userBirthdayMonth,
                            day: userBirthdayDay
                        )
                        .padding(.horizontal, 24)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    Spacer().frame(height: 120)
                }
            }
            .scrollDismissesKeyboard(.interactively)

            // Bottom button
            VStack(spacing: 12) {
                OnboardingPrimaryButton(
                    title: "CONTINUE",
                    showArrow: true,
                    isDisabled: userName.trimmingCharacters(in: .whitespaces).isEmpty || !hasSetUserBirthday
                ) {
                    haptic(.medium)
                    withAnimation {
                        currentStep = .addPerson
                    }
                }

                Text("SAFE & SECURE")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.3))
                    .tracking(1.5)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
            .background(
                LinearGradient(
                    colors: [Color.bondBackground.opacity(0), Color.bondBackground],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 100)
                .offset(y: -50)
            )
        }
    }

    // MARK: - Screen 4: Add Person
    private var addPersonView: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button {
                    haptic(.light)
                    withAnimation { currentStep = .profile }
                } label: {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                }

                Spacer()

                Text("Add First Person")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)

                Spacer()

                // Invisible spacer for centering
                Image(systemName: "arrow.left")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.clear)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Title
                    Text("Let's start with someone\nspecial.")
                        .font(.system(size: 26, weight: .bold))
                        .italic()
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)

                    Spacer().frame(height: 24)

                    // Photo picker
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        ZStack {
                            if isLoadingPhoto {
                                // Loading state
                                ZStack {
                                    Circle()
                                        .fill(Color.white.opacity(0.1))
                                        .frame(width: 140, height: 140)
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .bondAccentTeal))
                                        .scaleEffect(1.2)
                                }
                            } else if let personPhotoData, let uiImage = UIImage(data: personPhotoData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 140, height: 140)
                                    .clipShape(Circle())
                                    .overlay(
                                        Circle()
                                            .stroke(Color.bondAccentTeal.opacity(0.4), lineWidth: 2)
                                    )
                            } else {
                                PhotoPlaceholderView()
                            }

                            // Edit badge when photo exists
                            if personPhotoData != nil && !isLoadingPhoto {
                                VStack {
                                    Spacer()
                                    HStack {
                                        Spacer()
                                        Image(systemName: "pencil")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(.black)
                                            .frame(width: 32, height: 32)
                                            .background(Color.white)
                                            .clipShape(Circle())
                                            .shadow(radius: 4)
                                    }
                                }
                                .frame(width: 140, height: 140)
                            }
                        }
                    }
                    .disabled(isLoadingPhoto)
                    .onChange(of: selectedPhoto) { _, newValue in
                        guard let newValue = newValue else { return }
                        isLoadingPhoto = true

                        Task.detached(priority: .userInitiated) {
                            do {
                                if let data = try await newValue.loadTransferable(type: Data.self) {
                                    // Process image in background
                                    let resizedImage = await processImageInBackground(data: data, maxDimension: 1500)

                                    await MainActor.run {
                                        isLoadingPhoto = false
                                        if let resizedImage = resizedImage {
                                            photoToCrop = resizedImage
                                            showingCropper = true
                                        }
                                    }
                                } else {
                                    await MainActor.run {
                                        isLoadingPhoto = false
                                    }
                                }
                            } catch {
                                await MainActor.run {
                                    isLoadingPhoto = false
                                }
                            }
                        }
                    }

                    Spacer().frame(height: 32)

                    // Form fields
                    VStack(alignment: .leading, spacing: 20) {
                        // Name field
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 4) {
                                Text("Name")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white.opacity(0.7))
                                Text("*")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.bondAccentCoral)
                            }

                            OnboardingTextField(
                                text: $personName,
                                placeholder: "Their Name",
                                showEditIcon: true
                            )
                        }

                        // Phone number field (optional)
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Phone Number")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white.opacity(0.7))

                                Text("(Optional)")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.4))
                            }

                            OnboardingTextField(
                                text: $personPhoneNumber,
                                placeholder: "e.g. +1 (555) 123-4567"
                            )
                        }

                        // Relationship picker
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Relationship Type")
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.7))

                            Button {
                                haptic(.light)
                                showRelationshipPicker = true
                            } label: {
                                HStack {
                                    Text(selectedRelationship == .custom && !customRelationshipLabel.isEmpty
                                         ? customRelationshipLabel
                                         : selectedRelationship.displayName)
                                        .font(.system(size: 16))
                                        .foregroundColor(.white)

                                    Spacer()

                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white.opacity(0.5))
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 16)
                                .background(Color.white.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }

                        // Gender picker
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Gender")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white.opacity(0.7))

                                Text("(Optional)")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.4))
                            }

                            Button {
                                haptic(.light)
                                showGenderPicker = true
                            } label: {
                                HStack {
                                    if let gender = selectedGender {
                                        Image(systemName: gender.icon)
                                            .font(.system(size: 14))
                                            .foregroundColor(.bondAccentTeal)

                                        Text(gender.displayName)
                                            .font(.system(size: 16))
                                            .foregroundColor(.white)
                                    } else {
                                        Text("Select gender")
                                            .font(.system(size: 16))
                                            .foregroundColor(.white.opacity(0.4))
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white.opacity(0.5))
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 16)
                                .background(Color.white.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }

                        // Birthday
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 4) {
                                Text("When were they born?")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white.opacity(0.7))
                                Text("*")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.bondAccentCoral)
                            }

                            OnboardingBirthdayPicker(
                                month: $personBirthdayMonth,
                                day: $personBirthdayDay,
                                hasSet: $hasSetPersonBirthday
                            )
                        }

                        // Zodiac card with gradient
                        if hasSetPersonBirthday {
                            PersonZodiacCard(
                                month: personBirthdayMonth,
                                day: personBirthdayDay
                            )
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        // Helper text
                        Text("Birthdays power reminders and help Bond personalize how you connect with thoughtful suggestions.")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.5))
                            .lineSpacing(3)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 24)

                    Spacer().frame(height: 120)
                }
            }
            .scrollDismissesKeyboard(.interactively)

            // Bottom button
            OnboardingPrimaryButton(
                title: "Continue",
                showArrow: true,
                isDisabled: personName.trimmingCharacters(in: .whitespaces).isEmpty || !hasSetPersonBirthday
            ) {
                haptic(.medium)
                createPersonAndContinue()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
            .background(
                LinearGradient(
                    colors: [Color.bondBackground.opacity(0), Color.bondBackground],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 80)
                .offset(y: -40)
            )
        }
        .sheet(isPresented: $showRelationshipPicker) {
            RelationshipPickerSheet(
                selected: $selectedRelationship,
                customLabel: $customRelationshipLabel
            )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showGenderPicker) {
            GenderPickerSheet(selected: $selectedGender)
                .presentationDetents([.height(350)])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showingCropper) {
            if let image = photoToCrop {
                ImageCropperView(image: image) { croppedData in
                    personPhotoData = croppedData
                    photoToCrop = nil
                }
            }
        }
    }

    // MARK: - Screen 5: Add Detail
    private var addDetailView: some View {
        VStack(spacing: 0) {
            // Header
            OnboardingHeader(
                showBack: true,
                progress: 0.8,
                onBack: {
                    withAnimation { currentStep = .addPerson }
                }
            )

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Title
                    VStack(alignment: .leading, spacing: 4) {
                        Text(showInsight ? "You're all set!" : "One last thing")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .animation(.easeInOut, value: showInsight)

                    Spacer().frame(height: 12)

                    if !showInsight {
                        Text("Add details to unlock personalized suggestions.")
                            .font(.system(size: 15))
                            .foregroundColor(.white.opacity(0.6))
                            .padding(.horizontal, 24)

                        Spacer().frame(height: 24)

                        // Memory section
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "brain.head.profile")
                                    .font(.system(size: 14))
                                    .foregroundColor(.bondAccentCoral)
                                Text("MEMORY")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.bondAccentCoral)
                                    .tracking(1)
                                Text("*")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.bondAccentCoral)
                            }

                            // Larger text area for memories
                            ZStack(alignment: .topLeading) {
                                TextEditor(text: $preferenceNote)
                                    .font(.system(size: 16))
                                    .foregroundColor(.white)
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 120)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 12)

                                if preferenceNote.isEmpty {
                                    Text("e.g. Loves sushi, hates mornings, allergic to cats, favorite movie is The Godfather, always orders oat milk lattes...")
                                        .font(.system(size: 16))
                                        .foregroundColor(.white.opacity(0.3))
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 20)
                                        .allowsHitTesting(false)
                                }
                            }
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.bondAccentCoral.opacity(preferenceNote.isEmpty ? 0 : 0.5), lineWidth: 1)
                            )

                            Text("The more you add, the better your suggestions will be.")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.4))
                                .italic()
                        }
                        .padding(.horizontal, 24)

                        Spacer().frame(height: 28)

                        // Important date section
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "calendar.badge.plus")
                                    .font(.system(size: 14))
                                    .foregroundColor(.bondAccentTeal)
                                Text("IMPORTANT DATE")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.bondAccentTeal)
                                    .tracking(1)
                                Text("*")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.bondAccentCoral)
                            }

                            OnboardingTextField(
                                text: $importantDateTitle,
                                placeholder: "e.g. Birthday, Anniversary"
                            )

                            DatePicker(
                                "Date",
                                selection: $importantDate,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.graphical)
                            .tint(.bondAccentTeal)
                            .colorScheme(.dark)
                            .padding(16)
                            .background(Color.white.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .padding(.horizontal, 24)
                    } else {
                        // Success view
                        insightView
                            .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    }

                    Spacer().frame(height: 120)
                }
            }
            .scrollDismissesKeyboard(.interactively)

            // Bottom button
            VStack(spacing: 12) {
                OnboardingPrimaryButton(
                    title: showInsight ? "Start using Bond" : "Save & Continue",
                    showArrow: true,
                    isDisabled: !showInsight && !canContinueFromDetail
                ) {
                    haptic(.success)
                    if showInsight {
                        completeOnboarding()
                    } else {
                        saveDetailAndShowInsight()
                    }
                }

                if !showInsight {
                    Text("SAFE & SECURE")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.3))
                        .tracking(1.5)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
            .background(
                LinearGradient(
                    colors: [Color.bondBackground.opacity(0), Color.bondBackground],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 100)
                .offset(y: -50)
            )
        }
    }

    // MARK: - Insight View
    private var insightView: some View {
        VStack(spacing: 20) {
            Spacer().frame(height: 20)

            // Success checkmark
            ZStack {
                Circle()
                    .fill(Color.bondAccentTeal.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "checkmark")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.bondAccentTeal)
            }

            Text("\(personName) added!")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white)

            Text("Your first Bond is ready.\nStart connecting more thoughtfully.")
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            // Compatibility preview
            let userZodiac = ZodiacSign.from(month: userBirthdayMonth, day: userBirthdayDay) ?? .unknown
            let personZodiac = ZodiacSign.from(month: personBirthdayMonth, day: personBirthdayDay) ?? .unknown

            VStack(spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 16))
                        .foregroundColor(.bondAccentPurple)

                    Text("Compatibility Preview")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))

                    Spacer()
                }

                HStack(spacing: 16) {
                    Spacer()

                    VStack(spacing: 4) {
                        Text(userZodiac.symbol)
                            .font(.system(size: 32))
                        Text("You")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.5))
                    }

                    Image(systemName: "heart.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.bondAccentCoral.opacity(0.5))

                    VStack(spacing: 4) {
                        Text(personZodiac.symbol)
                            .font(.system(size: 32))
                        Text(personName.components(separatedBy: " ").first ?? personName)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.5))
                            .lineLimit(1)
                    }

                    Spacer()
                }

                Text(getCompatibilityInsight(userZodiac: userZodiac, personZodiac: personZodiac, relationship: selectedRelationship))
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.6))
                    .lineSpacing(3)
            }
            .padding(20)
            .background(
                LinearGradient(
                    colors: [Color.bondAccentPurple.opacity(0.1), Color.bondAccentCoral.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondAccentPurple.opacity(0.2), lineWidth: 1)
            )
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Helpers

    private func stepName(for step: OnboardingStep) -> String {
        switch step {
        case .welcome: return "welcome"
        case .features: return "features"
        case .toRemember: return "value_proposition"
        case .profile: return "profile"
        case .addPerson: return "add_person"
        case .addDetail: return "add_detail"
        }
    }

    private var canContinueFromDetail: Bool {
        // Both memory and date are required
        let hasMemory = !preferenceNote.trimmingCharacters(in: .whitespaces).isEmpty
        let hasDate = !importantDateTitle.trimmingCharacters(in: .whitespaces).isEmpty
        return hasMemory && hasDate
    }

    private func monthName(_ month: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM"
        var components = DateComponents()
        components.month = month
        let date = Calendar.current.date(from: components) ?? Date()
        return formatter.string(from: date)
    }

    private func daysInMonth(_ month: Int) -> Int {
        let daysPerMonth = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        return daysPerMonth[month - 1]
    }

    private func createPersonAndContinue() {
        let userProfile = UserProfile(
            name: userName.trimmingCharacters(in: .whitespaces),
            dateOfBirth: createDateFromMonthDay(month: userBirthdayMonth, day: userBirthdayDay)
        )
        modelContext.insert(userProfile)

        // Track profile creation
        AnalyticsService.shared.track(.onboardingProfileCreated)

        let person = Person(
            name: personName.trimmingCharacters(in: .whitespaces),
            relationshipType: selectedRelationship,
            customRelationshipLabel: selectedRelationship == .custom ? customRelationshipLabel.trimmingCharacters(in: .whitespaces) : nil,
            gender: selectedGender,
            birthday: createDateFromMonthDay(month: personBirthdayMonth, day: personBirthdayDay),
            photoData: personPhotoData,
            phoneNumber: personPhoneNumber.trimmingCharacters(in: .whitespaces).isEmpty ? nil : personPhoneNumber.trimmingCharacters(in: .whitespaces)
        )
        modelContext.insert(person)
        person.ensureBirthdayImportantDate()
        createdPerson = person

        try? modelContext.save()

        // Track first person creation
        AnalyticsService.shared.track(.onboardingFirstPersonCreated, properties: [
            "relationship_type": selectedRelationship.rawValue
        ])

        withAnimation {
            currentStep = .addDetail
        }
    }

    private func saveDetailAndShowInsight() {
        guard let person = createdPerson else { return }

        // Save the memory
        let memory = Memory(
            type: .preference,
            text: preferenceNote.trimmingCharacters(in: .whitespaces),
            person: person
        )
        modelContext.insert(memory)

        // Track first memory creation
        AnalyticsService.shared.track(.onboardingFirstMemoryCreated, properties: [
            "memory_type": "preference"
        ])

        // Save the important date
        let newDate = ImportantDate(
            dateType: .custom,
            date: importantDate,
            label: importantDateTitle.trimmingCharacters(in: .whitespaces),
            person: person
        )
        modelContext.insert(newDate)

        // Track first important date creation
        AnalyticsService.shared.track(.onboardingFirstDateCreated)

        try? modelContext.save()

        withAnimation(.easeInOut(duration: 0.4)) {
            showInsight = true
        }
    }

    private func completeOnboarding() {
        // Track onboarding completion
        AnalyticsService.shared.track(.onboardingCompleted)

        // Request notification permission at this ideal moment:
        // User has created first person AND saved a memory AND added an important date
        Task {
            if DailyNotificationManager.shared.shouldAskForPermission {
                _ = await DailyNotificationManager.shared.requestPermissionAndEnable()
            }
        }

        hasCompletedOnboarding = true
    }

    private func createDateFromMonthDay(month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.month = month
        components.day = day
        components.year = 2000
        return Calendar.current.date(from: components) ?? Date()
    }

    private func getCompatibilityInsight(userZodiac: ZodiacSign, personZodiac: ZodiacSign, relationship: RelationshipType) -> String {
        let userElement = userZodiac.element.lowercased()
        let personElement = personZodiac.element.lowercased()

        switch relationship {
        case .partner:
            return "Your \(userElement) energy meets their \(personElement) nature. Small romantic gestures strengthen your bond."
        case .parent:
            return "Your \(userElement) traits balance their \(personElement) wisdom. Show appreciation through quality time together."
        case .sibling:
            return "Your \(userElement) and their \(personElement) energy create a unique sibling dynamic. Celebrate your differences."
        case .friend:
            return "Your \(userElement) energy complements their \(personElement) nature. Consistent check-ins keep this friendship strong."
        case .coworker:
            return "Your \(userElement) approach pairs well with their \(personElement) style. Mutual respect drives collaboration."
        case .mentor:
            return "Your \(userElement) growth benefits from their \(personElement) guidance. Stay open to their perspective."
        case .other, .custom:
            return "Your \(userElement) energy connects with their \(personElement) nature. Thoughtful gestures go a long way."
        }
    }

    /// Downsize large images to prevent memory issues during cropping
    private func downsizeImageIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)

        // If image is already small enough, return as-is
        guard maxSide > maxDimension else { return image }

        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// Process image in background using efficient CGImageSource downscaling
    private func processImageInBackground(data: Data, maxDimension: CGFloat) async -> UIImage? {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                // Use CGImageSource for memory-efficient thumbnail generation
                guard let imageSource = CGImageSourceCreateWithData(data as CFData, nil) else {
                    continuation.resume(returning: nil)
                    return
                }

                let options: [CFString: Any] = [
                    kCGImageSourceThumbnailMaxPixelSize: maxDimension,
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true
                ]

                guard let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary) else {
                    // Fallback to regular UIImage creation
                    if let uiImage = UIImage(data: data) {
                        let resized = self.downsizeImageSync(uiImage, maxDimension: maxDimension)
                        continuation.resume(returning: resized)
                    } else {
                        continuation.resume(returning: nil)
                    }
                    return
                }

                let uiImage = UIImage(cgImage: cgImage)
                continuation.resume(returning: uiImage)
            }
        }
    }

    /// Synchronous downsize for fallback (called from background thread)
    private func downsizeImageSync(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)

        guard maxSide > maxDimension else { return image }

        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

// MARK: - Onboarding Bond Logo (Exact Logo)
struct OnboardingBondLogo: View {
    let size: CGFloat

    // Logo colors matching the exact brand
    private let tealColor = Color(red: 0.42, green: 0.73, blue: 0.68) // #6BBBAD
    private let coralColor = Color(red: 0.91, green: 0.48, blue: 0.43) // #E87B6D
    private let overlapTopColor = Color(red: 0.55, green: 0.45, blue: 0.42) // brownish blend
    private let overlapBottomColor = Color(red: 0.35, green: 0.52, blue: 0.52) // teal-gray blend

    var body: some View {
        ZStack {
            // Background rounded square
            RoundedRectangle(cornerRadius: size * 0.22)
                .fill(Color(red: 0.12, green: 0.16, blue: 0.18))
                .frame(width: size, height: size)

            // Logo canvas
            Canvas { context, canvasSize in
                let centerX = canvasSize.width / 2
                let centerY = canvasSize.height / 2
                let squareSize = size * 0.38
                let cornerRadius = size * 0.12
                let offset = size * 0.12

                // Left teal squircle
                let leftRect = CGRect(
                    x: centerX - squareSize - offset/2,
                    y: centerY - squareSize/2,
                    width: squareSize,
                    height: squareSize
                )
                let leftPath = RoundedRectangle(cornerRadius: cornerRadius).path(in: leftRect)
                context.fill(leftPath, with: .color(tealColor))

                // Right coral squircle
                let rightRect = CGRect(
                    x: centerX + offset/2,
                    y: centerY - squareSize/2,
                    width: squareSize,
                    height: squareSize
                )
                let rightPath = RoundedRectangle(cornerRadius: cornerRadius).path(in: rightRect)
                context.fill(rightPath, with: .color(coralColor))

                // Overlap areas (draw on top)
                let overlapWidth = squareSize - offset
                if overlapWidth > 0 {
                    // Top overlap
                    let topOverlap = CGRect(
                        x: centerX - overlapWidth/2 + offset/4,
                        y: centerY - squareSize/2,
                        width: overlapWidth/2,
                        height: squareSize * 0.35
                    )
                    context.fill(
                        RoundedRectangle(cornerRadius: cornerRadius * 0.5).path(in: topOverlap),
                        with: .color(overlapTopColor)
                    )

                    // Bottom overlap
                    let bottomOverlap = CGRect(
                        x: centerX - overlapWidth/2 + offset/4,
                        y: centerY + squareSize/2 - squareSize * 0.35,
                        width: overlapWidth/2,
                        height: squareSize * 0.35
                    )
                    context.fill(
                        RoundedRectangle(cornerRadius: cornerRadius * 0.5).path(in: bottomOverlap),
                        with: .color(overlapBottomColor)
                    )
                }
            }
            .frame(width: size, height: size)
        }
    }
}

// MARK: - People Photos View (using actual image)
struct PeoplePhotosView: View {
    var body: some View {
        Image("onboarding_people")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(height: 265)
    }
}

// MARK: - Legacy People Circles View (kept for compatibility)
struct PeopleCirclesView: View {
    var body: some View {
        PeoplePhotosView()
    }
}

// MARK: - Feature Card
struct FeatureCardView: View {
    let icon: String
    let iconColor: Color
    let backgroundColor: Color
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(backgroundColor)
                    .frame(width: 60, height: 60)

                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(iconColor)
            }

            // Text
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)

                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(16)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - Primary Button
struct OnboardingPrimaryButton: View {
    let title: String
    var showArrow: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))

                if showArrow {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .foregroundColor(isDisabled ? .white.opacity(0.3) : .black)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                isDisabled ?
                Color.white.opacity(0.1) :
                Color.white
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
        }
        .disabled(isDisabled)
    }
}

// MARK: - Header
struct OnboardingHeader: View {
    var showBack: Bool = false
    var progress: CGFloat = 0
    var onBack: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 16) {
            // Back button
            if showBack {
                Button {
                    haptic(.light)
                    onBack?()
                } label: {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                }
            } else {
                Spacer().frame(width: 24)
            }

            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 4)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.bondAccentTeal, .bondAccentCoral],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * progress, height: 4)
                }
            }
            .frame(height: 4)

            // Menu button (placeholder)
            Image(systemName: "ellipsis")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

// MARK: - Text Field
struct OnboardingTextField: View {
    @Binding var text: String
    let placeholder: String
    var showEditIcon: Bool = false

    var body: some View {
        HStack {
            TextField("", text: $text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.3)))
                .font(.system(size: 16))
                .foregroundColor(.white)

            if showEditIcon {
                Image(systemName: "pencil")
                    .font(.system(size: 14))
                    .foregroundColor(.bondAccentTeal)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.bondAccentTeal.opacity(text.isEmpty ? 0 : 0.5), lineWidth: 1)
        )
    }
}

// MARK: - Birthday Picker
struct OnboardingBirthdayPicker: View {
    @Binding var month: Int
    @Binding var day: Int
    @Binding var hasSet: Bool

    @State private var showingPicker = false

    private let months = ["January", "February", "March", "April", "May", "June",
                          "July", "August", "September", "October", "November", "December"]

    var body: some View {
        Button {
            haptic(.light)
            showingPicker = true
        } label: {
            HStack {
                Text(hasSet ? "\(months[month - 1]) \(day)" : "Select birthday")
                    .font(.system(size: 16, weight: hasSet ? .medium : .regular))
                    .foregroundColor(hasSet ? .white : .white.opacity(0.4))

                Spacer()

                HStack(spacing: 8) {
                    Text("NO YEAR")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.3))
                        .tracking(1)

                    Image(systemName: "chevron.down")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .sheet(isPresented: $showingPicker) {
            BirthdayPickerSheet(
                month: $month,
                day: $day,
                hasSet: $hasSet
            )
            .presentationDetents([.height(320)])
            .presentationDragIndicator(.visible)
        }
    }
}

// MARK: - Birthday Picker Sheet
struct BirthdayPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var month: Int
    @Binding var day: Int
    @Binding var hasSet: Bool

    @State private var tempMonth: Int = 1
    @State private var tempDay: Int = 1

    private let months = ["January", "February", "March", "April", "May", "June",
                          "July", "August", "September", "October", "November", "December"]

    private func daysInMonth(_ month: Int) -> Int {
        [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .foregroundColor(.bondTextSecondary)

                Spacer()

                Text("Birthday")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Spacer()

                Button("Done") {
                    month = tempMonth
                    day = tempDay
                    hasSet = true
                    haptic(.success)
                    dismiss()
                }
                .fontWeight(.semibold)
                .foregroundColor(.bondAccentTeal)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 8)

            // Wheel pickers side by side
            HStack(spacing: 0) {
                Picker("Month", selection: $tempMonth) {
                    ForEach(1...12, id: \.self) { m in
                        Text(months[m - 1])
                            .foregroundColor(.white)
                            .tag(m)
                    }
                }
                .pickerStyle(.wheel)
                .frame(maxWidth: .infinity)

                Picker("Day", selection: $tempDay) {
                    ForEach(1...daysInMonth(tempMonth), id: \.self) { d in
                        Text("\(d)")
                            .foregroundColor(.white)
                            .tag(d)
                    }
                }
                .pickerStyle(.wheel)
                .frame(width: 100)
            }
            .frame(height: 200)
            .onChange(of: tempMonth) { _, newMonth in
                if tempDay > daysInMonth(newMonth) {
                    tempDay = daysInMonth(newMonth)
                }
            }
        }
        .background(Color.bondBackground)
        .onAppear {
            tempMonth = month
            tempDay = day
        }
    }
}

// MARK: - Zodiac Card (Profile)
struct OnboardingZodiacCard: View {
    let month: Int
    let day: Int

    private var zodiac: ZodiacSign {
        ZodiacSign.from(month: month, day: day) ?? .unknown
    }

    var body: some View {
        HStack(spacing: 14) {
            // Zodiac icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.bondAccentTeal.opacity(0.15))
                    .frame(width: 48, height: 48)

                Text(zodiac.symbol)
                    .font(.system(size: 24))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("You're a \(zodiac.rawValue)")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)

                Text("\(zodiac.personalityTrait). We'll use this for compatibility insights.")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(2)
            }

            Spacer()

            Circle()
                .fill(Color.bondAccentCoral)
                .frame(width: 8, height: 8)
        }
        .padding(16)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Photo Placeholder
struct PhotoPlaceholderView: View {
    var body: some View {
        ZStack {
            // Dashed circle
            Circle()
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                .foregroundColor(.bondAccentTeal.opacity(0.4))
                .frame(width: 140, height: 140)

            // Inner circle
            Circle()
                .fill(Color.white.opacity(0.05))
                .frame(width: 120, height: 120)

            // Camera icon
            VStack(spacing: 0) {
                ZStack {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.bondAccentTeal)

                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.bondAccentTeal)
                        .offset(x: 18, y: -12)
                }
            }
        }
    }
}

// MARK: - Person Zodiac Card (with gradient)
struct PersonZodiacCard: View {
    let month: Int
    let day: Int

    private var zodiac: ZodiacSign {
        ZodiacSign.from(month: month, day: day) ?? .unknown
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 44, height: 44)

                Image(systemName: "star.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.bondAccentTeal)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("ZODIAC SIGN")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.bondAccentTeal)
                    .tracking(1)

                HStack(spacing: 8) {
                    Text(zodiac.rawValue)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)

                    Text("(\(zodiac.element) Element)")
                        .font(.system(size: 14))
                        .foregroundColor(.bondAccentCoral)
                }
            }

            Spacer()
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color.bondAccentTeal.opacity(0.15), Color.bondAccentCoral.opacity(0.15)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Detail Option Card
struct DetailOptionCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(iconColor.opacity(isSelected ? 0.2 : 0.1))
                        .frame(width: 48, height: 48)

                    Image(systemName: icon)
                        .font(.system(size: 20))
                        .foregroundColor(iconColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)

                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: 12)

                ZStack {
                    Circle()
                        .stroke(isSelected ? iconColor : Color.white.opacity(0.2), lineWidth: 2)
                        .frame(width: 22, height: 22)

                    if isSelected {
                        Circle()
                            .fill(iconColor)
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .padding(14)
            .background(isSelected ? iconColor.opacity(0.08) : Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? iconColor.opacity(0.3) : Color.clear, lineWidth: 1)
            )
        }
    }
}

// MARK: - Relationship Picker Sheet
struct RelationshipPickerSheet: View {
    @Binding var selected: RelationshipType
    @Binding var customLabel: String
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isCustomFieldFocused: Bool

    // Filter out "other" since we have "custom" now
    private var relationshipTypes: [RelationshipType] {
        RelationshipType.allCases.filter { $0 != .other }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(relationshipTypes, id: \.self) { type in
                    if type == .custom {
                        // Custom relationship section
                        VStack(alignment: .leading, spacing: 12) {
                            Button {
                                selected = type
                                haptic(.light)
                            } label: {
                                HStack {
                                    Image(systemName: type.icon)
                                        .font(.system(size: 18))
                                        .foregroundColor(.bondAccentTeal)
                                        .frame(width: 32)

                                    Text("Custom")
                                        .font(.system(size: 16))
                                        .foregroundColor(.primary)

                                    Spacer()

                                    if selected == type {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundColor(.bondAccentTeal)
                                    }
                                }
                                .padding(.vertical, 4)
                            }

                            if selected == .custom {
                                TextField("Enter relationship type", text: $customLabel)
                                    .font(.system(size: 15))
                                    .padding(12)
                                    .background(Color.white.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .focused($isCustomFieldFocused)
                                    .onAppear {
                                        isCustomFieldFocused = true
                                    }

                                if !customLabel.isEmpty {
                                    Button {
                                        haptic(.light)
                                        dismiss()
                                    } label: {
                                        Text("Done")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(.black)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(Color.bondAccentTeal)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                }
                            }
                        }
                    } else {
                        Button {
                            selected = type
                            haptic(.light)
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: type.icon)
                                    .font(.system(size: 18))
                                    .foregroundColor(.bondAccentTeal)
                                    .frame(width: 32)

                                Text(type.displayName)
                                    .font(.system(size: 16))
                                    .foregroundColor(.primary)

                                Spacer()

                                if selected == type {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.bondAccentTeal)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("Relationship Type")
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
        .preferredColorScheme(.dark)
    }
}

// MARK: - Gender Picker Sheet
struct GenderPickerSheet: View {
    @Binding var selected: Gender?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Gender.allCases, id: \.self) { gender in
                    Button {
                        selected = gender
                        haptic(.light)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: gender.icon)
                                .font(.system(size: 18))
                                .foregroundColor(.bondAccentTeal)
                                .frame(width: 32)

                            Text(gender.displayName)
                                .font(.system(size: 16))
                                .foregroundColor(.primary)

                            Spacer()

                            if selected == gender {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.bondAccentTeal)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Gender")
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
        .preferredColorScheme(.dark)
    }
}

// MARK: - Zodiac Extension
extension ZodiacSign {
    static func from(month: Int, day: Int) -> ZodiacSign? {
        var components = DateComponents()
        components.month = month
        components.day = day
        components.year = 2000
        guard let date = Calendar.current.date(from: components) else { return nil }
        return ZodiacSign.from(date: date)
    }
}

// MARK: - To Remember Bullet Point
struct ToRememberBullet: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 20))
                .foregroundColor(.bondAccentTeal)

            Text(text)
                .font(.system(size: 16))
                .foregroundColor(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview {
    OnboardingView()
        .modelContainer(for: [Person.self, UserProfile.self], inMemory: true)
}
