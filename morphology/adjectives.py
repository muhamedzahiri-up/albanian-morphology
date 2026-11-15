"""Albanian adjective agreement in the indefinite nominative context."""
import csv
from dataclasses import dataclass

from .transducer import Paradigms
from .grammar import clean
from .lexicon import ROOT

SLOTS = (("M", "SG"), ("F", "SG"), ("M", "PL"), ("F", "PL"))
LINKERS = dict(zip(SLOTS, ("i", "e", "të", "të")))


@dataclass(frozen=True)
class Adjective:
    lemma: str
    kind: str
    stem: str
    masculine_plural: str
    feminine_plural: str

    @property
    def article(self):
        return "PLAIN" if self.kind in {"plain", "fixed"} else "ART"

    def forms(self):
        """Unlinked bodies in SLOTS order. The linker is a separate token."""
        w = self.lemma
        if self.kind == "a":
            return w, w, w, self.stem+"a"
        if self.kind == "e":
            return w, self.stem+"e", w, self.stem+"e"
        if self.kind == "plain":
            return w, w+"e", w+"ë", w+"e"
        if self.kind == "fixed":
            return w, w, w, w
        if self.kind == "irregular":
            return w, self.stem, self.masculine_plural, self.feminine_plural
        raise ValueError(f"Unknown adjective class {self.kind}")


def read_adjectives():
    with (ROOT / "data/adjectives.csv").open(encoding="utf-8") as file:
        rows = [Adjective(*row) for row in list(csv.reader(file))[1:]]
    words = {entry.lemma: entry for entry in rows}
    if len(words) != len(rows):
        raise ValueError("Duplicate adjective")
    return words


def split_input(text):
    parts = text.split()
    if len(parts) == 1:
        return "", clean(parts[0])
    if len(parts) == 2 and clean(parts[0]) in LINKERS.values():
        return clean(parts[0]), clean(parts[1])
    raise ValueError("Expected a word, optionally preceded by i, e or të")


class AdjectiveGrammar(Paradigms):
    def __init__(self):
        super().__init__(read_adjectives(), "ADJ",
                         lambda entry: tuple((*slot, entry.article) for slot in SLOTS))

    def generate(self, lemma, gender, number):
        lemma = clean(lemma)
        if (gender, number) not in SLOTS:
            raise ValueError("Unsupported adjective features")
        if lemma not in self.entries:
            return []
        article = self.entries[lemma].article
        prefix = LINKERS[gender, number] + " " if article == "ART" else ""
        tag = f"{lemma}+ADJ+{gender}+{number}+{article}"
        return sorted({prefix + body for body in self._machine(lemma).generate(tag)})

    def analyze(self, text):
        linker, word = split_input(text)
        if word[:3] not in self.groups:
            return []
        found = set()
        for tag in self._machine(word).analyze(word):
            _, _, gender, number, article = tag.split("+")
            if not linker or (article == "ART" and linker == LINKERS[gender, number]):
                found.add(tag)
        return sorted(found)
