//
//  AddPersonView.swift
//  Bond
//
//  Form for adding a new person
//

import SwiftUI
import PhotosUI

struct AddPersonView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name = ""
    @State private var relationshipType: RelationshipType = .friend
    @State private var customRelationshipLabel = ""
    @State private var birthday: Date?
    @State private var showBirthdayPicker = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var phoneNumber = ""
    @State private var selectedGender: Gender?

    // Cropping
    @State private var photoToCrop: UIImage?
    @State private var showingCropper = false
    @State private var isLoadingPhoto = false

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && birthday != nil
    }

    var body: some View {
        ZStack {
            Color.bondBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // White header
                headerView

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
                    .padding(.bottom, 120)
                }
            }

            // Bottom CTA
            VStack {
                Spacer()
                createButton
            }
        }
    }

    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.bondTextSecondary)
                    .frame(width: 36, height: 36)
                    .background(Color.bondCard)
                    .clipShape(Circle())
            }

            Spacer()

            Text("New Connection")
                .font(.bondHeadline)
                .foregroundColor(.white)

            Spacer()

            Button {
                savePerson()
            } label: {
                Text("Save")
                    .font(.bondSubhead)
                    .foregroundColor(isValid ? .bondAccentTeal : .bondTextMuted)
            }
            .disabled(!isValid)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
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
                    } else {
                        RoundedRectangle(cornerRadius: 32)
                            .fill(Color.black)
                            .frame(width: 128, height: 128)
                            .overlay(
                                Group {
                                    if isLoadingPhoto {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Image(systemName: "camera.fill")
                                            .font(.system(size: 32))
                                            .foregroundColor(.white.opacity(0.5))
                                    }
                                }
                            )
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

            Text("Add Photo")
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
                TextField("Name", text: $name)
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
                                Text("Optional")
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
                // Birthday picker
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
                            Text("Required")
                                .font(.bondSubhead)
                                .foregroundColor(.bondAccentCoral)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.bondInput)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                // Zodiac display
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

            // Info note
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "sparkles")
                    .foregroundColor(.bondPrimary)

                Text("Birthday helps us personalize suggestions and reminds you of important dates.")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }
            .padding(16)
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
        .sheet(isPresented: $showBirthdayPicker) {
            DatePickerSheet(selectedDate: $birthday)
        }
    }

    // MARK: - Create Button
    private var createButton: some View {
        Button {
            savePerson()
        } label: {
            HStack {
                Text("Create Connection")
                    .font(.bondSubhead)

                Image(systemName: "arrow.right")
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .stroke(
                        LinearGradient.bondGradientBorder,
                        lineWidth: 1
                    )
            )
        }
        .disabled(!isValid)
        .opacity(isValid ? 1 : 0.5)
        .padding(.horizontal, 24)
        .padding(.bottom, 32)
        .background(
            LinearGradient(
                colors: [.clear, .black, .black],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    // MARK: - Save
    private func savePerson() {
        guard isValid else { return }

        let fullName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        // Extra validation: ensure we have a valid name after trimming
        guard !fullName.isEmpty else { return }

        // Get custom label if relationship type is custom
        let customLabel: String? = relationshipType == .custom && !customRelationshipLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? customRelationshipLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            : nil

        let person = Person(
            name: fullName,
            relationshipType: relationshipType,
            customRelationshipLabel: customLabel,
            gender: selectedGender,
            birthday: birthday,
            photoData: photoData,
            phoneNumber: phoneNumber.isEmpty ? nil : phoneNumber
        )

        modelContext.insert(person)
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

// MARK: - Date Picker Sheet
struct DatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedDate: Date?
    @State private var tempDate = Date()

    var body: some View {
        NavigationStack {
            VStack {
                DatePicker(
                    "Birthday",
                    selection: $tempDate,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .padding()

                Spacer()
            }
            .background(Color.bondBackground)
            .navigationTitle("Select Birthday")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        selectedDate = tempDate
                        dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Rounded Shape Helper
struct RoundedShape: Shape {
    var corners: UIRectCorner
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

#Preview {
    AddPersonView()
}
