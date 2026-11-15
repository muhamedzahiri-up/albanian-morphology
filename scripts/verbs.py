"""Select active Albanian verbs before extracting any comparison rows."""
import csv
import re
import sys
from itertools import product

from expand import ALPHA, DATA, FREQ_SHA, checked
from extract import DIGEST

VERB_SHA = "b892ffbf4a09ca2dfd5c4f22b5129ab2bd74ca64f7114122c0540a0bd241ebd1"
SIZE = 1000
EXAMPLES = set("punoj lexoj mësoj shkoj shkruaj hap mbyll vesh ndihmoj dëgjoj këndoj "
               "dashuroj jetoj laj kthej heq filloj mbaroj gatuaj studioj".split())


def regular(block):
    fields = dict(re.findall(r"^ (\w+): (.+)$", block, re.M))
    tags = fields.get("gramm", "").split(",")
    lemma = fields.get("lex", "")
    if tags[0] != "V" or not ALPHA.fullmatch(lemma) or set(tags) & {"med", "nonst", "Gheg", "dial"}:
        return
    kind = fields["paradigm"]
    stems = [v.split("//")[0].rstrip(".") for v in fields["stem"].split("|")]
    if not all(ALPHA.fullmatch(v) for v in stems):
        return
    base = stems[0]
    if kind in {"lexoj", "laj", "kthej", "shkruaj", "brej", "arrij", "ruaj"} and lemma == base+"j":
        if kind == "lexoj" and len(stems) > 1:
            return lemma, "oj", base, base, base, stems[1]
        if kind == "kthej" and len(stems) > 1:
            return lemma, "ej", base, base, base, stems[1]
        if kind == "shkruaj" and len(stems) > 2:
            return lemma, "oj", base, base, stems[2], base
        if kind == "laj":
            return lemma, "aj", base, base, base, base
        if kind in {"brej", "arrij", "ruaj"} and len(stems) >= (3 if kind == "ruaj" else 2):
            past = stems[2 if kind == "ruaj" else 1]
            return lemma, "jt", base, base, past, past+"ë"
    if lemma != base:
        return
    if kind in {"hap", "beh"}:
        return lemma, "consonant", base, base, base, base+"ë"
    if kind in {"heq", "vjel", "zhvesh"} and len(stems) >= (2 if kind == "zhvesh" else 3):
        past = base if kind == "zhvesh" else stems[2]
        return lemma, "consonant", base, stems[1], past, past+"ë"


def dictionary(source, counts):
    with (DATA / "verb_exceptions.tsv").open(encoding="utf-8") as f:
        exceptions = {r["lemma"] for r in csv.DictReader(f, delimiter="\t")}
    pool = {}
    for block in checked(source, VERB_SHA).split("-lexeme"):
        row = regular(block)
        if row and row[0] not in exceptions:
            pool.setdefault(row[0], row)
    freq = {}
    for line in checked(counts, FREQ_SHA).splitlines():
        word, _, number = line.rpartition("\t")
        if word in pool and number.isdigit():
            freq[word] = int(number)
    if not EXAMPLES <= pool.keys():
        raise ValueError(f"Missing examples: {EXAMPLES - pool.keys()}")
    ranked = sorted(freq.keys() | EXAMPLES, key=lambda w: (w not in EXAMPLES, -freq.get(w, 0), w))
    selected = ranked[:SIZE-len(exceptions)]
    rows = [pool[w] for w in selected] + [(w, "explicit", "", "", "", "") for w in exceptions]
    if len(rows) != SIZE:
        raise ValueError("Insufficient verbs")
    with (DATA / "verbs.csv").open("w", newline="", encoding="utf-8") as out:
        writer = csv.writer(out, lineterminator="\n")
        writer.writerow(["lemma", "class", "base", "alternate", "past", "plural"])
        writer.writerows(sorted(rows))
    return {row[0] for row in rows}


def reference(source, words):
    tags = {f"V;{person};{number};IND;{tense}" for person, number, tense in
            product("123", ("SG", "PL"), ("PRS", "IPFV", "PST"))}
    rows = []
    for line in checked(source, DIGEST).splitlines():
        cols = line.split("\t")
        if len(cols) == 3 and cols[0] in words and cols[2] in tags:
            rows.append(line)
    (DATA / "verb-reference.tsv").write_text("\n".join(rows)+"\n", encoding="utf-8")


if __name__ == "__main__":
    reference(sys.argv[3], dictionary(sys.argv[1], sys.argv[2]))
