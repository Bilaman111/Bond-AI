//
//  ImageCropperView.swift
//  Bond
//
//  Circular image cropper for profile photos
//

import SwiftUI

struct ImageCropperView: View {
    @Environment(\.dismiss) private var dismiss

    let image: UIImage
    let onCrop: (Data?) -> Void

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var viewSize: CGFloat = 0

    private let cropSize: CGFloat = 280
    private let minScale: CGFloat = 1.0
    private let maxScale: CGFloat = 4.0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView

                Spacer()

                // Crop area
                cropArea

                Spacer()

                // Instructions
                Text("Pinch to zoom, drag to position")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
                    .padding(.bottom, 24)

                // Actions
                actionButtons
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Header
    private var headerView: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.bondBody)
                    .foregroundColor(.white)
            }

            Spacer()

            Text("Crop Photo")
                .font(.bondHeadline)
                .foregroundColor(.white)

            Spacer()

            // Invisible button for balance
            Text("Cancel")
                .font(.bondBody)
                .foregroundColor(.clear)
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 24)
    }

    // MARK: - Crop Area
    private var cropArea: some View {
        GeometryReader { geometry in
            ZStack {
                // Image
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .scaleEffect(scale)
                    .offset(offset)
                    .frame(width: geometry.size.width, height: geometry.size.width)
                    .clipped()

                // Overlay with cutout
                cropOverlay(size: geometry.size.width)

                // Circle guide
                Circle()
                    .strokeBorder(Color.white, lineWidth: 2)
                    .frame(width: cropSize, height: cropSize)
            }
            .frame(width: geometry.size.width, height: geometry.size.width)
            .gesture(
                SimultaneousGesture(
                    MagnificationGesture()
                        .onChanged { value in
                            let newScale = lastScale * value
                            scale = min(max(newScale, minScale), maxScale)
                        }
                        .onEnded { _ in
                            lastScale = scale
                            constrainOffset()
                        },
                    DragGesture()
                        .onChanged { value in
                            offset = CGSize(
                                width: lastOffset.width + value.translation.width,
                                height: lastOffset.height + value.translation.height
                            )
                        }
                        .onEnded { _ in
                            lastOffset = offset
                            constrainOffset()
                        }
                )
            )
            .onAppear {
                viewSize = geometry.size.width
            }
            .onChange(of: geometry.size.width) { _, newValue in
                viewSize = newValue
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .padding(.horizontal, 24)
    }

    private func cropOverlay(size: CGFloat) -> some View {
        ZStack {
            // Semi-transparent overlay
            Rectangle()
                .fill(Color.black.opacity(0.6))

            // Clear circle cutout
            Circle()
                .frame(width: cropSize, height: cropSize)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
    }

    // MARK: - Actions
    private var actionButtons: some View {
        HStack(spacing: 16) {
            Button {
                // Reset
                withAnimation(.spring(response: 0.3)) {
                    scale = 1.0
                    lastScale = 1.0
                    offset = .zero
                    lastOffset = .zero
                }
            } label: {
                Text("Reset")
                    .font(.bondSubhead)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.bondCard)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            Button {
                cropImage()
            } label: {
                Text("Done")
                    .font(.bondSubhead)
                    .fontWeight(.semibold)
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.bondPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 32)
    }

    // MARK: - Helpers

    private func constrainOffset() {
        // Calculate the visible area after scaling
        let imageSize = min(image.size.width, image.size.height)
        let scaledSize = imageSize * scale

        // Maximum offset to keep image within crop circle
        let maxOffset = (scaledSize - cropSize) / 2

        withAnimation(.spring(response: 0.3)) {
            offset = CGSize(
                width: min(max(offset.width, -maxOffset), maxOffset),
                height: min(max(offset.height, -maxOffset), maxOffset)
            )
            lastOffset = offset
        }
    }

    private func cropImage() {
        // Get image dimensions
        let imageWidth = image.size.width
        let imageHeight = image.size.height

        // The view is a square of size `viewSize`
        // scaledToFill means the image is scaled so the smaller dimension fills the view
        let baseScale: CGFloat
        if imageWidth > imageHeight {
            // Landscape image: height fills the view
            baseScale = viewSize / imageHeight
        } else {
            // Portrait or square image: width fills the view
            baseScale = viewSize / imageWidth
        }

        // Total scale applied to the image (base + user zoom)
        let totalScale = baseScale * scale

        // Size of the crop circle in image coordinates
        let cropSizeInImage = cropSize / totalScale

        // The image center in view coordinates (before offset) is at viewSize/2, viewSize/2
        // The crop circle center in view coordinates is also at viewSize/2, viewSize/2
        // With offset applied, the crop circle effectively moves by -offset relative to the image

        // Calculate the center of the crop area in image coordinates
        // The image is centered in the view, so its center is at (imageWidth/2, imageHeight/2)
        // The offset in screen points needs to be converted to image points
        let offsetInImageX = -offset.width / totalScale
        let offsetInImageY = -offset.height / totalScale

        let cropCenterX = imageWidth / 2 + offsetInImageX
        let cropCenterY = imageHeight / 2 + offsetInImageY

        // Calculate crop rect
        let cropRect = CGRect(
            x: cropCenterX - cropSizeInImage / 2,
            y: cropCenterY - cropSizeInImage / 2,
            width: cropSizeInImage,
            height: cropSizeInImage
        )

        // Clamp crop rect to image bounds
        let clampedRect = CGRect(
            x: max(0, min(cropRect.origin.x, imageWidth - cropRect.width)),
            y: max(0, min(cropRect.origin.y, imageHeight - cropRect.height)),
            width: min(cropRect.width, imageWidth),
            height: min(cropRect.height, imageHeight)
        )

        // Crop the image
        guard let cgImage = image.cgImage,
              let croppedCgImage = cgImage.cropping(to: clampedRect) else {
            onCrop(nil)
            dismiss()
            return
        }

        // Output a square image (let the view clip it to circle/rounded rect)
        let outputSize = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: outputSize)

        let croppedImage = renderer.image { _ in
            let rect = CGRect(origin: .zero, size: outputSize)
            UIImage(cgImage: croppedCgImage).draw(in: rect)
        }

        // Convert to data
        let data = croppedImage.jpegData(compressionQuality: 0.85)
        onCrop(data)
        dismiss()
    }
}

#Preview {
    ImageCropperView(
        image: UIImage(systemName: "person.fill")!,
        onCrop: { _ in }
    )
}
