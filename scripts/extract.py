"""Rebuild the attributed extract from the pinned UniMorph file, without network access."""
from collections import defaultdict
import csv
import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "data"
DIGEST = "f0e00a1cfb2b07a1b057987edcd8eeb3ba4c57ad8e6bbb978f091292b0cfdb84"


def extract(source):
    raw = Path(source).read_bytes()
    if hashlib.sha256(raw).hexdigest() != DIGEST:
        raise ValueError("Unexpected UniMorph revision")
    with (ROOT / "core.csv").open(encoding="utf-8") as f:
        known = {row["lemma"] for row in csv.DictReader(f)}
    unseen = set((ROOT / "unseen.txt").read_text(encoding="utf-8").splitlines())
    if known & unseen:
        raise ValueError("Reserved nouns must remain outside the lexicon")
    rows = [s for s in raw.decode().splitlines()
            if "\tN;" in s and s.split("\t")[0] in known | unseen]
    (ROOT / "unimorph.tsv").write_text("\n".join(rows) + "\n", encoding="utf-8")

    # Select by lemma and feature inventory only, before looking at predictions.
    with (ROOT / "lexicon.csv").open(encoding="utf-8") as f:
        added = {row["lemma"] for row in csv.DictReader(f)} - known
    if added & unseen:
        raise ValueError("A reserved noun was imported")
    tags = {row.split("\t")[2] for row in rows}
    candidates = defaultdict(list)
    for line in raw.decode().splitlines():
        lemma, _, tag = line.partition("\t")
        if lemma in added and "\tN;" in tag:
            candidates[lemma].append(line)
    with (ROOT / "additional.tsv").open("w", encoding="utf-8") as output:
        for lemma, sample in sorted(candidates.items()):
            if len(sample) == len(tags) and {row.split("\t")[2] for row in sample} == tags:
                output.write("\n".join(sample) + "\n")


if __name__ == "__main__":
    extract(sys.argv[1])
