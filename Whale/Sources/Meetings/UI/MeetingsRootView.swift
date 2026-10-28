import SwiftUI

/// The Meetings window: Home, with a meeting pushed on top when one is open, and the chat bar
/// along the bottom of both.
struct MeetingsRootView: View {
    @Environment(MeetingsController.self) private var controller

    var body: some View {
        @Bindable var navigation = controller.navigation
        NavigationStack(path: $navigation.path) {
            MeetingsHomeView()
                .navigationDestination(for: UUID.self) { id in
                    MeetingDetailView(meetingID: id)
                }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ChatDock(scopeID: controller.navigation.path.last)
        }
        .background(MeetingsStyle.canvas)
        .windowToolbarBackgroundHidden()
        .frame(minWidth: 720, minHeight: 600)
        .alert("Meetings", isPresented: alertBinding) {
            Button("OK", role: .cancel) { controller.alert = nil }
        } message: {
            Text(controller.alert ?? "")
        }
    }

    private var alertBinding: Binding<Bool> {
        Binding { controller.alert != nil } set: { if !$0 { controller.alert = nil } }
    }
}
