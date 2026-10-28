import Foundation

enum MeetingLinkParser {
    private static let patterns: [(MeetingLink.Service, String)] = [
        (.googleMeet, #"https://meet\.google\.com/[a-z]{3}-[a-z]{4}-[a-z]{3}"#),
        (.zoom, #"https://[\w.-]*zoom\.us/(j|my|w)/[\w?=&./-]+"#),
        (.teams, #"https://teams\.(microsoft|live)\.com/(l/meetup-join|meet)/[^\s<>"]+"#),
    ]

    /// The first call link in any of `texts`, checked in order (URL, location, notes).
    static func link(in texts: [String?]) -> MeetingLink? {
        for text in texts.compactMap(\.self) {
            for (service, pattern) in patterns {
                guard let range = text.range(of: pattern, options: [.regularExpression, .caseInsensitive]),
                      let url = URL(string: String(text[range])) else { continue }
                return MeetingLink(service: service, url: url)
            }
        }
        return nil
    }

    static func meetCode(in text: String) -> String? {
        guard let range = text.range(of: #"[a-z]{3}-[a-z]{4}-[a-z]{3}"#, options: .regularExpression) else {
            return nil
        }
        return String(text[range])
    }
}
