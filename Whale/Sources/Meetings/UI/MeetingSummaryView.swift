import SwiftUI

/// The summary, with the template it used and a way to write it again.
struct MeetingSummaryView: View {
    @Environment(MeetingsController.self) private var controller
    @State private var summary: MeetingSummary?
    @State private var templateID: UUID?
    let meeting: Meeting

    var body: some View {
        let isRunning = controller.summaries.isRunning(meeting.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SummaryToolbar(
                    templateID: $templateID,
                    summary: summary,
                    isRunning: isRunning,
                    canSummarize: meeting.status == .ready,
                    generate: generate
                )
                if let error = controller.summaries.errors[meeting.id] {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                        .textSelection(.enabled)
                }
                if isRunning {
                    let draft = controller.summaries.drafts[meeting.id] ?? ""
                    if draft.isEmpty {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text("Summarising with \(controller.aiSettings.provider.title)…").foregroundStyle(.secondary)
                        }
                    } else {
                        MarkdownText(markdown: draft)
                    }
                } else if let summary {
                    MarkdownText(markdown: summary.markdown)
                } else if meeting.status == .ready {
                    ContentUnavailableView(
                        "No summary yet",
                        systemImage: "text.badge.star",
                        description: Text("Summarise uses \(controller.aiSettings.provider.title) with the template you pick.")
                    )
                    .frame(maxWidth: .infinity)
                } else {
                    ContentUnavailableView("Summary comes after the meeting", systemImage: "hourglass")
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, MeetingsStyle.pagePadding)
            .padding(.top, 8)
            .padding(.bottom, 120)
            .frame(maxWidth: MeetingsStyle.contentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollContentBackground(.hidden)
        .task(id: SummaryReloadKey(meetingID: meeting.id, isRunning: isRunning)) {
            summary = controller.store.summary(for: meeting.id)
            templateID = templateID ?? summary?.templateID ?? controller.aiSettings.defaultTemplateID
        }
    }

    private func generate() {
        Task { await controller.summaries.generate(for: meeting.id, templateID: templateID) }
    }
}
