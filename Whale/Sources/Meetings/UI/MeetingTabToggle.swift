import SwiftUI

/// Transcript or Summary, as a capsule with the chosen half lifted out in white.
struct MeetingTabToggle: View {
    @Binding var tab: MeetingDetailTab

    var body: some View {
        HStack(spacing: 2) {
            ForEach(MeetingDetailTab.allCases) { option in
                Button {
                    tab = option
                } label: {
                    Label(option.title, systemImage: option.symbol)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .foregroundStyle(tab == option ? .primary : .secondary)
                        .background {
                            if tab == option {
                                Capsule()
                                    .fill(MeetingsStyle.card)
                                    .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
                                    .overlay { Capsule().strokeBorder(MeetingsStyle.hairline) }
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == option ? .isSelected : [])
            }
        }
        .padding(3)
        .background(MeetingsStyle.wash, in: .capsule)
        .animation(.snappy(duration: 0.2), value: tab)
    }
}
