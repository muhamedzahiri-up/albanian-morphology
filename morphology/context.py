"""Rank finite-state readings in sentence context with a two-layer classifier."""
import re
from functools import cache
from unicodedata import normalize

from .adjectives import AdjectiveGrammar
from .classifier import Classifier
from .grammar import Grammar
from .lexicon import ROOT
from .verbs import VerbGrammar
from . import word_classes

POS = {"N": "NOUN", "ADJ": "ADJ", "V": "VERB", **word_classes.CONTEXT_POS}
TOKEN = re.compile(r"[sStT]['’ʼ]|[^\W\d_]+|\d+|[^\w\s]", re.UNICODE)


def tokenize(sentence):
    return TOKEN.findall(normalize("NFC", sentence))


def features(words, index):
    properties = []
    for offset in (-2, -1, 0, 1, 2):
        position = index + offset
        if position < 0 or position >= len(words):
            properties.append(f"{offset}:boundary")
            continue
        word = words[position].lower()
        properties.append(f"{offset}:word:{word}")
        if word.isalpha():
            properties.extend(f"{offset}:end:{word[-size:]}" for size in range(1, min(3, len(word)) + 1))
    return properties


@cache
def classifier():
    return Classifier.load(ROOT / "data/context-model.json")


def category(reading):
    _, pos, *features = reading.split("+")
    return POS[pos], features[0] if pos == "N" else None


def candidate_score(reading, probabilities):
    pos, case = category(reading)
    pos_score = sum(value for label, value in probabilities.items() if label.split("/")[0] == pos)
    return pos_score if case is None else 0.45 * pos_score + 0.55 * probabilities.get(pos + "/" + case, 0)


class ContextAnalyzer:
    def __init__(self):
        self.nouns = Grammar()
        self.adjectives = AdjectiveGrammar()
        self.verbs = VerbGrammar()

    def candidates(self, word):
        extra = word_classes.analyze(word)
        if not word.isalpha():
            return extra
        return self.nouns.analyze(word) + self.adjectives.analyze(word) + self.verbs.analyze(word) + extra

    def sentence(self, sentence):
        words = tokenize(sentence)
        if not words or len(words) > 80 or len(sentence) > 1024:
            raise ValueError("Enter up to 80 tokens and 1024 characters")
        rows = []
        for index, word in enumerate(words):
            readings = []
            preferred = []
            if len(word) <= 64 and (word.isalpha() or word_classes.normalize_form(word) in {"s'", "t'"}):
                scores = classifier().probabilities(features(words, index))
                candidates = {reading: candidate_score(reading, scores)
                              for reading in self.candidates(word.lower())}
                readings = sorted(candidates, key=lambda reading: (-candidates[reading], reading))
                if readings:
                    preferred = [reading for reading in readings if candidates[reading] == candidates[readings[0]]]
            rows.append(dict(token=index, word=word, readings=readings, preferred=preferred))
        return rows
