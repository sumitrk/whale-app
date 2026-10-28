import SwiftUI

/// The template to summarise with, the button that does it, and who wrote the summary.
struct SummaryToolbar: View {
    @Environment(MeetingsController.self) private var controller
    @Binding var templateID: UUID?
    let summary: MeetingSummary?
    let isRunning: Bool
    let canSummarize: Bool
    let generate: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Menu {
                Picker("Template", selection: $templateID) {
                    ForEach(controller.aiSettings.templates) { template in
                        Text(template.name).tag(Optional(template.id))
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Label(templateName, systemImage: "doc.text")
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .overlay { Capsule().strokeBorder(MeetingsStyle.hairline) }
                    .contentShape(.capsule)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .fixedSize()
            Button(summary == nil ? "Summarise" : "Summarise again", systemImage: "sparkles", action: generate)
                .buttonStyle(OutlineCapsuleButtonStyle())
                .disabled(isRunning || !canSummarize)
            Spacer()
            if let summary {
                Text("\(summary.providerTitle) · \(summary.generatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .foregroundStyle(.tertiary)
            }
        }
        .font(MeetingsStyle.rowDetail)
    }

    private var templateName: String {
        controller.aiSettings.templates.first { $0.id == templateID }?.name ?? "Template"
    }
}
