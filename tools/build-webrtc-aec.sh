#!/bin/zsh
# Rebuilds Whale/Vendor/WebRTCAEC/lib/libwhale_webrtc_aec.a from source.
set -euo pipefail
repo=${0:A:h:h}
vendor=$repo/Whale/Vendor/WebRTCAEC
work=$(mktemp -d /tmp/whale-webrtc-aec.XXXXXX)
trap 'rm -rf $work' EXIT

python3 -m venv $work/venv
$work/venv/bin/pip -q install meson ninja
export PATH=$work/venv/bin:$PATH

git clone -q --depth 1 --branch v2.1 https://gitlab.freedesktop.org/pulseaudio/webrtc-audio-processing.git $work/src
flags="-Os -mmacosx-version-min=14.2"
meson setup $work/build $work/src --buildtype=release --default-library=static \
  -Dcpp_args="$flags -fvisibility=hidden" -Dc_args="$flags" -Dcpp_link_args="-mmacosx-version-min=14.2" \
  --force-fallback-for=abseil-cpp
ninja -C $work/build

absl=$(ls -d $work/src/subprojects/abseil-cpp-*/ | head -1)
clang++ -std=c++17 $flags -fvisibility=hidden -arch arm64 -DWEBRTC_POSIX -DWEBRTC_MAC \
  -I$work/src -I$work/src/webrtc -I$absl -I$vendor/include \
  -c $vendor/whale_aec.cc -o $work/whale_aec.o

libs=("${(@f)$(find $work/build/webrtc $work/build/subprojects -name '*.a')}")
libtool -static -o $vendor/lib/libwhale_webrtc_aec.a $work/whale_aec.o $libs 2>/dev/null
strip -S $vendor/lib/libwhale_webrtc_aec.a
echo "Built $vendor/lib/libwhale_webrtc_aec.a"
