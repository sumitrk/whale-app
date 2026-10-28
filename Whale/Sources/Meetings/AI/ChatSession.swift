import Foundation
import Observation

/// A conversation about the user's meetings: about one meeting when opened from it, or about
/// all of them from Home.
@MainActor
@Observable
final class ChatSession {
    private(set) var messages: [ChatMessage]
    private(set) var isResponding = false
    private(set) var error: String?
    let scopeID: UUID?

    @ObservationIgnored private let store: MeetingStore
    @ObservationIgnored private let settings: MeetingAISettings
    /// The provider's own conversation id, so follow-ups continue instead of starting over.
    @ObservationIgnored private var providerSession: (provider: AIProvider, id: String)?
    @ObservationIgnored private var task: Task<Void, Never>?

    init(scopeID: UUID?, store: MeetingStore, settings: MeetingAISettings) {
        self.scopeID = scopeID
        self.store = store
        self.settings = settings
        messages = scopeID.map(store.chat(for:)) ?? []
    }

    func send(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isResponding else { return }
        let history = messages
        messages.append(ChatMessage(role: .user, text: question))
        let reply = ChatMessage(role: .assistant, text: "")
        messages.append(reply)
        isResponding = true
        error = nil

        let scope = scopeID.flatMap(store.meeting(id:))
        let resumeID = providerSession?.provider == settings.provider ? providerSession?.id : nil
        let store = store
        let provider = settings.provider
        let request = AgentRequest(
            prompt: question,
            systemPrompt: MeetingPrompts.chatSystem(scope: scope),
            model: settings.model,
            resumeID: resumeID,
            usesMeetingTools: true,
            history: history
        )
        let runner = settings.runner { name, arguments in MeetingToolbox(store: store).call(name, arguments: arguments) }
        task = Task {
            do {
                for try await event in runner.run(request) {
                    apply(event, to: reply.id, provider: provider)
                }
                if messages.last?.text.isEmpty == true { throw AgentError.empty }
            } catch is CancellationError {
            } catch {
                self.error = error.localizedDescription
                messages.removeAll { $0.id == reply.id && $0.text.isEmpty }
            }
            isResponding = false
            persist()
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        isResponding = false
    }

    func clear() {
        stop()
        messages.removeAll()
        providerSession = nil
        error = nil
        persist()
    }

    private func apply(_ event: AgentEvent, to id: UUID, provider: AIProvider) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        switch event {
        case .textDelta(let delta): messages[index].text += delta
        case .text(let text): messages[index].text = text
        case .toolUse(let name): messages[index].toolNotes.append(ChatToolNote.text(for: name))
        case .session(let sessionID): providerSession = (provider, sessionID)
        }
    }

    private func persist() {
        guard let scopeID else { return }
        store.saveChat(messages, for: scopeID)
    }
}
