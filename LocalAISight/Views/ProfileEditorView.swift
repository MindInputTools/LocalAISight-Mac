import SwiftUI

struct ProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss

    /// The profile to edit. Pass a fresh Profile() for "new".
    @State var profile: Profile
    let onSave: (Profile) -> Void

    @State private var availableModels: [String] = []
    @State private var isLoadingModels = true

    @AppStorage("useExternalServer") private var useExternalServer: Bool = false
    @AppStorage("externalIP") private var externalIP: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            Text(profile.name.isEmpty ? "Ny profil" : "Redigera profil")
                .font(.headline)
                .padding()

            Divider()

            Form {
                Section("Allmänt") {
                    LabeledContent("Namn") {
                        TextField("Profilnamn", text: $profile.name)
                            .textFieldStyle(.roundedBorder)
                    }
                    LabeledContent("Modell") {
                        if isLoadingModels {
                            ProgressView()
                                .scaleEffect(0.6)
                        } else {
                            Picker("", selection: $profile.model) {
                                ForEach(availableModels, id: \.self) { m in
                                    Text(m).tag(m)
                                }
                                // Allow typing a custom model name even if not listed
                                if !availableModels.contains(profile.model) && !profile.model.isEmpty {
                                    Text(profile.model + " (anpassad)").tag(profile.model)
                                }
                            }
                            .labelsHidden()
                        }
                    }
                }

                Section("Systemmeddelande") {
                    TextEditor(text: $profile.systemPrompt)
                        .font(.body)
                        .frame(minHeight: 70)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator, lineWidth: 0.5))
                }

                Section("Standardfråga") {
                    TextEditor(text: $profile.defaultPrompt)
                        .font(.body)
                        .frame(minHeight: 50)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator, lineWidth: 0.5))
                }

                Section("OCR-prompt") {
                    TextEditor(text: $profile.ocrPrompt)
                        .font(.body)
                        .frame(minHeight: 50)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator, lineWidth: 0.5))
                }
            }
            .formStyle(.grouped)
            .padding(.top, -12)

            Divider()

            HStack {
                Spacer()
                Button("Avbryt") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Spara") {
                    onSave(profile)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(profile.name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding()
        }
        .frame(width: 460, height: 560)
        .task { await loadModels() }
    }

    private func loadModels() async {
        isLoadingModels = true
        let client = OllamaClient()
        availableModels = await client.getModels(
            useExternal: useExternalServer,
            externalIP: externalIP.isEmpty ? nil : externalIP
        )
        isLoadingModels = false
    }
}
