import SwiftUI

/// The HUD's bars, following the live meeting's audio: your microphone and the call, whichever
/// is louder.
struct RecordingBars: View {
    @Environment(MeetingsController.self) private var controller
    var color: Color = MeetingsStyle.recording

    var body: some View {
        RecordingBarsView(meters: Array(controller.session.levelMeters.values), color: color)
    }
}
