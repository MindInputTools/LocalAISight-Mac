import SwiftUI
import ScreenCaptureKit

/// Sheet that lists all capturable windows so the user can select one.
struct WindowPickerView: View {
    @ObservedObject var captureService: ScreenCaptureService
    @Environment(\.dismiss) private var dismiss
    @State private var isLoading = true

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Välj fönster")
                    .font(.headline)
                Spacer()
                Button("Uppdatera") {
                    Task { await reload() }
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
            }
            .padding()
            .background(.bar)

            Divider()

            if isLoading {
                ProgressView("Hämtar fönster...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if captureService.availableWindows.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "rectangle.on.rectangle.slash")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("Inga fönster hittades")
                        .font(.headline)
                    Text("Kontrollera att du gett LocalAISight skärminspelningsbehörighet i Systeminställningar.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(captureService.availableWindows, id: \.windowID) { (window: SCWindow) in
                    Button {
                        captureService.selectedWindow = window
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            // App icon
                            if let app = window.owningApplication {
                                AppIconView(bundleID: app.bundleIdentifier)
                                    .frame(width: 32, height: 32)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(window.title ?? "Namnlöst fönster")
                                    .font(.body)
                                    .lineLimit(1)
                                if let appName = window.owningApplication?.applicationName {
                                    Text(appName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if captureService.selectedWindow?.windowID == window.windowID {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            HStack {
                Spacer()
                Button("Avbryt") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding()
            .background(.bar)
        }
        .frame(width: 420, height: 500)
        .task { await reload() }
    }

    private func reload() async {
        isLoading = true
        await captureService.refreshWindows()
        isLoading = false
    }
}

/// Small helper that fetches the app icon for a given bundle ID.
struct AppIconView: View {
    let bundleID: String

    var body: some View {
        if let path = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)?.path,
           let icon = NSImage(contentsOfFile: "\(path)/Contents/Resources/AppIcon.icns") {
            Image(nsImage: icon)
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: "app.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.secondary)
        }
    }
}
