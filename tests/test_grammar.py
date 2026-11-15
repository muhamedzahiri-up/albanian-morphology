import pytest
from morphology.grammar import Grammar
from morphology.lexicon import SLOTS


@pytest.fixture(scope="module")
def grammar():
    return Grammar()


@pytest.mark.parametrize("word,slot,expected", [
    ("vajzë", "ACC SG DEF", "vajzën"),
    ("shkollë", "GEN SG DEF", "shkollës"),
    ("mal", "DAT SG NDEF", "mali"),
    ("shtëpi", "NOM PL DEF", "shtëpitë"),
    ("qytet", "ABL PL NDEF", "qytetesh"),
    ("dritare", "GEN SG NDEF", "dritareje"),
])
def test_examples(grammar, word, slot, expected):
    assert grammar.generate(word, *slot.split()) == [expected]


def test_inventory(grammar):
    assert all(len(grammar.generate(w, *s)) == 1 for w in grammar.nouns for s in SLOTS)
    with pytest.raises(ValueError):
        grammar.generate("mal", "BAD", "PL", "DEF")


def test_two_readings(grammar):
    assert grammar.analyze(" LIBRAT ") == ["libër+N+ACC+PL+DEF", "libër+N+NOM+PL+DEF"]
    assert len(grammar.analyze("vajzave")) == 5
    assert grammar.analyze("c\u0327anta") == grammar.analyze("çanta")
    assert grammar.analyze("abcdef") == []
    for word in ("", "dy fjalë", "a"*65, "?!"):
        with pytest.raises(ValueError):
            grammar.analyze(word)


def test_all_paths_reversible(grammar):
    for lemma in grammar.nouns:
        for slot in SLOTS:
            form, = grammar.generate(lemma, *slot)
            assert "+".join((lemma, "N", *slot)) in grammar.analyze(form)


def test_stem_changes(grammar):
    baseline = Grammar(enhanced=False)
    for word, expected in [("libër", "libri"), ("motër", "motra"),
                           ("djalë", "djali"), ("numër", "numri")]:
        assert grammar.generate(word, "NOM", "SG", "DEF") == [expected]
        assert baseline.generate(word, "NOM", "SG", "DEF") != [expected]
    assert grammar.generate("djalë", "NOM", "PL", "DEF") == ["djemtë"]
    assert grammar.generate("njeri", "ABL", "PL", "NDEF") == ["njerëzish"]


@pytest.mark.parametrize("word,slot,expected", [
    ("njeri", "NOM PL DEF", "njerëzit"),
    ("kalë", "ACC PL DEF", "kuajt"),
    ("punëtor", "GEN PL DEF", "punëtorëve"),
    ("hyrje", "NOM SG DEF", "hyrja"),
    ("lëvizje", "NOM SG DEF", "lëvizja"),
])
def test_reviewed_forms(grammar, word, slot, expected):
    assert grammar.generate(word, *slot.split()) == [expected]


def test_final_digraph(grammar):
    assert grammar.generate("zog", "NOM", "PL", "DEF") == ["zogjtë"]


@pytest.mark.parametrize("lemma,slot,form", [
    ("vëlla", "ACC SG DEF", "vëllanë"),
    ("grua", "NOM PL DEF", "gratë"),
    ("grua", "DAT SG NDEF", "gruaje"),
    ("karrige", "NOM SG DEF", "karrigia"),
    ("natë", "NOM PL DEF", "netët"),
    ("natë", "GEN PL DEF", "netëve"),
    ("mësues", "NOM PL DEF", "mësuesit"),
    ("student", "NOM PL DEF", "studentët"),
    ("raketë", "ACC PL DEF", "raketat"),
])
def test_expansion(grammar, lemma, slot, form):
    assert grammar.generate(lemma, *slot.split()) == [form]
    assert "+".join([lemma, "N", *slot.split()]) in grammar.analyze(form)
