#!/bin/sh
# Explicit iSH add-ons only; never called by bootstrap or shell startup.
set -eu
DOTFILES_REPO=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
# shellcheck source=scripts/core.sh
. "$DOTFILES_REPO/scripts/core.sh"
usage() {
    echo 'Usage: sh scripts/ish-practice.sh check|install [vim|nvim|typing|bash|tig|lazygit ...]'
    echo 'Default: vim nvim typing bash tig. LazyGit is experimental.'
}
case ${1:-} in
    check|install) action=$1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac
[ "$#" -gt 0 ] || set -- vim nvim typing bash tig
for item do
    case $item in vim|nvim|typing|bash|tig|lazygit) ;; *) usage >&2; exit 2 ;; esac
done
context
[ "$PLATFORM" = ish ] || die 'Requires iSH'
if [ -n "$SYSROOT" ]; then
    [ "$(command -v apk)" = "$SYSROOT/bin/apk" ] || die 'Missing fixture apk'
fi
PACKAGE_NETWORK=${DOTFILES_PACKAGE_NETWORK:-}
SOURCE_NETWORK=inherit
load_network_preferences

# A placeholder nodoc.txt symlink can look like an installed help file.
help_ready() {
    for doc do
        if [ -s "$doc/tags" ] && grep -qF '*motion.txt*' "$doc/motion.txt" 2>/dev/null; then
            return 0
        fi
    done
    return 1
}
ready() {
    case $1 in
        vim) help_ready "$SYSROOT"/usr/share/vim/vim*/doc && command -v vimtutor >/dev/null ;;
        nvim) help_ready "$SYSROOT/usr/share/nvim/runtime/doc" &&
              [ -s "$SYSROOT/usr/share/nvim/runtime/tutor/en/vim-01-beginner.tutor" ] ;;
        typing) [ -r "$HOME/.config/dotfiles-lite/typeflight.py" ] &&
                python3 -I -c 'import termios, tty, select' ;;
    esac
}
if [ "$action" = install ]; then
    manifest=$(mktemp)
    trap 'rm -f "$manifest"' EXIT
fi
failed=0
for item do
    case $item in
        vim) packages='vim vim-help vim-tutor' ;;
        nvim) packages='neovim neovim-doc' ;;
        typing) packages=python3 ;;
        tig|lazygit) packages="git $item" ;;
        bash) packages=bash ;;
    esac
    missing=''
    for pkg in $packages; do
        package_present "$pkg" || missing="$missing $pkg"
    done
    if [ -n "$missing" ]; then
        say "$item missing:$missing"
        if [ "$action" = check ]; then
            failed=1
            continue
        fi
        # Only repository-owned package names reach this manifest.
        printf '%s\n' $missing >"$manifest"
        if ! install_packages "$manifest"; then
            failed=1
            continue
        fi
    fi
    if ready "$item"; then
        say "$item: prerequisites present"
    else
        warn "$item: check runtime files and deployed home configuration"
        failed=1
    fi
done
exit "$failed"
