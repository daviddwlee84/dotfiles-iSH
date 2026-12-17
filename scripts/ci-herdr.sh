#!/usr/bin/env bash
# GitHub Actions only. Keep upstream discovery separate from locked builds.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
fail() { echo "$*" >&2; exit 1; }
version() {
    [[ $1 =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Expected a stable Herdr tag"
    echo "$1"
}
locked=$(version "$(sed -n 's/^herdr_version=//p' "$root/config/herdr-build.lock")")
candidate=$(version "$(sed -n 's/^herdr_version=//p' "$root/config/herdr-build-candidate.lock")")
case ${1:-} in
    latest)
        latest=$(version "${2:-}")
        printf 'Upstream: %s | reviewed: %s | candidate: %s\n' "$latest" "$locked" "$candidate"
        case $latest in
            "$locked") echo 'Matches the reviewed build lock.' ;;
            "$candidate") echo 'Already ported as a candidate; original-device acceptance pending.' ;;
            *) echo "::warning::Herdr $latest is not in either lock. Review the port before building." ;;
        esac ;;
    build)
        case ${2:-} in
            candidate) args=(--candidate); tag=$candidate ;;
            reviewed) args=(); tag=$locked ;;
            *) fail 'Select candidate or reviewed' ;;
        esac
        [[ $3 =~ ^r[0-9]+$ ]] || fail 'Expected packaging revision rN'
        sh "$root/scripts/build-herdr-ish.sh" "${args[@]}" --version "$tag" --release-revision "$3" --output "$4"
        (cd "$4" && sha256sum -c "herdr-$tag-ish-i386.sha256") ;;
    verify-release)
        # Verify the previously tested bytes; never rebuild during publication.
        dir=$2 revision=$3 accepted=$4
        [[ $revision =~ ^r[0-9]+$ && $accepted =~ ^[a-f0-9]{64}$ ]] || fail 'Expected rN and the accepted SHA-256'
        artifact="herdr-$locked-ish-i386"
        tag="herdr-ish-$locked-$revision"
        commit=$(sed -n 's/^herdr_commit=//p' "$root/config/herdr-build.lock")
        cd "$dir"
        printf '%s  %s\n' "$accepted" "$artifact" | sha256sum -c - >&2
        [[ $(<"$artifact.sha256") == "$accepted  $artifact" ]] || fail 'Checksum file mismatch'
        bytes=$(stat -c %s "$artifact")
        jq -e --arg name "$artifact" --arg sha "$accepted" --arg version "$locked" --arg commit "$commit" --argjson bytes "$bytes" '
            .candidate == false and .target == "i586-unknown-linux-musl" and .artifact == $name and
            .version == $version and .commit == $commit and .sha256 == $sha and .bytes == $bytes
        ' manifest.json >/dev/null || fail 'Not a reviewed locked build'
        url="https://github.com/${GITHUB_REPOSITORY:?}/releases/download/$tag/$artifact"
        [[ $(<assets-lock-row.txt) == "herdr|i386|$locked|$url|$accepted|raw|-|$bytes" ]] || fail 'Release row mismatch'
        [[ -s patches.sha256 ]] || fail 'Missing patch hashes'
        echo "$tag" ;;
    *) fail 'Expected latest, build or verify-release' ;;
esac
