import SwiftUI

/// A meeting language's transcription model: ready, or a button to download it.
struct MeetingModelRow: View {
    @ObservedObject private var models = TranscriptionModelStore.shared
    let language: MeetingLanguage

    var body: some View {
        let descriptor = language.modelID.descriptor
        SettingsRow(
            LocalizedStringKey("\(language.title) model"),
            subtitle: LocalizedStringKey(descriptor.detail)
        ) {
            switch models.installState(for: language.modelID) {
            case .ready:
                Text("Ready").foregroundStyle(.secondary)
            case .checking:
                ProgressView().controlSize(.small)
            case .downloading(let progress, let phase):
                VStack(alignment: .trailing, spacing: 4) {
                    if let progress {
                        ProgressView(value: progress).frame(width: 120)
                    } else {
                        ProgressView().controlSize(.small)
                    }
                    Text(phase).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
            case .notInstalled, .failed:
                Button(descriptor.downloadSize.map { "Download \($0)" } ?? "Download", action: install)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
            }
        }
    }

    private func install() {
        models.install(language.modelID)
    }
}
