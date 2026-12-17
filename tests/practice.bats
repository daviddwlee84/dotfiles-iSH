#!/usr/bin/env bats

setup() {
    export DOTFILES_TEST_ROOT="$BATS_TEST_TMPDIR/root" DOTFILES_TEST_MODE=fixture-only-v1
    export HOME="$DOTFILES_TEST_ROOT/home" PATH="$DOTFILES_TEST_ROOT/bin:$PATH"
    mkdir -p "$HOME" "$DOTFILES_TEST_ROOT"/{bin,proc/ish}
    touch "$DOTFILES_TEST_ROOT/.fixture" "$HOME/packages"
    printf '#!/bin/sh\ncase $1 in -s) echo Linux;; -m) echo i686;; esac\n' >"$DOTFILES_TEST_ROOT/bin/uname"
    cat >"$DOTFILES_TEST_ROOT/bin/apk" <<'SH'
#!/bin/sh
case $1 in
    info) grep -qxF "$3" "$HOME/packages" ;;
    update) echo update >>"$HOME/log" ;;
    add) echo "$*" >>"$HOME/log"; shift
        [ "$*" != 'git lazygit' ] || exit 1
        printf '%s\n' "$@" >>"$HOME/packages" ;;
    *) exit 1 ;;
esac
SH
    printf '#!/bin/sh\necho 0\n' >"$DOTFILES_TEST_ROOT/bin/id"
    chmod +x "$DOTFILES_TEST_ROOT"/bin/*
    repo="$BATS_TEST_DIRNAME/.."
    practice="$repo/scripts/ish-practice.sh"
}

@test "practice prevalidates choices, checks offline, and installs only missing packages" {
    run sh "$practice" install bash bogus
    [ "$status" = 2 ]
    run sh "$practice" check bash
    [ "$status" = 1 ]
    [ ! -f "$HOME/log" ]
    run sh "$practice" install lazygit bash
    [ "$status" = 1 ]
    grep -qx 'add bash' "$HOME/log"
    run sh "$practice" install bash
    [ "$status" = 0 ]
    [ "$(grep -c 'add bash' "$HOME/log")" = 1 ]
}

@test "placeholder Neovim help is not a real offline manual" {
    runtime="$DOTFILES_TEST_ROOT/usr/share/nvim/runtime"
    mkdir -p "$runtime/doc" "$runtime/tutor/en"
    echo lesson >"$runtime/tutor/en/vim-01-beginner.tutor"
    echo tags >"$runtime/doc/tags"
    echo placeholder >"$runtime/doc/nodoc.txt"
    ln -s nodoc.txt "$runtime/doc/motion.txt"
    run sh "$practice" install nvim
    [ "$status" = 1 ]
    echo '*motion.txt*' >"$runtime/doc/nodoc.txt"
    run sh "$practice" check nvim
    [ "$status" = 0 ]
}

@test "legacy ovault does not hide flight helpers; Bash is scoped to Herdr" {
    mkdir -p "$HOME/.config"
    cp -R "$repo/home/dot_config/dotfiles-lite" "$HOME/.config/"
    ovault() { echo legacy; }
    herdr() { printf '%s %s\n' "$SHELL" "$1"; }
    SHELL=/bin/sh
    . "$HOME/.config/dotfiles-lite/profile.sh"
    [ "$(ovault)" = legacy ]
    [ "$(ish_herdr 'two words')" = '/bin/bash two words' ]
    [ "$SHELL" = /bin/sh ]
    run env PATH=/nonexistent /bin/sh -c '. "$HOME/.config/dotfiles-lite/practice.sh"; typeflight'
    [ "$status" = 1 ]
    [[ "$output" = *'needs python3'* ]]
}
