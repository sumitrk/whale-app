#include "whale_aec.h"

#include <webrtc/modules/audio_processing/include/audio_processing.h>

struct WhaleEchoCanceller {
    rtc::scoped_refptr<webrtc::AudioProcessing> apm;
    webrtc::StreamConfig stream;
    int frame_size;
};

extern "C" {

__attribute__((visibility("default")))
WhaleEchoCanceller *whale_aec_create(int sample_rate) {
    auto apm = webrtc::AudioProcessingBuilder().Create();
    if (!apm) return nullptr;
    webrtc::AudioProcessing::Config config;
    config.echo_canceller.enabled = true;
    config.echo_canceller.mobile_mode = false;
    // Transcription wants the voice as it was: no noise suppression or gain riding here.
    config.noise_suppression.enabled = false;
    config.gain_controller1.enabled = false;
    config.gain_controller2.enabled = false;
    config.high_pass_filter.enabled = true;
    apm->ApplyConfig(config);
    if (apm->Initialize() != webrtc::AudioProcessing::kNoError) return nullptr;
    return new WhaleEchoCanceller{apm, webrtc::StreamConfig(sample_rate, 1), sample_rate / 100};
}

__attribute__((visibility("default")))
void whale_aec_destroy(WhaleEchoCanceller *aec) {
    delete aec;
}

__attribute__((visibility("default")))
int whale_aec_frame_size(const WhaleEchoCanceller *aec) {
    return aec->frame_size;
}

__attribute__((visibility("default")))
int whale_aec_render(WhaleEchoCanceller *aec, const float *frame) {
    float copy[480];
    if (aec->frame_size > 480) return -1;
    for (int i = 0; i < aec->frame_size; ++i) copy[i] = frame[i];
    const float *src[1] = {copy};
    float *dst[1] = {copy};
    return aec->apm->ProcessReverseStream(src, aec->stream, aec->stream, dst);
}

__attribute__((visibility("default")))
int whale_aec_capture(WhaleEchoCanceller *aec, float *frame) {
    const float *src[1] = {frame};
    float *dst[1] = {frame};
    return aec->apm->ProcessStream(src, aec->stream, aec->stream, dst);
}

}
