import Foundation

/// What the Meet extension sees in a call tab, posted about twice a second while in a call.
struct MeetCallSnapshot: Decodable, Sendable, Equatable {
    var code: String?
    var title: String?
    var inCall: Bool
    var participants: [String]
    var speaking: [String]
    /// "tiles" when read from the speaking indicators, "captions" when read from Meet's captions.
    var source: String?

    init(code: String?, title: String?, inCall: Bool, participants: [String] = [], speaking: [String] = [], source: String? = nil) {
        self.code = code
        self.title = title
        self.inCall = inCall
        self.participants = participants
        self.speaking = speaking
        self.source = source
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        code = try container.decodeIfPresent(String.self, forKey: .code)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        inCall = try container.decodeIfPresent(Bool.self, forKey: .inCall) ?? false
        participants = try container.decodeIfPresent([String].self, forKey: .participants) ?? []
        speaking = try container.decodeIfPresent([String].self, forKey: .speaking) ?? []
        source = try container.decodeIfPresent(String.self, forKey: .source)
    }

    private enum CodingKeys: String, CodingKey {
        case code, title, inCall, participants, speaking, source
    }
}
