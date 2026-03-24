//
//  EditPersonView.swift
//  Bond
//
//  Form for editing an existing person
//

import SwiftUI
import PhotosUI

struct EditPersonView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var person: Person

    @State private var firstName: String = ""
    @State private var lastName: String = ""
    @State private var relationshipType: RelationshipType = .friend
    @State private var customRelationshipLabel: String = ""
    @State private var birthday: Date?
    @State private var showBirthdayPicker = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var phoneNumber: String = ""
    @State private var selectedGender: Gender?

    // Cropping
    @State private var photoToCrop: UIImage?
    @State private var showingCropper = false
    @State private var isLoadingPhoto = false

    private var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Photo picker
                        photoPickerSection

                        // Identity section
                        identitySection

                        // Relationship section
                        relationshipSection

                        // Birthday section
                        birthdaySection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 48)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(!isValid)
                }
            }
            .onAppear {
                loadPersonData()
            }
            .sheet(isPresented: $showBirthdayPicker) {
                DatePickerSheet(selectedDate: $birthday)
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Photo Picker
    private var photoPickerSection: some View {
        VStack(spacing: 12) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                ZStack {
                    if let photoData, let uiImage = UIImage(data: photoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 128, height: 128)
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                    } else if isLoadingPhoto {
                        RoundedRectangle(cornerRadius: 32)
                            .fill(Color.bondCard)
                            .frame(width: 128, height: 128)
                            .overlay(
                                ProgressView()
                                    .tint(.white)
                            )
                    } else {
                        PersonAvatar(person: person, size: 128)
                    }

                    // Edit badge
                    if !isLoadingPhoto {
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
                                    .offset(x: 8, y: 8)
                            }
                        }
                        .frame(width: 128, height: 128)
                    }
                }
            }
            .disabled(isLoadingPhoto)
            .onChange(of: selectedPhoto) { _, newValue in
                guard let newValue else { return }
                isLoadingPhoto = true

                Task.detached(priority: .userInitiated) {
                    do {
                        if let data = try await newValue.loadTransferable(type: Data.self),
                           let uiImage = UIImage(data: data) {
                            // Downsize large images on background thread
                            let resizedImage = await downsizeImageIfNeeded(uiImage, maxDimension: 1200)
                            await MainActor.run {
                                isLoadingPhoto = false
                                photoToCrop = resizedImage
                                showingCropper = true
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
            .fullScreenCover(isPresented: $showingCropper) {
                if let image = photoToCrop {
                    ImageCropperView(image: image) { croppedData in
                        photoData = croppedData
                        photoToCrop = nil
                    }
                }
            }

            Text("Change Photo")
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
        }
    }

    // MARK: - Identity Section
    private var identitySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Identity")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(spacing: 12) {
                TextField("First Name", text: $firstName)
                    .font(.bondBody)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .frame(height: 56)
                    .background(Color.bondInput)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                TextField("Last Name", text: $lastName)
                    .font(.bondBody)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .frame(height: 56)
                    .background(Color.bondInput)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                TextField("Phone Number", text: $phoneNumber)
                    .font(.bondBody)
                    .foregroundColor(.white)
                    .keyboardType(.phonePad)
                    .padding(.horizontal, 20)
                    .frame(height: 56)
                    .background(Color.bondInput)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                // Gender picker
                Menu {
                    Button {
                        selectedGender = nil
                    } label: {
                        Text("Not specified")
                    }
                    ForEach(Gender.allCases, id: \.self) { gender in
                        Button {
                            selectedGender = gender
                        } label: {
                            Label(gender.displayName, systemImage: gender.icon)
                        }
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Gender")
                                .font(.bondCaption)
                                .foregroundColor(.bondTextMuted)

                            if let gender = selectedGender {
                                HStack(spacing: 8) {
                                    Image(systemName: gender.icon)
                                        .font(.system(size: 14))
                                        .foregroundColor(.bondAccentTeal)
                                    Text(gender.displayName)
                                        .font(.bondBody)
                                        .foregroundColor(.white)
                                }
                            } else {
                                Text("Not specified")
                                    .font(.bondBody)
                                    .foregroundColor(.bondTextMuted)
                            }
                        }

                        Spacer()

                        Image(systemName: "chevron.down")
                            .foregroundColor(.bondTextMuted)
                    }
                    .padding(.horizontal, 20)
                    .frame(height: 56)
                    .background(Color.bondInput)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    // MARK: - Relationship Section
    private var relationshipSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("The Bond")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(spacing: 12) {
                Menu {
                    ForEach(RelationshipType.allCases, id: \.self) { type in
                        Button {
                            relationshipType = type
                            // Clear custom label if switching away from custom
                            if type != .custom {
                                customRelationshipLabel = ""
                            }
                        } label: {
                            Label(type.displayName, systemImage: type.icon)
                        }
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Relationship Type")
                                .font(.bondCaption)
                                .foregroundColor(.bondTextMuted)

                            Text(relationshipType.displayName)
                                .font(.bondBody)
                                .foregroundColor(.white)
                        }

                        Spacer()

                        Image(systemName: "chevron.down")
                            .foregroundColor(.bondTextMuted)
                    }
                    .padding(.horizontal, 20)
                    .frame(height: 56)
                    .background(Color.bondInput)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                // Custom relationship label text field
                if relationshipType == .custom {
                    TextField("e.g., Roommate, Neighbor, Ex...", text: $customRelationshipLabel)
                        .font(.bondBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .frame(height: 56)
                        .background(Color.bondInput)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
                        )
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .animation(.smoothSpring, value: relationshipType)
        }
    }

    // MARK: - Birthday Section
    private var birthdaySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Astrology & Dates")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            HStack(spacing: 12) {
                Button {
                    showBirthdayPicker.toggle()
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "birthday.cake.fill")
                                .foregroundColor(.bondAccentCoral)
                                .frame(width: 32, height: 32)
                                .background(Color.bondAccentCoral.opacity(0.2))
                                .clipShape(Circle())

                            Spacer()
                        }

                        Text("Birthday")
                            .font(.bondCaption)
                            .foregroundColor(.bondTextMuted)

                        if let birthday {
                            Text(birthday.formatted(date: .abbreviated, time: .omitted))
                                .font(.bondSubhead)
                                .foregroundColor(.white)
                        } else {
                            Text("Not set")
                                .font(.bondSubhead)
                                .foregroundColor(.bondTextMuted)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.bondInput)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(.bondAccentPurple)
                            .frame(width: 32, height: 32)
                            .background(Color.bondAccentPurple.opacity(0.2))
                            .clipShape(Circle())

                        Spacer()
                    }

                    Text("Zodiac")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)

                    if let birthday, let zodiac = ZodiacSign.from(date: birthday) {
                        Text("\(zodiac.symbol) \(zodiac.rawValue)")
                            .font(.bondSubhead)
                            .foregroundColor(.white)
                    } else {
                        Text("Auto")
                            .font(.bondSubhead)
                            .foregroundColor(.bondTextMuted)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.bondInput)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    // MARK: - Data Loading
    private func loadPersonData() {
        let nameParts = person.name.split(separator: " ", maxSplits: 1)
        firstName = nameParts.first.map(String.init) ?? ""
        lastName = nameParts.dropFirst().first.map(String.init) ?? ""
        relationshipType = person.relationshipType
        customRelationshipLabel = person.customRelationshipLabel ?? ""
        selectedGender = person.gender
        birthday = person.birthday
        photoData = person.photoData
        phoneNumber = person.phoneNumber ?? ""
    }

    private func saveChanges() {
        let fullName = [firstName, lastName]
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        // Get custom label if relationship type is custom
        let customLabel: String? = relationshipType == .custom && !customRelationshipLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? customRelationshipLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            : nil

        person.name = fullName
        person.relationshipType = relationshipType
        person.customRelationshipLabel = customLabel
        person.gender = selectedGender
        person.birthday = birthday
        person.photoData = photoData
        person.phoneNumber = phoneNumber.isEmpty ? nil : phoneNumber
        person.updatedAt = Date()
        person.ensureBirthdayImportantDate()

        dismiss()
    }

    /// Downsize large images to prevent memory issues during cropping
    private nonisolated func downsizeImageIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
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
    EditPersonView(person: Person.preview)
}
