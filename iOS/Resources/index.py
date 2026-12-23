"""Regenerate the offset index from the exact bundled data.txt with Python 3."""
from pathlib import Path
import struct
import sys
root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
tones = 'ˊˇˋ˙'
def key(s):
    h = 2166136261
    for b in s.encode():
        h = ((h ^ b) * 16777619) & 0xffffffff
    return h
rows, readings = [], {}
with (root/'data.txt').open('rb') as source:
    while True:
        offset = source.tell()
        line = source.readline()
        if not line: break
        if line.startswith(b'#'): continue
        pronunciation, word, score = line.decode().split()
        syllables = [part.rstrip(tones) for part in pronunciation.split('-')]
        full = ''.join(syllables)
        if word == full: continue
        rows.append((key(full), offset))
        initials = ''.join(part[0] for part in syllables)
        if initials != full:
            rows.append((key(initials), offset))
        if len(word) == len(syllables) == 1:
            readings[word] = max(readings.get(word,(-100,'')), (float(score), full))
with (root/'Readings.idx').open('wb') as out:
    out.write(struct.pack('<II', len(rows),(root/'data.txt').stat().st_size))
    for pair in sorted(rows): out.write(struct.pack('<II',*pair))
    for char, (_, reading) in sorted(readings.items()):
        out.write((char+' '+reading+'\n').encode())
