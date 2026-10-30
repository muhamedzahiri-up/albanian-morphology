from morphology.grammar import Grammar
from morphology.guess import lookup


def test_priority_and_fallback():
    grammar = Grammar()
    known = lookup(grammar, "librat")
    assert known.source == "dictionary" and len(known.readings) == 2
    unknown = lookup(grammar, "raketat")
    assert unknown.source == "guess"
    assert "raketë+N+NOM+PL+DEF" in unknown.readings
    assert "raketë+N+ACC+PL+DEF" in unknown.readings
    assert lookup(grammar, "xyz").source == "none"
    assert "raketë" not in grammar.nouns
