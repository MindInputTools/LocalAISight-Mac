import SwiftUI

struct SettingsView: View {
    @AppStorage("useExternalServer") private var useExternalServer: Bool = false
    @AppStorage("externalIP") private var externalIP: String = ""

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text("Inställningar")
                .font(.headline)
                .padding()

            Divider()

            Form {
                Section("Ollama-server") {
                    Toggle("Använd extern Ollama-server", isOn: $useExternalServer)

                    if useExternalServer {
                        LabeledContent("IP-adress") {
                            TextField("t.ex. 192.168.1.100", text: $externalIP)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                }

                Section("Om") {
                    LabeledContent("Version") {
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Spacer()
                Button("Stäng") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: 360, height: 280)
    }
}
