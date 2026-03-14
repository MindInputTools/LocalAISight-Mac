import Foundation

/// Loads and saves the profiles.json file, mirroring the C# ProfilesService.
final class ProfilesService: Sendable {
    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("LocalAISight", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("profiles.json")
    }

    func load() async -> [Profile] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            return (try? decoder.decode([Profile].self, from: data)) ?? []
        } catch {
            print("ProfilesService.load error: \(error)")
            return []
        }
    }

    func save(_ profiles: [Profile]) async {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(profiles)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("ProfilesService.save error: \(error)")
        }
    }
}
