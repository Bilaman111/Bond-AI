//
//  NotesTabView.swift
//  Bond
//
//  Memories tab - stores details about a person for better suggestions
//

import SwiftUI
import SwiftData

struct NotesTabView: View {
    @Environment(\.modelContext) private var modelContext
    let person: Person
    let onAddMemory: () -> Void
    let onEditMemory: (Memory) -> Void

    private var sortedMemories: [Memory] {
        person.memories.sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        VStack(spacing: 16) {
            if person.memories.isEmpty {
                emptyState
            } else {
                // Hint text when there are memories
                Text("Specific details help us suggest better dates and gifts")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)

                memoriesList
            }

            addMemoryButton
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    // MARK: - Memories List
    private var memoriesList: some View {
        VStack(spacing: 12) {
            ForEach(sortedMemories) { memory in
                NoteRowView(
                    memory: memory,
                    onEdit: { onEditMemory(memory) },
                    onDelete: { deleteMemory(memory) }
                )
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 48))
                .foregroundColor(.bondTextMuted)

            VStack(spacing: 8) {
                Text("Nothing to remember yet")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text("Add their favorite things, pet peeves, and little details.\nThe more you save, the better your suggestions become.")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    // MARK: - Add Memory Button
    private var addMemoryButton: some View {
        Button {
            onAddMemory()
        } label: {
            HStack {
                Image(systemName: "plus")
                Text("Add Something")
            }
            .font(.bondSubhead)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorderMedium, style: StrokeStyle(lineWidth: 1, dash: [8]))
            )
        }
        .premiumButton()
    }

    // MARK: - Actions
    private func deleteMemory(_ memory: Memory) {
        withAnimation(.smoothSpring) {
            modelContext.delete(memory)
        }
    }
}

// MARK: - Note Row View
struct NoteRowView: View {
    let memory: Memory
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button {
            haptic(.light)
            onEdit()
        } label: {
            HStack(alignment: .top, spacing: 16) {
                // Type icon
                Image(systemName: memory.type.icon)
                    .foregroundColor(memory.type.color)
                    .frame(width: 40, height: 40)
                    .background(memory.type.color.opacity(0.15))
                    .clipShape(Circle())

                // Content
                VStack(alignment: .leading, spacing: 6) {
                    Text(memory.type.displayName)
                        .font(.bondMicro)
                        .foregroundColor(.bondTextMuted)
                        .textCase(.uppercase)
                        .tracking(0.5)

                    Text(memory.text)
                        .font(.bondBody)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)

                    // Tags
                    if !memory.tags.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(memory.tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.bondMicro)
                                    .foregroundColor(.bondTextMuted)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.white.opacity(0.05))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.top, 4)
                    }

                    // Photo thumbnails
                    if memory.hasPhotos {
                        MemoryPhotosRow(photosData: memory.photosData)
                            .padding(.top, 8)
                    }
                }

                Spacer()

                // Menu
                Menu {
                    Button {
                        onEdit()
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        haptic(.warning)
                        onDelete()
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16))
                        .foregroundColor(.bondTextMuted)
                        .frame(width: 32, height: 32)
                }
            }
            .padding(16)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        NotesTabView(
            person: Person.preview,
            onAddMemory: {},
            onEditMemory: { _ in }
        )
    }
}
