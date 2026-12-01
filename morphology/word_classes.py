"""Finite-state lexicon for articles, pronouns and other common word classes.

The edited sample uses the Albanian UD conventions for parts of speech
(https://universaldependencies.org/sq/index.html), with ARTCL displayed as
the Albanian grammatical class of articles and mapped to DET in context.
"""
import csv
from collections import defaultdict
from dataclasses import dataclass
from functools import cache
from unicodedata import normalize

from pyfoma import FST

from .lexicon import ROOT

CONTEXT_POS = {"ARTCL": "DET", "PRON": "PRON", "ADV": "ADV", "ADP": "ADP",
               "CCONJ": "CCONJ", "SCONJ": "SCONJ", "PART": "PART", "NUM": "NUM", "INTJ": "INTJ"}


@dataclass(frozen=True)
class Entry:
    word: str
    lemma: str
    category: str
    features: tuple[str, ...]

    @property
    def reading(self):
        return "+".join((self.lemma, self.category, *self.features))


def normalize_form(text):
    text = normalize("NFC", text).lower().replace("’", "'").replace("ʼ", "'")
    return " ".join(text.split())


@cache
def entries():
    with (ROOT / "data/word-classes.tsv").open(encoding="utf-8", newline="") as file:
        rows = tuple(Entry(row["word"], row["lemma"], row["category"],
                           tuple(row["features"].split("+")) if row["features"] else ())
                     for row in csv.DictReader(file, delimiter="\t"))
    if len(set(rows)) != len(rows):
        raise ValueError("Duplicate reading in word-class lexicon")
    return rows


def literal(text):
    # PyFoma RLG treats unescaped spaces as alignment and apostrophes as quotes.
    return "".join('\\' + char if char in " '" else char for char in text)


@cache
def transducer():
    return FST.rlg({"Root": [((literal(entry.reading), literal(entry.word)), "#") for entry in entries()]},
                   "Root").determinize().minimize()


def analyze(text):
    word = normalize_form(text)
    if not 0 < len(word) <= 64 or not all(c.isalpha() or c in " '" for c in word):
        return []
    return sorted(set(transducer().analyze(word)))


@cache
def index():
    grouped = defaultdict(set)
    for entry in entries():
        grouped[entry.lemma, entry.category].add(entry)
    return grouped


def inventory():
    rows = []
    for (lemma, category), group in sorted(index().items()):
        words = sorted({entry.word for entry in group})
        rows.append(dict(lemma=lemma, category=category, count=len(words), forms=words))
    return rows


def forms(text, category):
    if category not in CONTEXT_POS:
        raise ValueError("Unsupported word class")
    lemma = normalize_form(text)
    readings = {entry.reading for entry in index().get((lemma, category), ())}
    return [dict(word=word, features=tag.split("+")[2:])
            for tag in sorted(readings) for word in sorted(set(transducer().generate(tag)))]
