import SwiftUI

/// The summary templates, each a name and the instructions the model follows.
struct SummaryTemplatesSection: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        @Bindable var settings = controller.aiSettings
        VStack(alignment: .leading, spacing: 12) {
            ForEach($settings.templates) { $template in
                SummaryTemplateEditor(template: $template, canDelete: settings.templates.count > 1, delete: { delete(template.id) })
            }
            Button("Add template", systemImage: "plus", action: add)
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
        }
    }

    private func add() {
        controller.aiSettings.templates.append(SummaryTemplate(name: "New template", prompt: "Summarise this meeting as bullet points."))
    }

    private func delete(_ id: UUID) {
        controller.aiSettings.templates.removeAll { $0.id == id }
        if controller.aiSettings.defaultTemplateID == id, let first = controller.aiSettings.templates.first {
            controller.aiSettings.defaultTemplateID = first.id
        }
    }
}
