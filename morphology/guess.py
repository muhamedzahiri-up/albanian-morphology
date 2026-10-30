"""Conservative fallback. Hypotheses never enter the dictionary."""
from dataclasses import dataclass
from .grammar import clean, realize
from .lexicon import Noun, SLOTS


@dataclass(frozen=True)
class Prediction:
    source: str
    readings: list[str]


def guesses(word):
    # Infer unknown stems from supported productive patterns using the
    # same suffix rules as generation. Require an overt ending.
    patterns = [
        ("M", "i", "", "e"),
        ("M", "i", "", "ë"),
        ("M", "u", "", "ë"),
        ("F", "a", "ë", "a"),
        ("F", "e", "e", "e"),
        ("F", "ia", "i", "i"),
    ]
    candidates = set()
    for gender, kind, final, plural in patterns:
        sample = Noun("x"+final, gender, kind, "x"+plural, "")
        for slot in SLOTS:
            ending = realize(sample, *slot)[1:]
            if not ending or not word.endswith(ending):
                continue
            stem = word.removesuffix(ending)
            if len(stem) < 2 or not set(stem) & set("aeëiouy"):
                continue
            if gender == "M" and (stem[-1] in "kgh") != (kind == "u"):
                continue
            candidates.add("+".join((stem+final, "N", *slot)))
    return sorted(candidates)


def lookup(grammar, text):
    word = clean(text)
    found = grammar.analyze(word)
    if found:
        return Prediction("dictionary", found)
    inferred = guesses(word)
    return Prediction("guess" if inferred else "none", inferred)
