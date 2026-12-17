"""Offline single-line typing practice for small terminals."""

import argparse
import math
import os
import random
import select
import shutil
import sys
import termios
import time
import tty

WORDS = """the and a for to from in on my your have at by with not all one two when
up down left right back into out over under now time day see make small long new
get find call home good work last take look read write open keep move only again
walk sleep book light water rain city sky fly high wing cloud wind night land
train seat trip map road tree air sea blue green sun moon star bird fox cat dog""".split()
COMMANDS = (
    "git status -sb", "git diff --stat", "git log --oneline", "git show HEAD",
    "git branch -a", "git diff --cached", "git add -p", "git switch main",
    "ls -lah", "cd ..", "pwd", "grep -n TODO README.md", "vim notes.md",
    "find . -name '*.py'", "tmux ls", "sort words.txt | uniq -c", "echo $HOME",
)


def play(pool, seconds):
    target = random.choice(pool)
    typed = ""
    hits = attempts = 0
    deadline = None
    while True:
        remaining = seconds if deadline is None else deadline - time.monotonic()
        if remaining <= 0:
            break
        prefix = f"{math.ceil(remaining):2}s "
        width = max(2, shutil.get_terminal_size().columns - len(prefix) - 1)
        while len(target) - len(typed) < width:
            target += " " + random.choice(pool)
        start = max(0, len(typed) - width // 3)
        past = "".join(
            ("\033[32m" if char == target[i] else "\033[41;97m") + char
            for i, char in enumerate(typed[start:], start)
        )
        future = target[len(typed):start + width]
        print(f"\r\033[K{prefix}{past}\033[7m{future[0]}\033[0m{future[1:]}", end="", flush=True)
        if not select.select([0], [], [], min(1, remaining))[0]:
            continue
        key = os.read(0, 1)
        if key in (b"", b"\x1b", b"\x03"):
            raise KeyboardInterrupt
        if key in (b"\x7f", b"\x08"):
            typed = typed[:-1]
        elif b" " <= key <= b"~":
            if deadline is None:
                deadline = time.monotonic() + seconds
            attempts += 1
            hits += key[0] == ord(target[len(typed)])
            typed += key.decode("ascii")
    correct = sum(a == b for a, b in zip(typed, target))
    print(f"\n{correct * 12 / seconds:.1f} WPM | {100 * hits / attempts:.1f}% accuracy")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", nargs="?", choices=("words", "shell"), default="words")
    parser.add_argument("seconds", nargs="?", type=int, choices=(30, 60), default=30)
    args = parser.parse_args()
    if not (sys.stdin.isatty() and sys.stdout.isatty()):
        parser.error("use an interactive terminal")
    print("Type the highlighted character to start. Backspace corrects; Esc quits.")
    saved = termios.tcgetattr(0)
    try:
        tty.setcbreak(0)
        play(WORDS if args.mode == "words" else COMMANDS, args.seconds)
    except KeyboardInterrupt:
        print("\033[0m\nStopped.")
    finally:
        termios.tcsetattr(0, termios.TCSADRAIN, saved)


if __name__ == "__main__":
    main()
