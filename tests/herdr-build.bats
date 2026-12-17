#!/usr/bin/env bats

setup() {
    export REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd -P)"
}

@test "Herdr iSH builder prints the locked reproducible plan without network or output" {
    output_dir="$BATS_TEST_TMPDIR/output"
    run sh "$REPO/scripts/build-herdr-ish.sh" --print-plan --output "$output_dir"
    [ "$status" = 0 ]
    [[ "$output" == *'herdr_version=v0.9.0'* ]]
    [[ "$output" == *'herdr_commit=b99002ac99b09e00b4ca692436cb15a6b0d676f1'* ]]
    [[ "$output" == *'herdr-0.9.0-ish.patch'* ]]
    [[ "$output" == *'ghostty-i386-c-abi.patch'* ]]
    [[ "$output" == *'rust-1.96.1-ish-process-pipe.patch'* ]]
    [ ! -e "$output_dir" ]
}

@test "Herdr iSH builder rejects an unreviewed upstream version" {
    run sh "$REPO/scripts/build-herdr-ish.sh" --version v0.9.1 --print-plan
    [ "$status" != 0 ]
    [[ "$output" == *'No reviewed iSH patch lock for v0.9.1'* ]]
}

@test "Herdr iSH builder rejects unsafe release revision text" {
    run sh "$REPO/scripts/build-herdr-ish.sh" --release-revision '../latest' --print-plan
    [ "$status" = 2 ]
    [[ "$output" == *'Invalid release revision'* ]]
}

@test "Herdr candidate selects the new Ghostty stack without touching output" {
    run sh "$REPO/scripts/build-herdr-ish.sh" --candidate --version v0.9.5 --print-plan
    [ "$status" = 0 ]
    [[ "$output" == *'config/herdr-build-candidate.lock'* ]]
    [[ "$output" == *'herdr_commit=2ecf19a92fc3a7fff75b6ce3655ef04f4625ec01'* ]]
    [[ "$output" == *'zig_version=0.16.0'* ]]
    [[ "$output" == *'herdr-0.9.5-ish.patch'* ]]
    [[ "$output" == *'ghostty-0.9.5-i386-c-abi.patch'* ]]
    [[ "$output" == *'ghostty-0.9.5-vt-libc-option.patch'* ]]
    [[ "$output" == *'rust-1.96.1-ish-process-pipe.patch'* ]]
    [[ "$output" == *'rust-1.96.1-ish-thread-sleep.patch'* ]]
    [[ "$output" == *'dist/herdr-ish-candidate'* ]]
}

@test "Herdr release and candidate versions cannot cross locks" {
    run sh "$REPO/scripts/build-herdr-ish.sh" --version v0.9.5 --print-plan
    [ "$status" = 1 ]
    [[ "$output" == *'current lock is v0.9.0'* ]]
    run sh "$REPO/scripts/build-herdr-ish.sh" --candidate --version v0.9.0 --print-plan
    [ "$status" = 1 ]
    [[ "$output" == *'current lock is v0.9.5'* ]]
}

@test "Herdr candidate rejects a reused target or release output before cloning" {
    [[ $(uname -s)-$(uname -m) = Linux-x86_64 ]] || skip 'Linux builder only'
    for tool in rustup jq readelf; do command -v "$tool" >/dev/null || skip "no $tool"; done
    mkdir -p "$BATS_TEST_TMPDIR/work/target" "$BATS_TEST_TMPDIR/out"
    printf 'keep\n' >"$BATS_TEST_TMPDIR/out/assets-lock-row.txt"
    args=(--candidate --work-dir "$BATS_TEST_TMPDIR/work" --output "$BATS_TEST_TMPDIR/out" --source "$BATS_TEST_TMPDIR")
    run sh "$REPO/scripts/build-herdr-ish.sh" "${args[@]}"
    [ "$status" = 1 ]
    [[ "$output" == *'fresh Cargo target'* ]]
    rmdir "$BATS_TEST_TMPDIR/work/target"
    run sh "$REPO/scripts/build-herdr-ish.sh" "${args[@]}"
    [ "$status" = 1 ]
    [[ "$output" == *'empty output directory'* ]]
    [ "$(<"$BATS_TEST_TMPDIR/out/assets-lock-row.txt")" = keep ]
}

@test "Herdr iSH build locks name complete pinned inputs" {
    for lock in "$REPO/config/herdr-build.lock" "$REPO/config/herdr-build-candidate.lock"; do
        run awk -F= '
        /^[a-z0-9_][a-z0-9_]*=.+$/ { seen[$1]++; next }
        /^#/ || /^$/ { next }
        { bad=1 }
        END {
            required="herdr_version herdr_commit rust_version rust_src_url rust_src_sha256 rust_src_bytes zig_version zig_url zig_sha256 zig_bytes"
            count=split(required,names," ")
            for(i=1;i<=count;i++) if(seen[names[i]]!=1) bad=1
            exit bad
        }
        ' "$lock"
        [ "$status" = 0 ]
    done
}

@test "Herdr candidate plan matches all recorded patch checksums" {
    command -v jq >/dev/null || skip 'jq required for experiment results'
    command -v sha256sum >/dev/null || skip 'sha256sum required for experiment results'
    run sh "$REPO/scripts/build-herdr-ish.sh" --candidate --print-plan
    [ "$status" = 0 ]
    results="$REPO/experiments/herdr/v0.9.5-results.json"
    count=0
    for line in "${lines[@]}"; do
        [[ "$line" == patch=* ]] || continue
        patch=${line#patch=}
        expected=$(jq -er --arg name "${patch##*/}" '.patches[$name]' "$results")
        actual=$(sha256sum "$patch")
        [ "${actual%% *}" = "$expected" ]
        count=$((count + 1))
    done
    [ "$count" = 5 ]
    [ "$count" = "$(jq '.patches | length' "$results")" ]
}
