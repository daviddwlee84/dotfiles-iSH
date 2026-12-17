# Keep the caller's login shell and existing Herdr servers unchanged.
ish_herdr() {
    if [ -x /bin/bash ]; then
        SHELL=/bin/bash herdr "$@"
    else
        SHELL=/bin/ash herdr "$@"
    fi
}
alias ish-herdr=ish_herdr

typeflight() {
    command -v python3 >/dev/null 2>&1 || { echo 'typeflight needs python3' >&2; return 1; }
    python3 -I "$HOME/.config/dotfiles-lite/typeflight.py" "$@"
}
