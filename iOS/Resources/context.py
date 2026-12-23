"""Build from local twngrams v1.0.0 token_2gram.tsv and token_3gram.tsv (CC BY 4.0).
Usage: python3 iOS/Resources/context.py DIRECTORY
The build never downloads data. See Notices.txt for attribution.
"""
import hashlib
import math
from pathlib import Path
import struct
import sys

root = Path(__file__).parent
source = Path(sys.argv[1])
words = {line.split()[1] for name in ("data.txt", "wenink_modern.txt")
         for line in (root / name).read_text(encoding="utf8").splitlines()
         if not line.startswith("#")}
scores = {}
for n, threshold, digest in [
    (2, 100, "d45f066914803f764e06a63288a2604f5ff36c060c542c5c144d9fb1076e8886"),
    (3, 130, "cfd5aaa5e4264a9d3f726c9b6278f8ba85a4a86ba82bde5da778ab32d561ae89"),
]:
    path = source / f"token_{n}gram.tsv"
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Unexpected twngrams version: {path}")
    with path.open(encoding="utf8") as lines:
        for line in lines:
            operators, tokens = line.split("\t")
            count = int(operators)
            if count < threshold:  # sorted by descending operator count
                break
            parts = tokens.split()
            text = "".join(parts)
            if not 3 <= len(text) <= 4 or not all(t in words for t in parts):
                continue
            # Nonzero digits make the key unique across lengths. 21000**4 fits 58 bits.
            key = 0
            for c in text:
                if not "一" <= c <= "鿿":
                    break
                key = key * 21000 + ord(c) - 0x4DFF
            else:
                # A site can appear under several tokenizations. Never sum those counts.
                score = min(12, round(4 * math.log2(count / 50)))
                scores[key] = max(scores.get(key, 0), score)
    if n == 2 and "--pairs-only" in sys.argv:
        break

if len(scores) * 8 + 8 > 8_000_000:
    raise ValueError("Context table exceeds 8 MB")
with (root / "wenink_context.idx").open("wb") as out:
    out.write(struct.pack("<4sI", b"WIC1", len(scores)))
    for key, score in sorted(scores.items()):
        out.write(struct.pack("<Q", key << 6 | score))
