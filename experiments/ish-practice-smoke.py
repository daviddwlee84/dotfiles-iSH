"""Run inside the isolated lab image with the practice guest mounted at /lab."""

import os
from pathlib import Path

import pexpect


os.environ['TERM'] = 'xterm-256color'


def probe(command, actions=()):
    print(command, flush=True)
    setup = ('export PATH=/root/artifacts:/usr/bin:/bin:/usr/sbin:/sbin HOME=/root; '
             'cd /root/demo || exit 1; . /root/.config/dotfiles-lite/profile.sh; ')
    with pexpect.spawn('/lab/build/ish', ['-f', '/lab/guest', '/bin/sh', '-ic', setup + command],
                       encoding='utf-8', codec_errors='replace',
                       dimensions=(30, 80), timeout=40) as child:
        for pattern, keys in actions:
            child.expect(pattern)
            child.send(keys)
        child.expect(pexpect.EOF)
        child.close()
        if child.exitstatus != 0:
            raise RuntimeError(f'{command}: exit={child.exitstatus}, signal={child.signalstatus}')


for editor in ('vim -Nu NONE -i NONE -es', 'nvim --headless -u NONE -i NONE'):
    probe(editor + ''' -c 'help motion' -c 'if getline(".") !~ "{motion}" | cq | endif' -c 'qa!' ''')
for tutor in ('vimtutor', 'nvim -i NONE +Tutor'):
    probe(tutor, [('(?i)lesson', ':qa!\r')])
probe('tig', [('fixture', 'q')])
probe('git diff | tig', [('delta', 'q')])
for keys, result in [('a\x03', 'Stopped'), ('abc\x7fd', 'WPM .*accuracy')]:
    probe('before=$(stty -g); typeflight shell; test "$(stty -g)" = "$before"',
          [('highlighted', keys), (result, '')])
if Path('/lab/guest/data/root/artifacts/tiny').is_dir():
    probe('cd /root/artifacts/tiny && sha256sum -c SHA256SUMS && '
          './story stories260K.bin -z tok512.bin -n 48 -t 0 -s 42 -i "Once upon a time"',
          [('cat named Tom', '')])
print('Offline practice passed')
