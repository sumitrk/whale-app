import SwiftUI

/// The next two days of meetings from the calendar, a day per row.
struct ComingUpSection: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Coming up")
                .font(MeetingsStyle.pageTitle)
                .accessibilityAddTraits(.isHeader)

            switch controller.calendar.access {
            case .granted:
                ComingUpCard(days: ComingUpDay.group(controller.calendar.upcoming))
            case .notDetermined, .denied:
                ConnectCalendarCard()
            }
        }
    }
}
