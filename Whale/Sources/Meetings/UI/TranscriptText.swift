import AppKit

/// The whole transcript as one styled string, so it selects and copies as one: the speaker and
/// time over each run of lines from the same person, then the live guesses in grey.
@MainActor
enum TranscriptText {
    static func make(lines: [TranscriptLine], tentative: [TentativeLine]) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for (index, line) in lines.enumerated() {
            if index == 0 || lines[index - 1].speakerLabel != line.speakerLabel {
                appendSpeaker(
                    line.speakerLabel,
                    color: line.track == .microphone ? MeetingsStyle.liveColor : .labelColor,
                    time: MeetingToolbox.clock(line.start),
                    to: result
                )
            }
            appendText(line.text, color: MeetingsStyle.inkColor, to: result)
        }
        for line in tentative {
            appendSpeaker(line.track == .microphone ? "Me" : "Them", color: .tertiaryLabelColor, time: nil, to: result)
            appendText(line.text, color: .tertiaryLabelColor, to: result)
        }
        if result.length > 0 {
            result.deleteCharacters(in: NSRange(location: result.length - 1, length: 1))
        }
        return result
    }

    private static func appendSpeaker(_ label: String, color: NSColor, time: String?, to result: NSMutableAttributedString) {
        let style = NSMutableParagraphStyle()
        style.paragraphSpacingBefore = result.length == 0 ? 0 : 16
        style.paragraphSpacing = 4
        result.append(NSAttributedString(string: label, attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: color,
            .paragraphStyle: style,
        ]))
        if let time {
            result.append(NSAttributedString(string: "  " + time, attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular),
                .foregroundColor: NSColor.tertiaryLabelColor,
                .paragraphStyle: style,
            ]))
        }
        result.append(NSAttributedString(string: "\n", attributes: [.paragraphStyle: style]))
    }

    private static func appendText(_ text: String, color: NSColor, to result: NSMutableAttributedString) {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 4
        style.paragraphSpacing = 2
        result.append(NSAttributedString(string: text + "\n", attributes: [
            .font: NSFont.systemFont(ofSize: 13),
            .foregroundColor: color,
            .paragraphStyle: style,
        ]))
    }
}
