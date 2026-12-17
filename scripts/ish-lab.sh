#!/bin/sh
# Maintainer: dockerized iSH CLI on x86_64 Linux. No host bootstrapping.
set -eu
usage() {
    echo 'Usage: sh scripts/ish-lab.sh NEW_LAB_DIR [practice|node] [ARTIFACT_DIR]' >&2
    exit 2
}
[ "$#" -ge 1 ] && [ "$#" -le 3 ] || usage
case ${2:-practice} in
    practice) guest=alpine:3.14.10 ;;
    node) guest=alpine:3.24.1 ;;
    *) usage ;;
esac
mkdir "$1"
lab=$(CDPATH='' cd "$1" && pwd -P)
repo=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
rev=d189985e5cc6d0e70629efeb31505b51a9ce78af
git init -q "$lab/src"
git -C "$lab/src" fetch --depth=1 https://github.com/ish-app/ish.git "$rev"
git -C "$lab/src" checkout -q --detach "$rev"
owner=$(docker run --rm --network none -v "$lab:/lab:ro" ubuntu:24.04 stat -c %u:%g /lab)
image=$(docker build -q - < "$repo/experiments/ish-lab.Dockerfile")
printf '%s\n' "$image" >"$lab/image"
docker run --rm --network none --user "$owner" -v "$lab:/lab" "$image" \
    sh -ec 'CC=clang meson setup /lab/build /lab/src; ninja -C /lab/build ish tools/fakefsify'
container=$(docker create --platform linux/386 "$guest" sh -ec '
    test "$(apk --print-arch)" = x86
    mkdir -p /root/.config /root/artifacts
    if [ "$1" = node ]; then apk add --no-cache nodejs; node --version; exit; fi
    apk add --no-cache vim vim-help vim-tutor neovim neovim-doc bash git tig lazygit python3
    git init /root/demo
    cd /root/demo
    echo test >sample
    git add sample
    git -c user.name=Test -c user.email=test@example.invalid commit -m fixture
    echo delta >>sample
' sh "${2:-practice}")
trap 'docker rm -f "$container" >/dev/null' EXIT
docker start -a "$container"
[ "$(docker inspect -f '{{.State.ExitCode}}' "$container")" = 0 ] || exit 1
docker cp "$repo/home/dot_config/dotfiles-lite" "$container:/root/.config/"
if [ -n "${3:-}" ]; then docker cp "$3/." "$container:/root/artifacts/"; fi
# Docker PAX link names can fail libarchive's conversion in the C locale.
docker export "$container" -o "$lab/export.tar"
python3 -I - "$lab/export.tar" "$lab/rootfs.tar" <<'PYTHON'
import sys, tarfile
with tarfile.open(sys.argv[1]) as src, tarfile.open(sys.argv[2], 'w', format=tarfile.GNU_FORMAT) as dest:
    for entry in src:
        dest.addfile(entry, src.extractfile(entry) if entry.isfile() else None)
PYTHON
docker run --rm --network none --user "$owner" -v "$lab:/lab" "$image" \
    /lab/build/tools/fakefsify /lab/rootfs.tar /lab/guest
printf 'Ready: %s (see docs/experiments.md)\n' "$lab"
