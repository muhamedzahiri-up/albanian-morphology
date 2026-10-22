"""Compile noun stems and shared case endings as a PyFoma right-linear grammar."""
from collections import defaultdict
from pyfoma import FST

from .lexicon import SLOTS, read_lexicon


def singular(noun):
    word = noun.lemma
    if noun.kind in ("i", "u"):
        base = word
        article = noun.kind
        return word, base + article, base + article + "n", base + article, base + article + "t"
    if noun.kind == "a":
        base = word[:-1]
        return word, base+"a", base+"ën", base+"e", base+"ës"
    if noun.kind == "e":
        return word, word[:-1]+"ja", word+"n", word+"je", word+"s"
    if noun.kind == "ia":
        return word, word+"a", word+"në", word+"e", word+"së"
    # A productive default for feminine consonant-final citation forms.
    return word, word+"a", word+"ën", word+"e", word+"ës"


def plural_parts(noun):
    base = noun.plural
    article = "t" if base.endswith(("a", "e", "ë")) else "të"
    return base, base+article, base.removesuffix("ë")+"ve", base+"sh"


def realize(noun, case, number, definiteness):
    definite = definiteness == "DEF"
    if number == "SG":
        bare, nom, acc, oblique, marked = singular(noun)
        if case == "NOM":
            return nom if definite else bare
        if case == "ACC":
            return acc if definite else bare
        return marked if definite else oblique
    bare, marked, oblique, ablative = plural_parts(noun)
    if case in ("NOM", "ACC"):
        return marked if definite else bare
    return ablative if case == "ABL" and not definite else oblique


def compile_grammar(nouns):
    # Factor out the common surface prefix. Nouns with identical sets of
    # residual endings share a continuation state, including zero endings.
    from os.path import commonprefix
    grammar = defaultdict(list)
    endings = {}
    for noun in nouns.values():
        forms = [realize(noun, *slot) for slot in SLOTS]
        stem = commonprefix(forms)
        key = tuple(form[len(stem):] for form in forms)
        if key not in endings:
            name = f"C{len(endings)}"
            endings[key] = name
            grammar[name] = [(("+"+"+".join(slot), suffix), "#")
                             for slot, suffix in zip(SLOTS, key)]
        grammar["Root"].append(((noun.lemma+"+N", stem), endings[key]))
    return FST.rlg(dict(grammar), "Root").determinize().minimize()


class Grammar:
    def __init__(self):
        self.nouns = read_lexicon()
        self.fst = compile_grammar(self.nouns)

    def generate(self, lemma, case, number, definiteness):
        slot = (case, number, definiteness)
        if slot not in SLOTS:
            raise ValueError("Unsupported noun features")
        return sorted(set(self.fst.generate("+".join((lemma, "N", *slot)))))
