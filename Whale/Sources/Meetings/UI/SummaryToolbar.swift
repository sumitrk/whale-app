import SwiftUI

/// The template to summarise with, and the button that does it.
struct SummaryToolbar: View {
    @Environment(MeetingsController.self) private var controller
    @Binding var templateID: UUID?
    let summary: MeetingSummary?
    let isRunning: Bool
    let canSummarize: Bool
    let generate: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Picker("Template", selection: $templateID) {
                ForEach(controller.aiSettings.templates) { template in
                    Text(template.name).tag(Optional(template.id))
                }
            }
            .fixedSize()
            Button(summary == nil ? "Summarise" : "Summarise again", systemImage: "sparkles", action: generate)
                .disabled(isRunning || !canSummarize)
            Spacer()
            if let summary {
                Text("\(summary.providerTitle) · \(summary.generatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}
