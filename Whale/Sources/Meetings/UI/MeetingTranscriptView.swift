import SwiftUI

/// The transcript: live from the recording session while it runs, from disk afterwards.
struct MeetingTranscriptView: View {
    @Environment(MeetingsController.self) private var controller
    @State private var saved = MeetingTranscript()
    let meeting: Meeting

    var body: some View {
        let isLive = controller.session.meeting?.id == meeting.id
        let lines = isLive ? controller.session.lines : saved.sortedLines
        let tentative = isLive ? controller.session.tentative.values.sorted { $0.start < $1.start } : []

        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if isLive {
                        ForEach(controller.session.warnings, id: \.self) { warning in
                            Label(warning, systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.orange)
                                .padding(.bottom, 12)
                        }
                    }
                    if lines.isEmpty, tentative.isEmpty {
                        TranscriptEmptyState(isLive: isLive)
                    }
                    ForEach(Array(lines.enumerated()), id: \.element.id) { index, line in
                        TranscriptLineView(
                            line: line,
                            showsSpeaker: index == 0 || lines[index - 1].speakerLabel != line.speakerLabel
                        )
                    }
                    ForEach(tentative, id: \.self) { line in
                        TentativeLineView(line: line)
                    }
                    Color.clear.frame(height: 1).id(TranscriptAnchor.bottom)
                }
                .padding(.horizontal, MeetingsStyle.pagePadding)
                .padding(.top, 8)
                .padding(.bottom, 120)
                .frame(maxWidth: MeetingsStyle.contentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .scrollContentBackground(.hidden)
            .onChange(of: lines.count) {
                if isLive { scrollToBottom(proxy) }
            }
            .onChange(of: tentative) {
                if isLive { scrollToBottom(proxy) }
            }
        }
        .task(id: TranscriptReloadKey(meetingID: meeting.id, status: meeting.status, revision: controller.transcriptRevision)) {
            saved = controller.store.transcript(for: meeting.id)
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            proxy.scrollTo(TranscriptAnchor.bottom, anchor: .bottom)
        }
    }
}
