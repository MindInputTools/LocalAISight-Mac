import Foundation
import Combine

/// Shared state store for profiles — mirrors the C# ProfilesStore singleton.
@MainActor
class ProfilesStore: ObservableObject {
    static let shared = ProfilesStore()

    @Published var profiles: [Profile] = []
    @Published var activeProfile: Profile?

    private let service = ProfilesService()
    private let activeProfileKey = "SelectedProfile"

    private init() {}

    func load() async {
        profiles = await service.load()
        // Restore last active profile
        if let saved = UserDefaults.standard.string(forKey: activeProfileKey),
           !saved.isEmpty,
           let found = profiles.first(where: { $0.name == saved }) {
            activeProfile = found
        }
    }

    func save() async {
        await service.save(profiles)
    }

    func setActive(_ profile: Profile?) {
        activeProfile = profile
        UserDefaults.standard.set(profile?.name ?? "", forKey: activeProfileKey)
    }

    func add(_ profile: Profile) async {
        profiles.append(profile)
        await save()
    }

    func update(_ profile: Profile) async {
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[idx] = profile
            await save()
        }
    }

    func delete(_ profile: Profile) async {
        profiles.removeAll { $0.id == profile.id }
        if activeProfile?.id == profile.id { activeProfile = nil }
        await save()
    }
}
