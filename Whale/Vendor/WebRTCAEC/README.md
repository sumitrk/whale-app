# WebRTC echo canceller

WebRTC's acoustic echo canceller (AEC3) from PulseAudio's standalone
[webrtc-audio-processing](https://gitlab.freedesktop.org/pulseaudio/webrtc-audio-processing)
v2.1 (BSD, see `LICENSE-webrtc`) with Abseil 20240722 (Apache 2.0, see `LICENSE-abseil`),
built for arm64, macOS 14.2, `-Os`, with debug info stripped.

`whale_aec.cc` is the small C wrapper Swift calls (`include/whale_aec.h`, module `WhaleAEC`).
`lib/libwhale_webrtc_aec.a` is the wrapper and the library merged into one archive; the
linker keeps only what's used, about 400 KB in the app.

Rebuild with `tools/build-webrtc-aec.sh` (needs Python 3 and network; it fetches meson,
ninja, the library and Abseil into a temporary folder).
