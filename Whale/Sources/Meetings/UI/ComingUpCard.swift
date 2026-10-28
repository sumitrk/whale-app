import SwiftUI

struct ComingUpCard: View {
    let days: [ComingUpDay]

    var body: some View {
        VStack(spacing: 0) {
            if days.isEmpty {
                ContentUnavailableView(
                    "Nothing coming up",
                    systemImage: "calendar",
                    description: Text("Meetings from your calendar for today and tomorrow show up here.")
                )
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity)
            } else {
                ForEach(days) { day in
                    ComingUpDayRow(day: day)
                    if day.id != days.last?.id {
                        Divider().padding(.horizontal, 20)
                    }
                }
            }
        }
        .background(.background, in: .rect(cornerRadius: MeetingsStyle.cardRadius))
        .overlay {
            RoundedRectangle(cornerRadius: MeetingsStyle.cardRadius).strokeBorder(.separator)
        }
    }
}
