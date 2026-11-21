"""Conservative fallback. Hypotheses never enter the dictionary."""
from dataclasses import dataclass
from .grammar import clean, realize
from .lexicon import Noun, SLOTS


@dataclass(frozen=True)
class Prediction:
    source: str
    readings: list[str]


PATTERNS = (
    ("M", "i", "", "e"),
    ("M", "i", "", "ë"),
    ("M", "u", "", "ë"),
    ("F", "a", "ë", "a"),
    ("F", "e", "e", "e"),
    ("F", "ia", "i", "i"),
)


def pattern_noun(stem, pattern):
    gender, kind, final, plural = pattern
    return Noun(stem + final, gender, kind, stem + plural, "")


def hypotheses(word):
    # Each item retains the class and overt ending used to infer the reading.
    for pattern_id, pattern in enumerate(PATTERNS):
        gender, kind, _, _ = pattern
        sample = pattern_noun("x", pattern)
        for slot in SLOTS:
            ending = realize(sample, *slot)[1:]
            if not ending or not word.endswith(ending):
                continue
            stem = word.removesuffix(ending)
            if len(stem) < 2 or not set(stem) & set("aeëiouy"):
                continue
            if gender == "M" and (stem[-1] in "kgh") != (kind == "u"):
                continue
            noun = pattern_noun(stem, pattern)
            yield "+".join((noun.lemma, "N", *slot)), pattern_id, len(ending)


def guesses(word):
    return sorted({reading for reading, _, _ in hypotheses(word)})


def lookup(grammar, text):
    word = clean(text)
    found = grammar.analyze(word)
    if found:
        return Prediction("dictionary", found)
    inferred = guesses(word)
    return Prediction("guess" if inferred else "none", inferred)
