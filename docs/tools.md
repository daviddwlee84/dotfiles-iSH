# Tools and support

Default: `git openssh-client tmux nano vim curl ca-certificates` from the current
Alpine repositories. `--with dev` adds `jq less rsync python3` from the same feeds.
Python's version is whatever that branch supports; modern wheels/LSPs are not promised.

Use ash with the small profile fragment. Full Unix zsh, mise, Ansible, Node-based
agents and SpecStory are not part of local support. Herdr has a device-specific
experimental i386 build, but its general installer remains closed pending the
remaining acceptance checks. The locked chezmoi i386 binary exists, but
`--manager chezmoi` remains experimental on the iSH emulator. Target setup does
not build sources or migrate Alpine branches.

`ovault [SUBDIR]` opens the iOS Files picker as needed and enters the vault.
`OBSIDIAN_MNT` defaults to `/mnt/dq/Obsidian`; override it in local.sh.
`ovsync [REPO] [MESSAGE]` explicitly stages all edits, commits, rebases and pushes.
It is never run by bootstrap. Configure Git identity and SSH keys yourself first.
The mount check is an empty-directory heuristic: an empty mounted folder can show
the picker again. App restart requires remounting. safe.directory is added only
for the exact selected Git directory, never a wildcard.

Existing inline `ish-bootstrap (obsidian)` helpers are retained. The new fragment
loads its helpers only when `ovault` is absent. To adopt new helper code, review
and manually remove the old marked block while retaining any custom mount path.
The SSH seed preserves existing configuration; the tmux seed uses Ctrl+b then
1..9, with extended keys and mouse omitted. Existing tmux config is left intact.

For agents, SSH to your Unix host, attach Herdr there, and launch
`specstory run codex` (or another installed agent) in the remote project directory.
The session and history live on that host. The separate [Herdr on iSH](herdr-ish.md)
page records the local compatibility artifact and release process. See
[iOS terminals](ios-terminals.md) for the supported remote workflow.

[Shell and Starship](shell.md) covers the builtin ash prompt and `--with starship`.

## Before a flight

Run these from a reviewed checkout on iSH. Keep the working sh manager on the
original iPad. Only use the config-only step if you want to apply this checkout's
home files. For a temporary trial, put the two practice files together in
`~/.config/dotfiles-lite/` and source `practice.sh` without running bootstrap.
`install` uses the current apk feeds; `check` is offline. Omit the package groups
to select all five below. There are no automatic installs at login.

Both editors should show real help at `:help motion` (follow links with Ctrl-],
return with Ctrl-T). The tutor commands open practice material. Typeflight starts
on the first printable key, scores surviving correct characters at five per word,
and counts corrected mistakes in accuracy. Backspace edits; Esc or Ctrl-C quits.
Shell prompts are never executed. Run the last two commands inside a Git repo.
`install lazygit` is experimental only: the Alpine 3.14 Go binary crashed in iSH.
See [experiments](experiments.md) for a tiny offline story generator.

```sh
sh bootstrap.sh --manager sh --config-only
. ~/.config/dotfiles-lite/practice.sh
sh scripts/ish-practice.sh install vim nvim typing bash tig
sh scripts/ish-practice.sh check
vimtutor
nvim +Tutor
typeflight words 30
typeflight shell 60
tig
git diff | tig
```
