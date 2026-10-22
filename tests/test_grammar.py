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
