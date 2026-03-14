import Foundation

struct Profile: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = ""
    var model: String = ""
    var systemPrompt: String = ""
    var defaultPrompt: String = ""
    var ocrPrompt: String = ""

    enum CodingKeys: String, CodingKey {
        case id, name, model, systemPrompt, defaultPrompt, ocrPrompt
    }

    // Failable init for legacy JSON without 'id' field
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id           = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        name         = (try? c.decode(String.self, forKey: .name)) ?? ""
        model        = (try? c.decode(String.self, forKey: .model)) ?? ""
        systemPrompt = (try? c.decode(String.self, forKey: .systemPrompt)) ?? ""
        defaultPrompt = (try? c.decode(String.self, forKey: .defaultPrompt)) ?? ""
        ocrPrompt    = (try? c.decode(String.self, forKey: .ocrPrompt)) ?? ""
    }

    init(id: UUID = UUID(), name: String = "", model: String = "",
         systemPrompt: String = "", defaultPrompt: String = "", ocrPrompt: String = "") {
        self.id = id
        self.name = name
        self.model = model
        self.systemPrompt = systemPrompt
        self.defaultPrompt = defaultPrompt
        self.ocrPrompt = ocrPrompt
    }
}
