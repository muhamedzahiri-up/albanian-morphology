"""Classify noun lemmas and rank the rule-based readings of unseen forms."""
import math
from functools import cache

from .classifier import Classifier
from .grammar import Grammar, clean, compile_grammar, realize
from .guess import PATTERNS, hypotheses, pattern_noun
from .lexicon import ROOT, SLOTS

MODELS = ("logistic", "neural")


@cache
def model(name):
    return Classifier.load(ROOT / "data" / f"noun-{name}.json")


def spelling(lemma):
    return [f"suffix:{lemma[-n:]}" for n in range(1, min(5, len(lemma)) + 1)] + [
        f"prefix:{lemma[:2]}", f"length:{min(len(lemma)//3, 5)}",
    ]


def matches_pattern(noun, pattern):
    gender, kind, final, _ = pattern
    if (noun.gender, noun.kind) != (gender, kind) or not noun.lemma.endswith(final):
        return False
    candidate = pattern_noun(noun.lemma.removesuffix(final), pattern)
    return all(realize(noun, *slot) == realize(candidate, *slot) for slot in SLOTS)


def ranked(possibilities, name):
    scores = {}
    distributions = {}
    for reading, class_id, ending_length in possibilities:
        score = float(ending_length)
        if name in MODELS:
            lemma = reading.split("+", 1)[0]
            if lemma not in distributions:
                distributions[lemma] = model(name).probabilities(spelling(lemma))
            chance = distributions[lemma].get(str(class_id), 0)
            score = math.log(max(chance, 1e-12)) + 0.25 * ending_length
        scores[reading] = max(score, scores.get(reading, -math.inf))
    return sorted(scores, key=lambda reading: (-scores[reading], reading))


def paradigm(lemma, name):
    scores = model(name).probabilities(spelling(lemma))
    options = []
    for label, probability in scores.items():
        pattern = PATTERNS[int(label)]
        gender, kind, final, _ = pattern
        stem = lemma.removesuffix(final)
        if not stem or not lemma.endswith(final):
            continue
        if gender == "M" and (stem[-1] in "kgh") != (kind == "u"):
            continue
        options.append((probability, pattern_noun(stem, pattern)))
    if not options:
        return None
    confidence, noun = max(options, key=lambda option: option[0])
    fst = compile_grammar({lemma: noun}, True)
    forms = [{"features": slot, "word": word} for slot in SLOTS
             for word in fst.generate("+".join((lemma, "N", *slot)))]
    return dict(model=name, gender=noun.gender, kind=noun.kind, plural=noun.plural,
                confidence=confidence, forms=forms)


def predict(text):
    word = clean(text)
    grammar = Grammar()
    known = grammar.analyze(word)
    if known:
        return dict(source="dictionary", readings=known)
    possibilities = list(hypotheses(word))
    return dict(source="guess", rankings=[dict(model=name, readings=ranked(possibilities, name))
                                         for name in ("rules", *MODELS)],
                paradigms=[result for name in MODELS if (result := paradigm(word, name))])
