import Foundation

/// The models each provider offers in the model menu.
enum ProviderModels {
    static let claude: [(id: String, title: String)] = [
        ("sonnet", "Sonnet"),
        ("opus", "Opus"),
        ("haiku", "Haiku"),
    ]

    /// The models Codex lists for the signed-in account, from the cache Codex keeps.
    static func codex() -> [(id: String, title: String)] {
        let url = URL(fileURLWithPath: NSHomeDirectory()).appending(path: ".codex/models_cache.json")
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = object["models"] as? [[String: Any]] else { return [] }
        return models
            .filter { $0["visibility"] as? String == "list" }
            .sorted { ($0["priority"] as? Int ?? 99) < ($1["priority"] as? Int ?? 99) }
            .compactMap { model in
                guard let slug = model["slug"] as? String else { return nil }
                return (slug, model["display_name"] as? String ?? slug)
            }
    }
}
