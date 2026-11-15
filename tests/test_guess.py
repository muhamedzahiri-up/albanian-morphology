from morphology.grammar import Grammar
from morphology.guess import lookup


def test_priority_and_fallback():
    grammar = Grammar()
    known = lookup(grammar, "librat")
    assert known.source == "dictionary" and len(known.readings) == 2
    unknown = lookup(grammar, "gropat")
    assert unknown.source == "guess"
    assert "gropë+N+NOM+PL+DEF" in unknown.readings
    assert "gropë+N+ACC+PL+DEF" in unknown.readings
    assert lookup(grammar, "xyz").source == "none"
    assert "gropë" not in grammar.nouns
