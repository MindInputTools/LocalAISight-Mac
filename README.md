# LocalAISight — macOS

Native macOS port of LocalAISight, written in Swift and SwiftUI.  
Captures any window on screen and sends it to a locally running [Ollama](https://ollama.com) model for AI-generated descriptions — ideal for accessibility workflows.

## Requirements

| Requirement | Version |
|---|---|
| macOS | 13.0 Ventura or later |
| Xcode | 15 or later |
| Ollama | Any recent version running on `localhost:11434` |

> **ScreenCaptureKit** requires macOS 12.3+. The single-call screenshot API (`SCScreenshotManager`) requires macOS 14.0+; the app falls back to a stream-based approach on macOS 13.

## Features

All features from the Windows C# version are preserved:

- **Window capture** — pick any on-screen window via a native picker sheet
- **AI description** — sends the captured frame to Ollama as base64 JPEG
- **Profiles** — named configurations with custom system prompts, default questions, OCR prompts, and model selection
- **Model picker** — live list of available Ollama models; falls back gracefully if Ollama isn't running
- **External server support** — point to a remote Ollama instance by IP
- **Follow-up questions** — re-use the last captured image to ask additional questions
- **Markdown rendering** — AI responses rendered with full GFM support via WKWebView + marked.js, with light/dark mode support

## Architecture

```
LocalAISight/
├── LocalAISightApp.swift          # @main entry point
├── MainViewModel.swift            # Central @StateObject driving the UI
├── Models/
│   └── Profile.swift              # Codable profile data model
├── Services/
│   ├── OllamaClient.swift         # URLSession-based Ollama API client
│   ├── ProfilesService.swift      # JSON persistence (~/Library/Application Support)
│   ├── ProfilesStore.swift        # @MainActor shared state store (singleton)
│   └── ScreenCaptureService.swift # ScreenCaptureKit wrapper
└── Views/
    ├── ContentView.swift          # Main window layout
    ├── MarkdownView.swift         # WKWebView markdown renderer
    ├── WindowPickerView.swift     # Window selection sheet
    ├── ProfileEditorView.swift    # Profile create/edit sheet
    ├── ProfilesView.swift         # Profile list management sheet
    └── SettingsView.swift         # App settings sheet / Settings scene
```

### Framework mapping (Windows → macOS)

| Windows / C# | macOS / Swift |
|---|---|
| Windows.Graphics.Capture | ScreenCaptureKit |
| WebView2 | WKWebView (WebKit) |
| Markdig | marked.js (via CDN in WKWebView) |
| HttpClient | URLSession |
| System.Configuration | UserDefaults + @AppStorage |
| ProfilesService (file I/O) | FileManager + Application Support |
| INotifyPropertyChanged + WPF binding | @Published + @StateObject |
| HtmlAgilityPack post-processor | Handled entirely in JS/CSS |

## Building

1. Open `LocalAISight.xcodeproj` in Xcode.
2. Select your development team in **Signing & Capabilities**.
3. Build and run (⌘R).

On first launch macOS will ask for **Screen Recording** permission — grant it in **System Settings → Privacy & Security → Screen Recording**.

## Profile data location

Profiles are stored at:
```
~/Library/Application Support/LocalAISight/profiles.json
```

The JSON format is compatible with the Windows version (field names differ in casing: Swift uses camelCase, matching the C# serialisation defaults).

## Keyboard shortcuts

| Action | Shortcut |
|---|---|
| Capture and describe | ⌘R |
| Send follow-up question | ⌘↩ |
| Close/cancel sheets | Esc |

## Notes on sandboxing

The app runs **without the App Sandbox** (`com.apple.security.app-sandbox = false`) because:
- ScreenCaptureKit requires the user to have granted Screen Recording permission — this works in both sandboxed and non-sandboxed apps, but the entitlement approach is simpler without the sandbox.
- Localhost network access to Ollama is needed without restrictions.

If you want to distribute via the Mac App Store, you'll need to enable the sandbox and add the `com.apple.security.network.client` entitlement, plus ensure the Screen Recording usage description is present (it is, in Info.plist).
