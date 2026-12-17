#!/bin/sh
# Maintainer only. Build a standalone offline TinyStories directory, not an agent.
set -eu
[ "$#" = 2 ] && [ "$("$1" version)" = 0.15.2 ] || {
    echo 'Usage: sh scripts/build-story-ish.sh /path/to/zig-0.15.2 NEW_DIRECTORY' >&2
    exit 2
}
zig=$1
out=$2
mkdir "$out"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
source_url=https://raw.githubusercontent.com/karpathy/llama2.c/350e04fe35433e6d2941dce5a1f53308f87058eb
model_url=https://huggingface.co/karpathy/tinyllamas/resolve/0bd21da7698eaf29a0d7de3992de8a46ef624add/stories260K
fetch_checked() {
    mkdir "$work/$2"
    file="$work/$2/download"
    curl --proto '=https' -fsSL --max-time 120 "$1/$2" -o "$file"
    [ "$(wc -c <"$file")" -eq "$3" ] || exit 1
    printf '%s  %s\n' "$4" "$file" | sha256sum -c -
}
fetch_checked "$source_url" run.c 38545 9c4f2d5c6ae01b71726d1cc37530d71e60bff0ec7cc012565f16a43c1ca658bd
fetch_checked "$source_url" LICENSE 1063 e87b912002f04cdfa837eaf7f70548ab79b9cb62a285495edf575f3da875aec4
fetch_checked "$model_url" stories260K.bin 1056540 b0a507e7ad0f626624f17112325e66691f9076d622e1d3274d103d00299f2696
fetch_checked "$model_url" tok512.bin 6227 037cb335abb25d1fa9e8ecae30ed2a3a8ace9302862ebcdc05d51a6bbb10c312
cp "$work/run.c/download" "$work/run.c/run.c"
"$zig" cc -target x86-linux-musl -mcpu=pentium -include stdint.h -O2 -static -s \
    "$work/run.c/run.c" -lm -o "$out/story"
for name in LICENSE stories260K.bin tok512.bin; do cp "$work/$name/download" "$out/$name"; done
(cd "$out" && sha256sum LICENSE story stories260K.bin tok512.bin > SHA256SUMS)
