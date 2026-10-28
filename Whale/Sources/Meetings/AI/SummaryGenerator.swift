import Foundation
import Observation

/// Writes and rewrites meeting summaries, one meeting at a time each.
@MainActor
@Observable
final class SummaryGenerator {
    private(set) var running: Set<UUID> = []
    private(set) var errors: [UUID: String] = [:]
    /// The summary being written, as it streams in.
    private(set) var drafts: [UUID: String] = [:]

    @ObservationIgnored private let store: MeetingStore
    @ObservationIgnored private let settings: MeetingAISettings

    init(store: MeetingStore, settings: MeetingAISettings) {
        self.store = store
        self.settings = settings
    }

    func isRunning(_ id: UUID) -> Bool { running.contains(id) }

    func generate(for meetingID: UUID, templateID: UUID? = nil) async {
        guard !running.contains(meetingID), let meeting = store.meeting(id: meetingID) else { return }
        let transcript = store.transcript(for: meetingID)
        guard !transcript.lines.isEmpty else {
            errors[meetingID] = "There's no transcript to summarise yet."
            return
        }
        let template = settings.template(id: templateID)
        running.insert(meetingID)
        errors[meetingID] = nil
        drafts[meetingID] = ""
        defer {
            running.remove(meetingID)
            drafts[meetingID] = nil
        }

        let store = store
        let runner = settings.runner { name, arguments in MeetingToolbox(store: store).call(name, arguments: arguments) }
        let request = AgentRequest(
            prompt: MeetingPrompts.summaryPrompt(meeting: meeting, transcript: transcript, template: template),
            systemPrompt: MeetingPrompts.summarySystem,
            model: settings.model,
            usesMeetingTools: false
        )
        var text = ""
        do {
            for try await event in runner.run(request) {
                switch event {
                case .textDelta(let delta): text += delta
                case .text(let whole): text = whole
                case .toolUse, .session: continue
                }
                drafts[meetingID] = MeetingPrompts.splitTitle(from: text).notes
            }
            let (title, markdown) = MeetingPrompts.splitTitle(from: text.trimmingCharacters(in: .whitespacesAndNewlines))
            guard !markdown.isEmpty else { throw AgentError.empty }
            if let title, var named = store.meeting(id: meetingID), named.hasPlaceholderTitle == true {
                named.title = title
                named.hasPlaceholderTitle = false
                store.save(named)
            }
            store.saveSummary(MeetingSummary(
                markdown: markdown,
                templateID: template.id,
                templateName: template.name,
                providerTitle: settings.provider.title,
                generatedAt: .now
            ), for: meetingID)
        } catch {
            errors[meetingID] = error.localizedDescription
        }
    }
}
