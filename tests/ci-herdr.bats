#!/usr/bin/env bats

setup() {
    repo="$BATS_TEST_DIRNAME/.."
    helper="$repo/scripts/ci-herdr.sh"
    export GITHUB_REPOSITORY=example/fixture
    locked=$(sed -n 's/^herdr_version=//p' "$repo/config/herdr-build.lock")
    candidate=$(sed -n 's/^herdr_version=//p' "$repo/config/herdr-build-candidate.lock")
}

@test "latest reports reviewed and candidate tags without failing on upstream drift" {
    run bash "$helper" latest "$locked"
    [ "$status" = 0 ]
    [[ $output == *'Matches the reviewed'* ]]
    run bash "$helper" latest "$candidate"
    [ "$status" = 0 ]
    [[ $output == *'Already ported'* ]]
    run bash "$helper" latest v99.99.99
    [ "$status" = 0 ]
    [[ $output == *'::warning::'* ]]
}

@test "latest rejects empty or malformed API data" {
    for value in '' null 'v1.0' $'v0.9.5\nextra'; do
        run bash "$helper" latest "$value"
        [ "$status" != 0 ]
    done
}

@test "build uses the selected lock via sh and verifies the produced bytes" {
    local tmp="$BATS_TEST_TMPDIR"
    mkdir "$tmp/scripts"
    cp "$helper" "$tmp/scripts/"
    cp -R "$repo/config" "$tmp/"
    cat >"$tmp/scripts/build-herdr-ish.sh" <<'SH'
set -eu
printf '%s\n' "$*" >"$BATS_TEST_TMPDIR/args"
if [ "$1" = --candidate ]; then shift; fi
mkdir "$6"
cd "$6"
name=herdr-$2-ish-i386
echo fixture >"$name"
sha256sum "$name" >"$name.sha256"
if [ "$4" = r2 ]; then echo broken >"$name"; fi
SH
    run bash "$tmp/scripts/ci-herdr.sh" build candidate r1 "$tmp/candidate"
    [ "$status" = 0 ]
    [[ $(<"$tmp/args") == "--candidate --version $candidate "* ]]
    run bash "$tmp/scripts/ci-herdr.sh" build reviewed r1 "$tmp/reviewed"
    [ "$status" = 0 ]
    [[ $(<"$tmp/args") == "--version $locked "* ]]
    run bash "$tmp/scripts/ci-herdr.sh" build reviewed r2 "$tmp/invalid"
    [ "$status" != 0 ]
}

@test "publish requires the exact accepted reviewed artifact and packaging revision" {
    local file="herdr-$locked-ish-i386" tag="herdr-ish-$locked-r1" tmp="$BATS_TEST_TMPDIR"
    local commit digest
    commit=$(sed -n 's/^herdr_commit=//p' "$repo/config/herdr-build.lock")
    printf 'test' >"$tmp/$file"
    digest=$(sha256sum "$tmp/$file" | cut -d' ' -f1)
    printf '%s  %s\n' "$digest" "$file" >"$tmp/$file.sha256"
    printf 'herdr|i386|%s|https://github.com/%s/releases/download/%s/%s|%s|raw|-|4\n' \
        "$locked" "$GITHUB_REPOSITORY" "$tag" "$file" "$digest" >"$tmp/assets-lock-row.txt"
    echo hashes >"$tmp/patches.sha256"
    cat >"$tmp/manifest.json" <<JSON
{"candidate":false,"target":"i586-unknown-linux-musl","artifact":"$file","version":"$locked","commit":"$commit","bytes":4,"sha256":"$digest"}
JSON
    run bash "$helper" verify-release "$tmp" r1 "$digest"
    [ "$status" = 0 ]
    [[ $output == *"$tag" ]]
    run bash "$helper" verify-release "$tmp" r2 "$digest"
    [ "$status" != 0 ]
    run bash "$helper" verify-release "$tmp" r1 "$(printf '%064d' 0)"
    [ "$status" != 0 ]
    sed 's/false/true/' "$tmp/manifest.json" >"$tmp/candidate"
    mv "$tmp/candidate" "$tmp/manifest.json"
    run bash "$helper" verify-release "$tmp" r1 "$digest"
    [ "$status" != 0 ]
    [[ $output == *'Not a reviewed locked build'* ]]
}
