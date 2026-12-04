"""Bidirectional noun + noun/adjective composition, independent of inflection."""
import csv
from dataclasses import dataclass
from functools import cache
from string import ascii_lowercase

from pyfoma import FST

from .grammar import clean
from .lexicon import ROOT


@dataclass(frozen=True, order=True)
class Compound:
    word: str
    left: str
    right: str
    category: str
    evidence: str


@cache
def inventory():
    pairs = {}
    words = set()
    with (ROOT / "data/compounds.csv").open(encoding="utf-8") as source:
        for row in csv.DictReader(source):
            left, right = row["left"], row["right"]
            key = left, right, row["category"]
            if key in pairs or key[2] not in {"N", "ADJ"}:
                raise ValueError(f"Invalid compound entry: {key}")
            pairs[key] = row["evidence"]
            words.add(left + right)
    return pairs, words


@cache
def components():
    def lemmas(filename):
        with (ROOT / "data" / filename).open(encoding="utf-8") as source:
            return {row["lemma"] for row in csv.DictReader(source)}

    nouns = lemmas("lexicon.csv")
    adjectives = lemmas("adjectives.csv")
    for left, right, category in inventory()[0]:
        nouns.add(left)
        (nouns if category == "N" else adjectives).add(right)
    return nouns, {"N": nouns, "ADJ": adjectives}


def spelling_key(word):
    return word.replace("ë", "e").replace("ç", "c")


def restore_spelling(word, vocabulary):
    """Accept a missing diacritic only when the intended entry is unambiguous."""
    if word in vocabulary:
        return word
    key = spelling_key(word)
    alternatives = [item for item in vocabulary if spelling_key(item) == key]
    return alternatives[0] if len(alternatives) == 1 else word


@cache
def transducer():
    # On the lexical side, delimit the two components with POS markers.
    # On the surface side, erase the markers. In reverse the machine explores
    # every internal boundary. Lexical checks then reject unattested parts.
    letters = ascii_lowercase + "ëç"
    return FST.rlg({
        "Root": [(c, "Left") for c in letters],
        "Left": [(c, "Left") for c in letters] + [(("+N+", ""), "Boundary")],
        "Boundary": [(c, "Right") for c in letters],
        "Right": [(c, "Right") for c in letters] + [(("+N", ""), "#"), (("+ADJ", ""), "#")],
    }, "Root")


def _classify(word, tags, *, known_only=False):
    pairs, words = inventory()
    matches = set()
    for tag in tags:
        left, _, right, category = tag.split("+")
        evidence = pairs.get((left, right, category))
        if evidence:
            matches.add(Compound(word, left, right, category, evidence))
        elif not known_only and word not in words and left != right:
            nouns, allowed = components()
            if left in nouns and right in allowed[category]:
                matches.add(Compound(word, left, right, category, "rule"))
    return sorted(matches)


def compose(left, right):
    left = clean(left)
    parts = right.split()
    linked = len(parts) == 2 and clean(parts[0]) == "i"
    right = clean(parts[1] if linked else right)
    if len(left) + len(right) > 64:
        raise ValueError("A compound can have up to 64 letters")
    nouns, allowed = components()
    left = restore_spelling(left, nouns)
    right = restore_spelling(right, allowed["ADJ"] if linked else nouns | allowed["ADJ"])
    results = []
    for category in (("ADJ",) if linked else ("ADJ", "N")):
        tag = f"{left}+N+{right}+{category}"
        for word in transducer().generate(tag):
            results.extend(_classify(word, [tag]))
    return sorted(results)


def decompose(text, *, known_only=False):
    word = clean(text)
    if known_only and word not in inventory()[1]:
        return []
    matches = _classify(word, transducer().analyze(word), known_only=known_only)
    if matches or known_only:
        return matches
    restored = restore_spelling(word, inventory()[1])
    if restored == word:
        return []
    return _classify(restored, transducer().analyze(restored), known_only=True)
