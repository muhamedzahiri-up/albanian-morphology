"""Compile noun stems and shared case endings as a PyFoma right-linear grammar."""
from collections import defaultdict
from unicodedata import normalize
from pyfoma import FST

from .lexicon import SLOTS, read_lexicon


def singular(noun, enhanced):
    word = noun.lemma
    if noun.kind in ("i", "u"):
        base = (noun.stem or word) if enhanced else word
        article = noun.kind
        return word, base + article, base + article + "n", base + article, base + article + "t"
    if noun.kind == "a":
        base = word[:-1]
        return word, base+"a", base+"ën", base+"e", base+"ës"
    if noun.kind == "e":
        return word, word[:-1]+("a" if word.endswith("je") else "ja"), word+"n", word+"je", word+"s"
    if noun.kind == "ia":
        return word, word+"a", word+"në", word+"e", word+"së"
    if enhanced and noun.kind == "r":
        base = noun.stem
        return word, base+"a", base+"ën", base+"e", base+"ës"
    # A productive default for feminine consonant-final citation forms.
    return word, word+"a", word+"ën", word+"e", word+"ës"


def plural_parts(noun, enhanced):
    base = noun.plural
    article = "t" if base.endswith(("a", "e", "ë")) else "të"
    if base.endswith("j") and not base.endswith("gj"):
        article = "t"
    elif noun.lemma in {"mbret", "njeri"}:
        article = "it"
    oblique = base + "ve"
    ablative = base + "sh"
    # After a consonant, some plural stems need a linking vowel.
    if enhanced and noun.lemma == "njeri":
        ablative = "njerëzish"
    return base, base+article, oblique, ablative


def realize(noun, case, number, definiteness, enhanced=True):
    definite = definiteness == "DEF"
    if number == "SG":
        bare, nom, acc, oblique, marked = singular(noun, enhanced)
        if case == "NOM":
            return nom if definite else bare
        if case == "ACC":
            return acc if definite else bare
        return marked if definite else oblique
    bare, marked, oblique, ablative = plural_parts(noun, enhanced)
    if case in ("NOM", "ACC"):
        return marked if definite else bare
    return ablative if case == "ABL" and not definite else oblique


def compile_grammar(nouns, enhanced):
    # Factor out the common surface prefix. Nouns with identical sets of
    # residual endings share a continuation state, including zero endings.
    grammar = defaultdict(list)
    endings = {}
    for noun in nouns.values():
        forms = [realize(noun, *slot, enhanced=enhanced) for slot in SLOTS]
        stem = ""
        for column in zip(*forms):
            if len(set(column)) != 1:
                break
            stem += column[0]
        key = tuple(form[len(stem):] for form in forms)
        if key not in endings:
            name = f"C{len(endings)}"
            endings[key] = name
            grammar[name] = [(("+"+"+".join(slot), suffix), "#")
                             for slot, suffix in zip(SLOTS, key)]
        grammar["Root"].append(((noun.lemma+"+N", stem), endings[key]))
    return FST.rlg(dict(grammar), "Root").determinize().minimize()


class Grammar:
    def __init__(self, enhanced=True):
        self.nouns = read_lexicon()
        self.fst = compile_grammar(self.nouns, enhanced)

    def generate(self, lemma, case, number, definiteness):
        lemma = clean(lemma)
        slot = (case, number, definiteness)
        if slot not in SLOTS:
            raise ValueError("Unsupported noun features")
        return sorted(set(self.fst.generate("+".join((lemma, "N", *slot)))))

    def analyze(self, word):
        return sorted(set(self.fst.analyze(clean(word))))


def clean(text):
    word = normalize("NFC", text.strip().lower())
    if not word.isalpha() or len(word) > 64:
        raise ValueError("Expected a single word of up to 64 letters")
    return word
