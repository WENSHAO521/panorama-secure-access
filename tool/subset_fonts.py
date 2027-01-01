"""Rebuilds the bundled Noto Sans SC / Noto Serif SC subsets in assets/fonts.

Usage: python3 tool/subset_fonts.py <NotoSansSC[wght].ttf> <NotoSerifSC[wght].ttf>
(from github.com/google/fonts ofl/notosanssc and ofl/notoserifsc; needs fonttools).
Keeps GB2312, Big5 level 1, every character in lib/ and the ARB files, Latin,
punctuation, arrows, box drawing and kana; anything else falls back to the system.
"""
import glob
import subprocess
import sys
import tempfile

ROOT = __file__.rsplit('/tool/', 1)[0]


def codepoints():
    chars = set()
    for b1 in range(0xB0, 0xF8):
        for b2 in range(0xA1, 0xFF):
            try:
                chars.add(bytes([b1, b2]).decode('gb2312'))
            except UnicodeDecodeError:
                pass
    for b1 in range(0xA4, 0xC7):
        for b2 in [*range(0x40, 0x7F), *range(0xA1, 0xFF)]:
            try:
                chars.add(bytes([b1, b2]).decode('big5'))
            except UnicodeDecodeError:
                pass
    for pattern in ('**/*.arb', 'lib/**/*.dart', 'assets/**/*.js'):
        for path in glob.glob(f'{ROOT}/{pattern}', recursive=True):
            with open(path, encoding='utf-8', errors='ignore') as file:
                chars |= set(file.read())
    points = {ord(c) for c in chars if ord(c) >= 0x2E80}
    for first, last in [(0x20, 0x7E), (0xA0, 0x24F), (0x2000, 0x206F), (0x20A0, 0x20CF),
                        (0x2100, 0x21FF), (0x2460, 0x257F), (0x25A0, 0x25FF),
                        (0x3000, 0x30FF), (0xFF00, 0xFFEF)]:
        points |= set(range(first, last + 1))
    return sorted(points)


def main(sans, serif):
    with tempfile.TemporaryDirectory() as tmp:
        unicodes = f'{tmp}/unicodes.txt'
        with open(unicodes, 'w') as file:
            file.write('\n'.join(f'U+{p:04X}' for p in codepoints()))
        for source, name, weight in [(sans, 'NotoSansSC-Regular', 400), (sans, 'NotoSansSC-Medium', 500),
                                     (sans, 'NotoSansSC-Bold', 700), (serif, 'NotoSerifSC-Regular', 400),
                                     (serif, 'NotoSerifSC-SemiBold', 600)]:
            instance = f'{tmp}/{name}.ttf'
            subprocess.run(['fonttools', 'varLib.instancer', '-q', source, f'wght={weight}', '-o', instance],
                           check=True)
            subprocess.run(['pyftsubset', instance, f'--unicodes-file={unicodes}', "--layout-features=*",
                            '--no-hinting', '--desubroutinize', "--name-IDs=*",
                            f'--output-file={ROOT}/assets/fonts/{name}.ttf'], check=True)


if __name__ == '__main__':
    main(*sys.argv[1:3])
