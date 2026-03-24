//
//  EditProfileView.swift
//  Bond
//
//  Premium profile editing experience
//

import SwiftUI
import SwiftData
import PhotosUI

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var profile: UserProfile

    @State private var name: String = ""
    @State private var dateOfBirth: Date = Date()
    @State private var hasBirthday: Bool = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var showingSaveConfirmation = false
    @State private var isAnimating = false

    // Cropping
    @State private var photoToCrop: UIImage?
    @State private var showingCropper = false

    var body: some View {
        NavigationStack {
            ZStack {
                // Premium gradient background
                LinearGradient(
                    colors: [
                        Color.bondBackground,
                        Color.bondBackground,
                        Color.bondAccentPurple.opacity(0.05)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 32) {
                        // Profile photo section
                        photoSection
                            .scaleFadeIn(delay: 0.1)

                        // Name section
                        nameSection
                            .scaleFadeIn(delay: 0.15)

                        // Birthday section
                        birthdaySection
                            .scaleFadeIn(delay: 0.2)

                        // Zodiac display
                        if hasBirthday {
                            zodiacSection
                                .scaleFadeIn(delay: 0.25)
                        }

                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                }

                // Floating save button
                VStack {
                    Spacer()
                    saveButton
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        haptic(.light)
                        dismiss()
                    }
                    .foregroundColor(.bondTextSecondary)
                }
            }
            .onAppear {
                loadProfileData()
                withAnimation(.smoothSpring.delay(0.2)) {
                    isAnimating = true
                }
            }
            .onChange(of: selectedPhoto) { _, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        // Downsize large images to prevent memory issues
                        let resizedImage = downsizeImageIfNeeded(uiImage, maxDimension: 1500)
                        await MainActor.run {
                            photoToCrop = resizedImage
                            showingCropper = true
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $showingCropper) {
                if let image = photoToCrop {
                    ImageCropperView(image: image) { croppedData in
                        withAnimation(.smoothSpring) {
                            photoData = croppedData
                        }
                        photoToCrop = nil
                        haptic(.success)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Photo Section
    private var photoSection: some View {
        VStack(spacing: 20) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                ZStack {
                    // Glowing ring
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [.bondAccentTeal, .bondAccentPurple, .bondAccentCoral],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3
                        )
                        .frame(width: 140, height: 140)
                        .shadow(color: .bondAccentTeal.opacity(0.3), radius: 15)

                    // Photo or placeholder
                    if let photoData, let uiImage = UIImage(data: photoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 128, height: 128)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.bondCard, Color.bondCard.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 128, height: 128)
                            .overlay(
                                Text(profile.initials)
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundColor(.bondTextSecondary)
                            )
                    }

                    // Camera badge
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Circle()
                                .fill(Color.white)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(.black)
                                )
                                .shadow(color: .black.opacity(0.2), radius: 8)
                        }
                    }
                    .frame(width: 128, height: 128)
                }
            }
            .premiumButton()

            Text("Tap to change photo")
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
        }
    }

    // MARK: - Name Section
    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("NAME", systemImage: "person.fill")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            TextField("Your name", text: $name)
                .font(.bondTitle3)
                .foregroundColor(.white)
                .padding(20)
                .background(Color.bondCard)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            LinearGradient(
                                colors: [Color.bondBorder, Color.bondBorder.opacity(0.5)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        }
    }

    // MARK: - Birthday Section
    private var birthdaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("BIRTHDAY", systemImage: "gift.fill")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(spacing: 16) {
                // Toggle for birthday
                Toggle(isOn: $hasBirthday.animation(.smoothSpring)) {
                    HStack(spacing: 12) {
                        Image(systemName: "birthday.cake.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.bondAccentCoral)

                        Text("Add your birthday")
                            .font(.bondSubhead)
                            .foregroundColor(.white)
                    }
                }
                .tint(.bondAccentTeal)

                if hasBirthday {
                    DatePicker(
                        "Birthday",
                        selection: $dateOfBirth,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .tint(.bondAccentTeal)
                    .colorScheme(.dark)
                    .padding(.top, 8)
                }
            }
            .padding(20)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    // MARK: - Zodiac Section
    private var zodiacSection: some View {
        let zodiac = ZodiacSign.from(date: dateOfBirth) ?? .unknown

        return VStack(spacing: 16) {
            HStack(spacing: 16) {
                // Zodiac symbol
                Text(zodiac.symbol)
                    .font(.system(size: 48))
                    .frame(width: 80, height: 80)
                    .background(
                        LinearGradient(
                            colors: [.bondAccentPurple.opacity(0.3), .bondAccentCoral.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                LinearGradient(
                                    colors: [.bondAccentPurple.opacity(0.5), .bondAccentCoral.opacity(0.3)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(zodiac.rawValue)
                        .font(.bondHeadline)
                        .foregroundColor(.white)

                    Text(zodiac.element + " Sign")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)

                    if let age = calculateAge() {
                        Text("\(age) years old")
                            .font(.bondCaption)
                            .foregroundColor(.bondAccentTeal)
                    }
                }

                Spacer()
            }
        }
        .padding(20)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    // MARK: - Save Button
    private var saveButton: some View {
        Button {
            saveProfile()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))

                Text("Save Profile")
                    .font(.bondSubhead)
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                LinearGradient(
                    colors: [.white, .white.opacity(0.95)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: .white.opacity(0.2), radius: 20)
        }
        .premiumButton()
        .padding(.horizontal, 24)
        .padding(.bottom, 40)
        .background(
            LinearGradient(
                colors: [.clear, .bondBackground],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    // MARK: - Helper Functions
    private func loadProfileData() {
        name = profile.name
        if let dob = profile.dateOfBirth {
            dateOfBirth = dob
            hasBirthday = true
        }
        photoData = profile.photoData
    }

    private func saveProfile() {
        haptic(.success)

        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "User" : name
        profile.dateOfBirth = hasBirthday ? dateOfBirth : nil
        profile.photoData = photoData
        profile.updatedAt = Date()

        dismiss()
    }

    private func calculateAge() -> Int? {
        let calendar = Calendar.current
        let ageComponents = calendar.dateComponents([.year], from: dateOfBirth, to: Date())
        return ageComponents.year
    }

    /// Downsize large images to prevent memory issues during cropping
    private func downsizeImageIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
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

#Preview {
    EditProfileView(profile: UserProfile.preview)
        .modelContainer(for: [UserProfile.self], inMemory: true)
}
