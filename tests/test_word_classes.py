from morphology.cli import query
from morphology.context import tokenize
from morphology.word_classes import analyze, entries, forms, transducer


def test_every_word_class_entry_round_trips():
    fst = transducer()
    for entry in entries():
        assert entry.reading in analyze(entry.word)
        assert entry.word in fst.generate(entry.reading)


def test_articles_clitics_and_particles_keep_separate_readings():
    readings = query(["analyze", "TË"])["readings"]
    assert set(readings) == {
        "të+ARTCL+PREART", "të+PART+SBJV",
        "ti+PRON+PERS+2+SG+ACC+CLITIC", "ti+PRON+PERS+2+SG+DAT+CLITIC",
    }
    assert query(["analyze", "e bukur"])["readings"] == ["bukur+ADJ+F+SG+ART"]
    assert query(["analyze", "në   qoftë se"])["readings"] == ["në qoftë se+SCONJ"]
    assert query(["analyze", "S’"])["readings"] == ["s'+PART+NEG"]
    assert tokenize("S’e di.") == ["S’", "e", "di", "."]


def test_inflected_pronoun_and_numeral_forms():
    pronoun = forms("unë", "PRON")
    assert {form["word"] for form in pronoun} == {"unë", "më", "mua", "meje"}
    assert {form["word"] for form in forms("tre", "NUM")} == {"tre", "tri"}
