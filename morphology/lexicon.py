"""Lexical and grammatical input shared by the grammar and interface."""
import csv
from dataclasses import dataclass
from itertools import product
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CASES = ("NOM", "ACC", "GEN", "DAT", "ABL")
SLOTS = tuple(product(CASES, ("SG", "PL"), ("NDEF", "DEF")))


@dataclass(frozen=True)
class Noun:
    lemma: str
    gender: str
    kind: str
    plural: str
    stem: str
    article: str = ""
    nom_stem: str = ""


def read_lexicon(*, core_only=False):
    name = "core.csv" if core_only else "lexicon.csv"
    with (ROOT / "data" / name).open(encoding="utf-8") as file:
        rows = [Noun(*row) for row in list(csv.reader(file))[1:]]
    nouns = {n.lemma: n for n in rows}
    if len(nouns) != len(rows):
        raise ValueError("Duplicate lemma")
    return nouns
