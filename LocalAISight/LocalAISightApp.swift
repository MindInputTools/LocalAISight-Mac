import SwiftUI

@main
struct LocalAISightApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: true))
        .commands {
            CommandGroup(replacing: .newItem) {}  // Remove "New Window"

            CommandMenu("Åtgärder") {
                Button("Beskriv fönster") {
                    // Trigger via notification since we don't have direct vm access here
                    NotificationCenter.default.post(name: .captureAndDescribe, object: nil)
                }
                .keyboardShortcut("r", modifiers: .command)
            }
        }

        // macOS 13+ Settings scene (replaces the sheet-based settings)
        Settings {
            SettingsView()
        }
    }
}

extension Notification.Name {
    static let captureAndDescribe = Notification.Name("captureAndDescribe")
}
