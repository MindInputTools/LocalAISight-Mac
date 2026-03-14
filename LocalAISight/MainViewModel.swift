import Foundation
import SwiftUI
import ScreenCaptureKit

@MainActor
class MainViewModel: ObservableObject {
    // MARK: - Services
    let profilesStore = ProfilesStore.shared
    let captureService = ScreenCaptureService()
    let ollamaClient = OllamaClient()

    // MARK: - Published state
    @Published var availableModels: [String] = []
    @Published var selectedModel: String = ""
    @Published var userQuestion: String = ""
    @Published var markdownOutput: String = "# Välkommen till LocalAISight!\n\n1. Välj ett fönster med **Välj Fönster**-knappen.\n2. Skriv en fråga i textfältet eller lämna tomt för standardfrågan.\n3. Klicka **Beskriv!** för att få en AI-beskrivning av det valda fönstret.\n\nDu kan hantera profiler och inställningar i menyn."
    @Published var statusText: String = ""
    @Published var isLoading: Bool = false
    @Published var lastCapturedImage: String? = nil

    // MARK: - Settings (stored in UserDefaults)
    @AppStorage("useExternalServer") var useExternalServer: Bool = false
    @AppStorage("externalIP") var externalIP: String = ""

    // MARK: - Init

    init() {
        Task {
            await profilesStore.load()
            await refreshModels()
            // Sync selected model from active profile
            if let active = profilesStore.activeProfile, !active.model.isEmpty {
                selectedModel = active.model
            }
        }

        // Keep selectedModel in sync when active profile changes
        profilesStore.$activeProfile
            .receive(on: RunLoop.main)
            .sink { [weak self] profile in
                if let model = profile?.model, !model.isEmpty {
                    self?.selectedModel = model
                }
            }
            .store(in: &cancellables)
    }

    private var cancellables = Set<AnyCancellable>()

    // MARK: - Window picker

    func refreshWindows() async {
        await captureService.refreshWindows()
    }

    // MARK: - Capture & describe

    func captureAndDescribe() async {
        guard let window = captureService.selectedWindow else {
            statusText = "Välj ett fönster först!"
            return
        }
        isLoading = true
        statusText = "Fångar bild..."
        do {
            let base64 = try await captureService.captureFrame(from: window)
            lastCapturedImage = base64
            statusText = "AI:n tänker..."
            await sendToAI(imageBase64: base64)
        } catch {
            statusText = "Fel: \(error.localizedDescription)"
            isLoading = false
        }
    }

    // MARK: - Ask (re-use last image)

    func askWithLastImage() async {
        guard let base64 = lastCapturedImage else {
            statusText = "Ingen bild finns att fråga om än!"
            return
        }
        isLoading = true
        statusText = "AI:n tänker..."
        await sendToAI(imageBase64: base64)
    }

    // MARK: - Internal AI call

    private func sendToAI(imageBase64: String) async {
        let result = await ollamaClient.getDescription(
            imageBase64: imageBase64,
            question: userQuestion.isEmpty ? nil : userQuestion,
            model: selectedModel.isEmpty ? nil : selectedModel,
            activeProfile: profilesStore.activeProfile,
            useExternal: useExternalServer,
            externalIP: externalIP.isEmpty ? nil : externalIP
        )
        markdownOutput = result
        statusText = "Klar — modell: \(selectedModel)"
        isLoading = false
    }

    // MARK: - Models

    func refreshModels() async {
        let models = await ollamaClient.getModels(
            useExternal: useExternalServer,
            externalIP: externalIP.isEmpty ? nil : externalIP
        )
        availableModels = models
        // Keep selected model if it's still valid
        if !models.isEmpty && !models.contains(selectedModel) {
            selectedModel = profilesStore.activeProfile?.model ?? models.first ?? ""
        }
    }
}

// MARK: - Combine import shim
import Combine
