"""Build a limited OpenCC prefix dictionary from bundled McBopomofo readings.
Only convert known phrases. Do not rewrite isolated 著, names or unknown words.
"""
from pathlib import Path

root = Path(__file__).parent
readings = {}
for line in (root / 'data.txt').read_text(encoding='utf8').splitlines()[1:]:
    if '著' not in line:
        continue
    key, word, _ = line.split()
    if len(word) > 1 and word.endswith('著'):
        readings.setdefault(word, set()).add(key.split('-')[-1])

with (root / 'wenink_variants.txt').open('w', encoding='utf8') as out:
    for word, sounds in sorted(readings.items()):
        if sounds <= {'ㄓㄜ˙', 'ㄓㄠˊ'}:
            print(word, word[:-1] + '着', sep='\t', file=out)
