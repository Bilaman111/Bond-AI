//
//  MemoryPhotosView.swift
//  Bond
//
//  Reusable photo components for memory/notes
//

import SwiftUI
import PhotosUI

// MARK: - Photo Thumbnail
struct MemoryPhotoThumbnail: View {
    let data: Data
    var size: CGFloat = 60
    var cornerRadius: CGFloat = 12
    var onDelete: (() -> Void)?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            photoImage
            deleteButton
        }
    }

    @ViewBuilder
    private var photoImage: some View {
        if let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        } else {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Color.bondCard)
                .frame(width: size, height: size)
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(.bondTextMuted)
                )
        }
    }

    @ViewBuilder
    private var deleteButton: some View {
        if let onDelete = onDelete {
            Button {
                haptic(.light)
                onDelete()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .background(Circle().fill(Color.black.opacity(0.6)))
            }
            .offset(x: 6, y: -6)
        }
    }
}

// MARK: - Photos Row (for display in list)
struct MemoryPhotosRow: View {
    let photosData: [Data]
    var maxVisible: Int = 3
    var size: CGFloat = 40

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<min(photosData.count, maxVisible), id: \.self) { index in
                photoThumbnail(for: photosData[index])
            }

            if photosData.count > maxVisible {
                Text("+\(photosData.count - maxVisible)")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
                    .frame(width: size, height: size)
                    .background(Color.bondCard)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    @ViewBuilder
    private func photoThumbnail(for data: Data) -> some View {
        if let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

// MARK: - Photos Picker Section (for add/edit views)
struct MemoryPhotosPickerSection: View {
    @Binding var photosData: [Data]
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var isLoadingPhotos = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerRow
            photosScrollView
        }
        .onChange(of: selectedPhotos) { _, newValue in
            loadPhotos(from: newValue)
        }
    }

    private var headerRow: some View {
        HStack {
            Text("PHOTOS")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            Spacer()

            if !photosData.isEmpty {
                Text("\(photosData.count) photo\(photosData.count == 1 ? "" : "s")")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
            }
        }
    }

    private var photosScrollView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                addPhotoButton
                loadingIndicator
                existingPhotos
            }
        }
    }

    private var addPhotoButton: some View {
        PhotosPicker(
            selection: $selectedPhotos,
            maxSelectionCount: 10,
            matching: .images
        ) {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 24))
                    .foregroundColor(.bondTextSecondary)
            }
            .frame(width: 80, height: 80)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, style: StrokeStyle(lineWidth: 1, dash: [6]))
            )
        }
    }

    @ViewBuilder
    private var loadingIndicator: some View {
        if isLoadingPhotos {
            BouncingDotsLoader()
                .frame(width: 80, height: 80)
        }
    }

    private var existingPhotos: some View {
        ForEach(Array(photosData.enumerated()), id: \.offset) { index, data in
            MemoryPhotoThumbnail(
                data: data,
                size: 80,
                cornerRadius: 16,
                onDelete: {
                    withAnimation(.smoothSpring) {
                        if index < photosData.count {
                            photosData.remove(at: index)
                        }
                    }
                }
            )
        }
    }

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
}

// MARK: - Full Photo Grid (for viewing all photos)
struct MemoryPhotosGrid: View {
    let photosData: [Data]
    @State private var selectedPhotoIndex: Int?

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Array(photosData.enumerated()), id: \.offset) { index, data in
                gridItem(for: data, at: index)
            }
        }
        .fullScreenCover(item: Binding(
            get: { selectedPhotoIndex.map { PhotoViewerItem(index: $0) } },
            set: { selectedPhotoIndex = $0?.index }
        )) { item in
            PhotoViewerView(photosData: photosData, initialIndex: item.index)
        }
    }

    @ViewBuilder
    private func gridItem(for data: Data, at index: Int) -> some View {
        if let uiImage = UIImage(data: data) {
            Button {
                selectedPhotoIndex = index
            } label: {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 100)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

// MARK: - Photo Viewer Item (for fullscreen)
struct PhotoViewerItem: Identifiable {
    let index: Int
    var id: Int { index }
}

// MARK: - Full Screen Photo Viewer
struct PhotoViewerView: View {
    let photosData: [Data]
    let initialIndex: Int
    @Environment(\.dismiss) private var dismiss
    @State private var currentIndex: Int

    init(photosData: [Data], initialIndex: Int) {
        self.photosData = photosData
        self.initialIndex = initialIndex
        _currentIndex = State(initialValue: initialIndex)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            photoTabView
            closeButton
            photoCounter
        }
    }

    private var photoTabView: some View {
        TabView(selection: $currentIndex) {
            ForEach(Array(photosData.enumerated()), id: \.offset) { index, data in
                photoPage(for: data)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
    }

    @ViewBuilder
    private func photoPage(for data: Data) -> some View {
        if let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
        }
    }

    private var closeButton: some View {
        VStack {
            HStack {
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                }
                .padding()
            }
            Spacer()
        }
    }

    private var photoCounter: some View {
        VStack {
            Spacer()
            Text("\(currentIndex + 1) / \(photosData.count)")
                .font(.bondCaption)
                .foregroundColor(.white.opacity(0.7))
                .padding(.bottom, 60)
        }
    }
}

#Preview("Photo Picker") {
    ZStack {
        Color.bondBackground.ignoresSafeArea()
        VStack {
            MemoryPhotosPickerSection(photosData: .constant([]))
                .padding()
        }
    }
}

#Preview("Photo Row") {
    ZStack {
        Color.bondBackground.ignoresSafeArea()
        MemoryPhotosRow(photosData: [])
    }
}
