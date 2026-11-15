"""Create a reproducible, frequency-ranked dictionary from a pinned UniParser snapshot."""
import csv
import hashlib
import re
import sys
from collections import defaultdict
from pathlib import Path

DATA = Path(__file__).resolve().parents[1] / "data"
SIZE = 10_000
NOUN_SHA = "e6ac57e97e34fadbbcde006686ccbcd2188942afbb79b2c64485f0dd1d48b559"
FREQ_SHA = "0de0e41ce3a6b2fafbfad7d5ac87b65adfa8bdc0facabc91c4495a30cdf397af"
ALPHA = re.compile(r"[a-zëç]{2,50}")
CLASSES = {"1a": "i", "1b": "i", "1c": "ai", "2a": "u", "2b": "u",
           "3a": "a", "3b": "e", "3c": "ja", "3d": "ia", "3e": "jo", "3f": "r"}
PLURALS = {"5a": "t", "5b": "të", "5c": "it", "5e": "ët"}


def checked(path, digest):
    data = Path(path).read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"Wrong source revision for {path}")
    return data.decode("utf-8-sig")


def candidate(block):
    fields = defaultdict(list)
    for line in block.splitlines():
        name, sep, value = line.strip().partition(": ")
        if sep:
            fields[name].append(value)
    if not all(fields[key] for key in ("lex", "gramm", "stem", "paradigm")):
        return
    word = fields["lex"][0]
    tags = fields["gramm"][0].split(",")
    if not ALPHA.fullmatch(word) or tags[0] != "NOUN" or len(tags) < 2:
        return
    if tags[1] not in {"m", "mf", "f"} or {"nonst", "Gheg", "dial", "prop", "surname"} & set(tags):
        return
    slots = [s.split("//")[0].rstrip(".") for s in fields["stem"][0].split("|")]
    if len(slots) < 2 or word != slots[1] or not all(ALPHA.fullmatch(s) for s in slots):
        return
    sg = next((s for s in fields["paradigm"] if s in CLASSES), None)
    pl = next((s for s in fields["paradigm"] if s in PLURALS), None)
    if not sg or not pl:
        return
    kind = "ai" if word == "vëlla" else CLASSES[sg]
    stem = extra = ""
    if sg in {"1b", "2b", "3a", "3b", "3c", "3e"}:
        if len(slots) < 3:
            return
        stem = slots[2]
    if sg == "3b":
        if len(slots) < 4:
            return
        extra = slots[3]
    if sg == "3a" and stem != word[:-1]:
        kind = "r"
    if sg == "3f":
        stem = word
    return (word, "F" if tags[1] == "f" else "M", kind, slots[0], stem,
            PLURALS[pl], extra)


def expand(source, rank_file):
    with (DATA / "core.csv").open(encoding="utf-8") as handle:
        core = [tuple(row) + ("", "") for row in list(csv.reader(handle))[1:]]
    excluded = {row[0] for row in core}
    excluded.update((DATA / "unseen.txt").read_text(encoding="utf-8").splitlines())
    pool = {}
    for block in checked(source, NOUN_SHA).split("-lexeme"):
        row = candidate(block)
        if row and row[0] not in excluded:
            pool.setdefault(row[0], row)
    frequencies = {}
    for line in checked(rank_file, FREQ_SHA).splitlines():
        word, sep, number = line.rpartition("\t")
        if sep and word in pool and number.isdigit():
            frequencies[word] = int(number)
    ranked = sorted(frequencies, key=lambda w: (-frequencies[w], w))
    rows = core + [pool[w] for w in ranked[:SIZE - len(core)]]
    if len(rows) != SIZE:
        raise ValueError("Not enough eligible nouns")
    with (DATA / "lexicon.csv").open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(["lemma", "gender", "class", "plural", "stem", "article", "nom_stem"])
        writer.writerows(sorted(rows))
    print(f"{len(core)} custom + {len(rows)-len(core)} ranked from {len(ranked)} eligible entries")


if __name__ == "__main__":
    expand(*sys.argv[1:])
