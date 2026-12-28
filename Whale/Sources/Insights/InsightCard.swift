import SwiftUI

/// The rounded card every insight sits in, matching the settings cards.
struct InsightCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(InsightStyle.padding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(nsColor: .controlBackgroundColor), in: .rect(cornerRadius: InsightStyle.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: InsightStyle.cornerRadius)
                    .strokeBorder(.separator.opacity(0.5))
            }
    }
}
