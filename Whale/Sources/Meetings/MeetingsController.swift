import AppKit
import Foundation
import Observation

/// Everything meetings need, owned once by the app: recorded meetings, the calendar, the
/// recording in progress, reminders, call detection, and the AI that summarises and answers.
@MainActor
@Observable
final class MeetingsController {
    static let shared = MeetingsController()

    let store: MeetingStore
    let preferences: MeetingPreferences
    let aiSettings: MeetingAISettings
    let calendar: CalendarService
    let session: MeetingSession
    let meetCall: MeetCallState
    let summaries: SummaryGenerator
    let providers: ProviderAvailability
    let navigation = MeetingsNavigation()

    /// The last thing that went wrong starting or stopping a recording, shown in the window.
    var alert: String?

    @ObservationIgnored private let notifier = MeetingNotifier()
    @ObservationIgnored private let microphoneMonitor = MicrophoneActivityMonitor()
    @ObservationIgnored private var bridge: LocalBridgeServer?
    @ObservationIgnored private var chats: [UUID?: ChatSession] = [:]
    @ObservationIgnored var openWindow: (() -> Void)?

    init() {
        let store = MeetingStore()
        let aiSettings = MeetingAISettings()
        self.store = store
        self.aiSettings = aiSettings
        preferences = MeetingPreferences()
        calendar = CalendarService()
        session = MeetingSession(store: store)
        meetCall = MeetCallState()
        summaries = SummaryGenerator(store: store, settings: aiSettings)
        providers = ProviderAvailability()
    }

    func start() {
        calendar.onChange = { [weak self] in self?.rescheduleReminders() }
        calendar.start()

        notifier.onAction = { [weak self] action in self?.handle(action) }
        notifier.start()

        session.onFinished = { [weak self] meeting in self?.didFinish(meeting) }

        meetCall.onSnapshot = { [weak self] snapshot, time in
            guard let self, self.session.isRecording else { return }
            self.session.recordSpeakers(snapshot.speaking, at: time)
            self.session.adopt(meetCall: snapshot)
        }
        meetCall.onCallStarted = { [weak self] snapshot in self?.meetCallStarted(snapshot) }

        microphoneMonitor.onSustainedActivity = { [weak self] activity in self?.microphoneInUse(activity) }
        if preferences.detectCalls { microphoneMonitor.start() }

        let store = store
        let meetCall = meetCall
        let bridge = LocalBridgeServer { request in
            await MeetingsController.respond(to: request, store: store, meetCall: meetCall)
        }
        bridge.start()
        self.bridge = bridge

        Task { await providers.refresh(claudeCommand: aiSettings.claudeCommand) }
    }

    // MARK: Recording

    func startRecording(_ upcoming: UpcomingMeeting? = nil, title: String? = nil, language: MeetingLanguage? = nil) {
        guard !session.isRecording else {
            openMeeting(session.meeting?.id)
            return
        }
        let call = meetCall.activeCall
        let event = upcoming ?? call?.code.flatMap(calendar.meeting(meetCode:))
        let knownTitle = event?.title ?? title ?? call?.title
        let attendees = event?.attendees ?? call?.participants.filter { !SpeakerTimeline.selfNames.contains($0.lowercased()) } ?? []
        session.echoCancellation = preferences.echoCancellation
        Task {
            do {
                try await session.start(
                    title: knownTitle ?? "Untitled meeting",
                    hasPlaceholderTitle: knownTitle == nil,
                    calendarEventID: event?.eventID,
                    attendees: attendees,
                    language: language ?? preferences.defaultLanguage,
                    meetCode: event?.link?.meetCode ?? call?.code
                )
                openMeeting(session.meeting?.id)
            } catch {
                alert = error.localizedDescription
                openWindow?()
            }
        }
    }

    /// Records more of a stopped meeting, from its own page.
    func resumeRecording(_ meetingID: UUID) {
        guard !session.isRecording else { return }
        session.echoCancellation = preferences.echoCancellation
        Task {
            do {
                try await session.resume(meetingID, language: preferences.defaultLanguage)
            } catch {
                alert = error.localizedDescription
            }
        }
    }

    func stopRecording() {
        Task { await session.stop() }
    }

    private func didFinish(_ meeting: Meeting) {
        guard aiSettings.summarizeAutomatically, !store.transcript(for: meeting.id).lines.isEmpty else { return }
        Task { await summaries.generate(for: meeting.id) }
    }

    func retranscribe(_ meetingID: UUID, language: MeetingLanguage) {
        Task {
            do {
                try await MeetingRetranscriber.run(meetingID: meetingID, language: language, store: store)
                transcriptRevision += 1
            } catch {
                alert = error.localizedDescription
            }
        }
    }

    /// Bumped when a saved transcript changes outside the live session, so views reload it.
    private(set) var transcriptRevision = 0

    // MARK: Chat

    func chat(for meetingID: UUID?) -> ChatSession {
        if let chat = chats[meetingID] { return chat }
        let chat = ChatSession(scopeID: meetingID, store: store, settings: aiSettings)
        chats[meetingID] = chat
        return chat
    }

    // MARK: Navigation

    func openMeeting(_ id: UUID?) {
        navigation.selectedMeetingID = id
        openWindow?()
    }

    // MARK: Watching for meetings

    func setDetectCalls(_ enabled: Bool) {
        preferences.detectCalls = enabled
        enabled ? microphoneMonitor.start() : microphoneMonitor.stop()
    }

    func rescheduleReminders() {
        Task {
            let lead = TimeInterval(preferences.reminderLeadMinutes * 60)
            await notifier.scheduleReminders(for: preferences.remindersEnabled ? calendar.upcoming : [], lead: lead)
        }
    }

    func requestNotificationPermission() async -> Bool {
        let granted = await notifier.requestAuthorization()
        rescheduleReminders()
        return granted
    }

    func notificationsAuthorized() async -> Bool {
        await notifier.isAuthorized()
    }

    private func handle(_ action: MeetingNotificationAction) {
        switch action {
        case .open:
            openWindow?()
        case .recordEvent(let eventID, let start):
            startRecording(calendar.meeting(eventID: eventID, start: start))
        case .recordAdHoc(let title):
            startRecording(title: title)
        }
    }

    private func meetCallStarted(_ snapshot: MeetCallSnapshot) {
        guard preferences.detectCalls, !session.isRecording else { return }
        let event = snapshot.code.flatMap(calendar.meeting(meetCode:))
        notifier.notifyCallStarted(
            title: event?.title ?? snapshot.title ?? "Google Meet call",
            body: "You joined a Meet call. Record it with Whale?",
            eventID: event?.eventID,
            start: event?.start
        )
    }

    private func microphoneInUse(_ activity: MicrophoneActivityMonitor.Activity) {
        guard preferences.detectCalls, !session.isRecording else { return }
        // A Meet call already prompted through the extension.
        if meetCall.activeCall != nil { return }
        let event = calendar.currentMeeting()
        notifier.notifyCallStarted(
            title: event?.title ?? "\(activity.appName) is using your microphone",
            body: event == nil ? "If this is a meeting, Whale can record and transcribe it." : "Looks like your meeting started. Record it with Whale?",
            eventID: event?.eventID,
            start: event?.start
        )
    }

    // MARK: Bridge

    nonisolated private static func respond(to request: HTTPRequest, store: MeetingStore, meetCall: MeetCallState) async -> HTTPResponse {
        switch (request.method, request.path) {
        case ("GET", "/health"):
            return .json(["ok": true, "app": "whale"])
        case ("POST", "/meet"):
            guard let snapshot = try? JSONDecoder().decode(MeetCallSnapshot.self, from: request.body) else {
                return .json(["error": "bad snapshot"], status: 400)
            }
            await meetCall.receive(snapshot)
            return .json(["ok": true])
        case ("POST", "/mcp"):
            guard request.headers["authorization"] == "Bearer \(MeetingToolsAccess.shared.token)" else { return .unauthorized }
            return await MCPHandler(toolbox: MeetingToolbox(store: store)).respond(to: request.body)
        default:
            return .notFound
        }
    }
}
