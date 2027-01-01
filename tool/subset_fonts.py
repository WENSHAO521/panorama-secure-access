"""Rebuilds the bundled Noto subsets in assets/fonts, one pair per Han variant.

Usage: python3 tool/subset_fonts.py <dir>
<dir> holds the variable fonts from github.com/google/fonts (ofl/notosans{sc,tc,jp,kr}
and ofl/notoserif{sc,tc,jp,kr}, named as there, e.g. `NotoSansSC[wght].ttf`); needs fonttools.
Each language keeps its common characters (GB2312, Big5 level 1, JIS X 0208, KS X 1001),
every character in lib/ and the ARB files, Latin, Greek, Cyrillic, punctuation and kana;
anything else falls back to the next bundled font, then to the system.
"""
import glob
import subprocess
import sys
import tempfile

ROOT = __file__.rsplit('/tool/', 1)[0]
# Regular and Bold for text, SemiBold for the serif star-chart titles.
SANS_WEIGHTS = {'Regular': 400, 'Bold': 700}
SERIF_WEIGHTS = {'SemiBold': 600}


def decoded(codec, rows, cells):
    chars = set()
    for b1 in rows:
        for b2 in cells:
            try:
                chars.add(bytes([b1, b2]).decode(codec))
            except UnicodeDecodeError:
                pass
    return chars


LANGUAGES = {
    'SC': lambda: decoded('gb2312', range(0xB0, 0xF8), range(0xA1, 0xFF)),
    'TC': lambda: decoded('big5', range(0xA4, 0xC7), [*range(0x40, 0x7F), *range(0xA1, 0xFF)]),
    'JP': lambda: decoded('euc_jp', range(0xB0, 0xF5), range(0xA1, 0xFF)),
    'KR': lambda: decoded('euc_kr', range(0xB0, 0xC9), range(0xA1, 0xFF)),
}


def shared():
    chars = set()
    for pattern in ('**/*.arb', 'lib/**/*.dart', 'assets/**/*.js'):
        for path in glob.glob(f'{ROOT}/{pattern}', recursive=True):
            with open(path, encoding='utf-8', errors='ignore') as file:
                chars |= set(file.read())
    points = {ord(c) for c in chars if ord(c) >= 0x2E80}
    for first, last in [(0x20, 0x7E), (0xA0, 0x24F), (0x370, 0x52F), (0x2000, 0x206F),
                        (0x20A0, 0x20CF), (0x2100, 0x21FF), (0x2460, 0x257F), (0x25A0, 0x25FF),
                        (0x3000, 0x30FF), (0xFF00, 0xFFEF)]:
        points |= set(range(first, last + 1))
    return points


def main(source_dir):
    common = shared()
    with tempfile.TemporaryDirectory() as tmp:
        for language, chars in LANGUAGES.items():
            unicodes = f'{tmp}/{language}.txt'
            with open(unicodes, 'w') as file:
                points = sorted(common | {ord(c) for c in chars()})
                file.write('\n'.join(f'U+{p:04X}' for p in points))
            for kind, weights in (('Sans', SANS_WEIGHTS), ('Serif', SERIF_WEIGHTS)):
                source = f'{source_dir}/Noto{kind}{language}[wght].ttf'
                for style, weight in weights.items():
                    name = f'Noto{kind}{language}-{style}'
                    instance = f'{tmp}/{name}.ttf'
                    subprocess.run(['fonttools', 'varLib.instancer', '-q', source,
                                    f'wght={weight}', '-o', instance], check=True)
                    subprocess.run(['pyftsubset', instance, f'--unicodes-file={unicodes}',
                                    '--layout-features=*', '--no-hinting', '--desubroutinize',
                                    '--name-IDs=*', f'--output-file={ROOT}/assets/fonts/{name}.ttf'],
                                   check=True)


if __name__ == '__main__':
    main(sys.argv[1])
