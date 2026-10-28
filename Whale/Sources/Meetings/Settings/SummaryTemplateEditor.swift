import SwiftUI

struct SummaryTemplateEditor: View {
    @Binding var template: SummaryTemplate
    let canDelete: Bool
    let delete: () -> Void

    var body: some View {
        SettingsSection {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    TextField("Name", text: $template.name)
                        .textFieldStyle(.plain)
                        .font(.headline)
                    if canDelete {
                        Button("Delete template", systemImage: "trash", role: .destructive, action: delete)
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                    }
                }
                TextField("Instructions", text: $template.prompt, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(3...12)
                    .foregroundStyle(.secondary)
            }
            .padding(14)
        }
    }
}
