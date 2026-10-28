import SwiftUI

struct ComingUpCard: View {
    let days: [ComingUpDay]

    var body: some View {
        VStack(spacing: 0) {
            if days.isEmpty {
                Label("No meetings on your calendar today or tomorrow", systemImage: "calendar")
                    .font(MeetingsStyle.rowDetail)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 26)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(days) { day in
                    ComingUpDayRow(day: day)
                    if day.id != days.last?.id {
                        DashedDivider()
                    }
                }
            }
        }
        .meetingsCard()
    }
}
