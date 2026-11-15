"""Build the adjective lexicon and an independent UD token sample offline."""
import csv
import re
import sys
from pathlib import Path

from expand import ALPHA, DATA, FREQ_SHA, checked

LEX_SHA = "d20ec5429e9ce9e8f69a3f0f72b6ce50bebd82361c35d38a3260c27cc4e573c9"
SPLITS = {
    "train": "afd5faa6893363a23143f37ceed28ff194a4dde9c300124d9ef6eb0465ced97a",
    "dev": "9cabb2937fea2870246cca249b1d4818502a7d382255fbf7377d8d7c9f0a26e7",
    "test": "c693a5370df5228445e45cbe72329800d0513cf7bdd71602e7b5f245405131f9",
}
SIZE = 2000
# Keep representative alternations and colors even if their citation forms
# are less common than adjective-like participles in the frequency list.
EXAMPLES = set("bukur mirë bardhë kuq vogël madh ri keq zi lig vjetër gjatë gjelbër kaltër "
               "ëmbël lumtur qetë zgjuar ndershëm rëndësishëm shqiptar interesant modern blu gri".split())


def entry(block):
    fields = dict(re.findall(r"^ (\w+): (.+)$", block, re.M))
    word = fields.get("lex", "")
    tags = fields.get("gramm", "").split(",")
    if tags[0] != "A" or not ALPHA.fullmatch(word) or set(tags) & {"nonst", "Gheg", "dial"}:
        return
    parts = [s.split("//")[0].rstrip(".") for s in fields["stem"].split("|")]
    if word != parts[0] or not all(ALPHA.fullmatch(s) for s in parts):
        return
    p = fields["paradigm"]
    # UniParser paradigm IDs encode endings. Linker classes here are a
    # project mapping for adjectives after indefinite nominative nouns.
    kind, stem, mpl, fpl = "", "", "", ""
    if p in {"adj-3-1", "adj-3-2"}:
        kind = "plain"
    elif p == "unchangeable" and word in {"blu", "gri", "bruto", "nudo", "mavi"}:
        kind = "fixed"
    elif p in {"adj-2-1", "adj-2-2", "adj-2-1-a"} and len(parts) >= 2:
        kind, stem = "a", parts[1]
    elif p in {"adj-2-2-a", "adj-2-3"}:
        kind, stem = "a", word
    elif p == "adj-1-3" and word == "kuq":
        kind, stem = "e", word
    elif (p in {"adj-1-2-a", "adj-1-4", "adj-1-1"} or
          (p == "adj-1-2" and word.endswith("ëm"))) and len(parts) >= 2:
        kind, stem = "e", parts[1]
    elif word in {"madh", "ri", "keq", "zi", "lig", "vogël"}:
        kind = "irregular"
        if word == "vogël":
            stem, mpl, fpl = word, parts[2], parts[4]
        else:
            stem, mpl, fpl = parts[1:4]
            if p == "zi":
                stem += "ë"
    if kind:
        return word, kind, stem, mpl, fpl


def dictionary(source, counts):
    pool = {}
    for block in checked(source, LEX_SHA).split("-lexeme"):
        row = entry(block)
        if row:
            pool.setdefault(row[0], row)
    freq = {}
    for line in checked(counts, FREQ_SHA).splitlines():
        word, _, count = line.rpartition("\t")
        if word in pool and count.isdigit():
            freq[word] = int(count)
    words = sorted(freq.keys() | EXAMPLES, key=lambda w: (w not in EXAMPLES, -freq.get(w, 0), w))
    if len(words) < SIZE or not EXAMPLES <= pool.keys():
        raise ValueError(f"Insufficient entries or missing examples: {EXAMPLES - pool.keys()}")
    with (DATA / "adjectives.csv").open("w", newline="", encoding="utf-8") as out:
        rows = csv.writer(out, lineterminator="\n")
        rows.writerow(["lemma", "class", "stem", "masculine_plural", "feminine_plural"])
        rows.writerows(pool[w] for w in sorted(words[:SIZE]))


def reference(paths):
    tokens = []
    for (split, digest), path in zip(SPLITS.items(), paths, strict=True):
        for line in checked(path, digest).splitlines():
            if line.startswith("# sent_id = "):
                sentence = line.split(" = ")[1]
            cols = line.split("\t")
            if len(cols) != 10 or cols[3] != "ADJ" or not cols[0].isdigit():
                continue
            features = dict(pair.split("=") for pair in cols[5].split("|") if "=" in pair)
            gender = {"Masc": "M", "Fem": "F"}.get(features.get("Gender"), "")
            number = {"Sing": "SG", "Plur": "PL"}.get(features.get("Number"), "")
            tokens.append((split, sentence, cols[0], cols[2], cols[1], gender, number))
    with (DATA / "staf.tsv").open("w", newline="", encoding="utf-8") as out:
        rows = csv.writer(out, delimiter="\t", lineterminator="\n")
        rows.writerow(["split", "sentence", "token", "lemma", "word", "gender", "number"])
        rows.writerows(tokens)


if __name__ == "__main__":
    dictionary(*sys.argv[1:3])
    reference(sys.argv[3:])
