import Foundation

struct MarkdownBlock: Identifiable, Equatable {
    enum Kind: Equatable {
        case heading(level: Int)
        case bullet(depth: Int)
        case numbered(marker: String, depth: Int)
        case paragraph

        var isListItem: Bool {
            switch self {
            case .bullet, .numbered: true
            case .heading, .paragraph: false
            }
        }
    }

    let id: Int
    let kind: Kind
    let text: String

    static func parse(_ markdown: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        for rawLine in markdown.components(separatedBy: .newlines) {
            let indent = rawLine.prefix { $0 == " " || $0 == "\t" }.reduce(0) { $0 + ($1 == "\t" ? 4 : 1) }
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, line != "---" else { continue }
            let kind: Kind
            var text = line
            if let hashes = line.firstRange(of: #/^#{1,6} /#) {
                kind = .heading(level: line[hashes].count - 1)
                text = String(line[hashes.upperBound...])
            } else if let bullet = line.firstRange(of: #/^[-*•] /#) {
                kind = .bullet(depth: indent / 2)
                text = String(line[bullet.upperBound...])
            } else if let match = line.firstMatch(of: #/^(\d+)[.)] /#) {
                kind = .numbered(marker: "\(match.1).", depth: indent / 2)
                text = String(line[match.range.upperBound...])
            } else {
                kind = .paragraph
            }
            blocks.append(MarkdownBlock(id: blocks.count, kind: kind, text: text))
        }
        return blocks
    }
}
