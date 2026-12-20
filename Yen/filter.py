"""Exclude unambiguously Simplified forms present in upstream candidate data."""
from pathlib import Path
import sys

excluded = set()
for entry in Path('Yen/OpenCC/STCharacters.txt').read_text(encoding='utf8').splitlines():
    if entry and not entry.startswith('#'):
        char, *variants = entry.split()
        if char not in variants:
            excluded.add(char)
with open('Source/Data/data.txt', encoding='utf8') as source, open(sys.argv[1], 'w', encoding='utf8') as dest:
    for line in source:
        if line.startswith("#") or ("ㄅ" <= line[0] <= "ㄩ" and excluded.isdisjoint(line.split()[1])):
            dest.write(line)
