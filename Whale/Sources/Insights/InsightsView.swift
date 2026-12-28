import SwiftUI

/// The Insights page: the dictation streak, speaking speed, and what it all adds up to.
struct InsightsView: View {
    @ObservedObject private var history = HistoryController.shared
    @State private var stats: DictationStats?
    @State private var today = Date.now

    var body: some View {
        if history.errorMessage != nil {
            ContentUnavailableView(
                "Insights aren't available",
                systemImage: "lock.trianglebadge.exclamationmark",
                description: Text("They're counted from your history, which can't be unlocked. You can reset it on the History page.")
            )
        } else {
            SettingsPageLayout(title: "Insights") {
                if let stats {
                    InsightsGrid(stats: stats, today: today)
                }
            }
            .task(id: history.revision) { await load() }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                today = .now
            }
        }
    }

    private func load() async {
        guard let totals = try? await history.dictationStats(), !Task.isCancelled else { return }
        today = .now
        stats = totals
    }
}
