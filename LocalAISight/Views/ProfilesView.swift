import SwiftUI

struct ProfilesView: View {
    @ObservedObject var store: ProfilesStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProfile: Profile?
    @State private var showEditor = false
    @State private var editingProfile: Profile?
    @State private var profileToDelete: Profile?
    @State private var showDeleteConfirm = false

    var body: some View {
        VStack(spacing: 0) {
            Text("Profiler")
                .font(.headline)
                .padding()

            Divider()

            List(store.profiles, id: \.id, selection: $selectedProfile) { profile in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile.name)
                            .font(.body)
                        Text(profile.model.isEmpty ? "Ingen modell vald" : profile.model)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if store.activeProfile?.id == profile.id {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }
                .tag(profile)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    editingProfile = profile
                    showEditor = true
                }
            }
            .listStyle(.inset(alternatesRowBackgrounds: true))

            Divider()

            HStack(spacing: 8) {
                Button {
                    editingProfile = nil
                    showEditor = true
                } label: {
                    Label("Ny", systemImage: "plus")
                }

                Button {
                    if let p = selectedProfile {
                        editingProfile = p
                        showEditor = true
                    }
                } label: {
                    Label("Redigera", systemImage: "pencil")
                }
                .disabled(selectedProfile == nil)

                Button(role: .destructive) {
                    profileToDelete = selectedProfile
                    showDeleteConfirm = true
                } label: {
                    Label("Ta bort", systemImage: "trash")
                }
                .disabled(selectedProfile == nil)

                Spacer()

                Button("Stäng") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(10)
            .background(.bar)
        }
        .frame(width: 380, height: 420)
        .sheet(isPresented: $showEditor) {
            ProfileEditorView(
                profile: editingProfile ?? Profile()
            ) { saved in
                Task {
                    if let existing = editingProfile {
                        var updated = saved
                        updated.id = existing.id
                        await store.update(updated)
                    } else {
                        await store.add(saved)
                    }
                }
            }
        }
        .confirmationDialog(
            "Radera profil '\(profileToDelete?.name ?? "")'?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Radera", role: .destructive) {
                if let p = profileToDelete {
                    Task { await store.delete(p) }
                }
            }
            Button("Avbryt", role: .cancel) {}
        }
    }
}
