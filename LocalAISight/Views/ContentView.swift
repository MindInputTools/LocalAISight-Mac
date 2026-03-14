import SwiftUI
import ScreenCaptureKit

struct ContentView: View {
    @StateObject private var vm = MainViewModel()

    @State private var showWindowPicker = false
    @State private var showProfiles = false
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            // ── Toolbar row ────────────────────────────────────────────────
            toolbarRow
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.bar)

            Divider()

            // ── Markdown output area ───────────────────────────────────────
            MarkdownView(markdown: vm.markdownOutput)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            // ── Status + input bar ─────────────────────────────────────────
            inputRow
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.bar)
        }
        .frame(minWidth: 620, minHeight: 460)
        .sheet(isPresented: $showWindowPicker) {
            WindowPickerView(captureService: vm.captureService)
        }
        .sheet(isPresented: $showProfiles) {
            ProfilesView(store: vm.profilesStore)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        // Reload models when settings sheet closes
        .onChange(of: showSettings) { isShowing in
            if !isShowing { Task { await vm.refreshModels() } }
        }
    }

    // MARK: - Toolbar

    @ViewBuilder
    private var toolbarRow: some View {
        HStack(spacing: 8) {
            // Window selection button
            Button {
                showWindowPicker = true
            } label: {
                Label(
                    vm.captureService.selectedWindow?.title.map { truncate($0, 28) } ?? "Välj fönster",
                    systemImage: "rectangle.dashed.and.paperclip"
                )
                .lineLimit(1)
            }
            .help("Välj vilket fönster som ska fångas")

            Button {
                Task { await vm.captureAndDescribe() }
            } label: {
                Label("Beskriv!", systemImage: "eye")
            }
            .disabled(vm.captureService.selectedWindow == nil || vm.isLoading)
            .keyboardShortcut("r", modifiers: .command)
            .help("Fånga och beskriv det valda fönstret (⌘R)")

            Divider().frame(height: 20)

            // Profile picker
            Picker("", selection: Binding(
                get: { vm.profilesStore.activeProfile },
                set: { vm.profilesStore.setActive($0) }
            )) {
                Text("Ingen profil").tag(Optional<Profile>.none)
                ForEach(vm.profilesStore.profiles) { p in
                    Text(p.name).tag(Optional(p))
                }
            }
            .labelsHidden()
            .frame(width: 160)
            .help("Välj profil")

            Button {
                showProfiles = true
            } label: {
                Label("Profiler", systemImage: "person.crop.rectangle.stack")
                    .labelStyle(.iconOnly)
            }
            .help("Hantera profiler")

            Spacer()

            // Model picker
            if !vm.availableModels.isEmpty {
                Picker("Modell", selection: $vm.selectedModel) {
                    ForEach(vm.availableModels, id: \.self) { m in
                        Text(m).tag(m)
                    }
                }
                .frame(width: 200)
                .help("Välj AI-modell")
            } else {
                Text("Inga modeller — starta Ollama")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .help("Inställningar")
        }
    }

    // MARK: - Input bar

    @ViewBuilder
    private var inputRow: some View {
        HStack(spacing: 8) {
            // Status indicator
            if vm.isLoading {
                ProgressView()
                    .scaleEffect(0.7)
                    .frame(width: 20)
            } else if !vm.statusText.isEmpty {
                Image(systemName: "info.circle")
                    .foregroundStyle(.secondary)
                    .frame(width: 20)
            }

            if !vm.statusText.isEmpty {
                Text(vm.statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            TextField("Ställ en följdfråga…", text: $vm.userQuestion)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 340)
                .onSubmit { Task { await vm.askWithLastImage() } }

            Button {
                Task { await vm.askWithLastImage() }
            } label: {
                Label("Skicka fråga", systemImage: "paperplane.fill")
                    .labelStyle(.titleOnly)
            }
            .disabled(vm.lastCapturedImage == nil || vm.isLoading)
            .keyboardShortcut(.return, modifiers: .command)
            .help("Fråga om den senaste bilden (⌘↩)")
        }
    }

    // MARK: - Helpers

    private func truncate(_ s: String, _ max: Int) -> String {
        s.count <= max ? s : String(s.prefix(max)) + "…"
    }
}

#Preview {
    ContentView()
}
