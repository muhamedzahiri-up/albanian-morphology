import csv
import json

import pytest

from morphology.adjectives import AdjectiveGrammar, SLOTS
from morphology.cli import query
from morphology.evaluate_adjectives import evaluate
from morphology.lexicon import ROOT


@pytest.fixture(scope="module")
def model():
    return AdjectiveGrammar()


@pytest.mark.parametrize("lemma, forms", [
    ("bukur", ["i bukur", "e bukur", "të bukur", "të bukura"]),
    ("mirë", ["i mirë", "e mirë", "të mirë", "të mira"]),
    ("kuq", ["i kuq", "e kuqe", "të kuq", "të kuqe"]),
    ("madh", ["i madh", "e madhe", "të mëdhenj", "të mëdha"]),
    ("ri", ["i ri", "e re", "të rinj", "të reja"]),
    ("vogël", ["i vogël", "e vogël", "të vegjël", "të vogla"]),
    ("zi", ["i zi", "e zezë", "të zinj", "të zeza"]),
    ("keq", ["i keq", "e keqe", "të këqij", "të këqija"]),
    ("shqiptar", ["shqiptar", "shqiptare", "shqiptarë", "shqiptare"]),
    ("blu", ["blu"] * 4),
])
def test_agreement(model, lemma, forms):
    assert [model.generate(lemma, *slot)[0] for slot in SLOTS] == forms


def test_every_adjective_path(model):
    assert len(model.entries) == 2000
    for adj in model.entries.values():
        for slot in SLOTS:
            form, = model.generate(adj.lemma, *slot)
            expected = "+".join((adj.lemma, "ADJ", *slot, adj.article))
            assert expected in model.analyze(form)
            assert expected in model.analyze(form.split()[-1])


def test_linker_filter_and_normalization(model):
    assert len(model.analyze("bukur")) == 3
    assert model.analyze("  TE\u0308   BUKURA ") == ["bukur+ADJ+F+PL+ART"]
    assert model.analyze("e madh") == []
    assert model.analyze("i shqiptar") == []
    assert model.analyze("e re") == ["ri+ADJ+F+SG+ART"]
    assert len(model.analyze("shqiptare")) == 2
    with pytest.raises(ValueError):
        model.generate("madh", "X", "SG")
    for bad in ["", "me bukur", "i bukur sot", "i 23", "i " + "a"*65]:
        with pytest.raises(ValueError):
            model.analyze(bad)


def test_part_of_speech_and_fallback():
    readings = query(["analyze", "shqiptar"])["readings"]
    assert "shqiptar+ADJ+M+SG+PLAIN" in readings
    assert "shqiptar+N+NOM+SG+NDEF" in readings
    assert query(["analyze", "gropat"])["source"] == "guess"
    assert query(["analyze", "i shqiptar"])["source"] == "none"
    assert query(["analyze", "të bukura"])["readings"] == ["bukur+ADJ+F+PL+ART"]
    assert len(query(["generate-adjective", "i bukur"])["forms"]) == 4
    assert query(["generate-adjective", "xyz"])["forms"] == []
    assert len(query(["generate", "shqiptar"])["forms"]) == 20


def test_staf():
    scores, rows = evaluate()
    assert scores == json.loads((ROOT / "results/adjectives.json").read_text())
    assert scores["eligible"] == len(rows) == 160
    with (ROOT / "results/adjective-forms.tsv").open(encoding="utf-8") as source:
        assert list(csv.reader(source, delimiter="\t"))[1:] == [list(map(str, r)) for r in rows]
