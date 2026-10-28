// A C face for WebRTC's acoustic echo canceller (AEC3), for Swift.
// Audio is 16 kHz mono float in [-1, 1], in frames of whale_aec_frame_size() samples (10 ms).
#ifndef WHALE_AEC_H
#define WHALE_AEC_H

#ifdef __cplusplus
extern "C" {
#endif

typedef struct WhaleEchoCanceller WhaleEchoCanceller;

/// Returns NULL if WebRTC rejects the sample rate.
WhaleEchoCanceller *whale_aec_create(int sample_rate);
void whale_aec_destroy(WhaleEchoCanceller *aec);
int whale_aec_frame_size(const WhaleEchoCanceller *aec);

/// What the speakers played (the far end). Call before the microphone frame it echoes into.
int whale_aec_render(WhaleEchoCanceller *aec, const float *frame);
/// The microphone. Echo of the rendered audio is removed in place.
int whale_aec_capture(WhaleEchoCanceller *aec, float *frame);

#ifdef __cplusplus
}
#endif

#endif
