import csv
import json

import pytest

from morphology.cli import query
from morphology.evaluate_verbs import evaluate
from morphology.lexicon import ROOT
from morphology.verbs import VerbGrammar, SLOTS


@pytest.fixture(scope="module")
def model():
    return VerbGrammar()


@pytest.mark.parametrize("lemma,features,word", [
    ("punoj", "2 SG PRS", "punon"),
    ("punoj", "3 SG IPFV", "punonte"),
    ("punoj", "1 PL PST", "punuam"),
    ("lexoj", "1 SG PST", "lexova"),
    ("flas", "2 PL PRS", "flisni"),
    ("flas", "1 SG IPFV", "flisja"),
    ("shkruaj", "3 SG PST", "shkroi"),
    ("vesh", "2 PL PRS", "vishni"),
    ("jam", "3 SG PRS", "është"),
    ("kam", "2 SG IPFV", "kishe"),
    ("vij", "1 SG PST", "erdha"),
    ("bëj", "3 PL PST", "bënë"),
    ("kthej", "1 PL PST", "kthyem"),
    ("heq", "3 SG PST", "hoqi"),
    ("mbaj", "1 PL PST", "mbajtëm"),
    ("jap", "3 PL PST", "dhanë"),
])
def test_conjugation(model, lemma, features, word):
    assert model.generate(lemma, *features.split()) == [word]


def test_all_verb_paths(model):
    assert len(model.entries) == 1000
    assert len(SLOTS) == 18
    for entry in model.entries.values():
        assert entry.forms()[0] == entry.lemma
        for slot in SLOTS:
            word, = model.generate(entry.lemma, *slot)
            assert word.isalpha()
            assert "+".join((entry.lemma, "V", *slot)) in model.analyze(word)


def test_ambiguity_and_input(model):
    assert model.analyze(" PUNON ") == ["punoj+V+2+SG+PRS", "punoj+V+3+SG+PRS"]
    assert {"vij+V+1+SG+IPFV", "vë+V+1+SG+IPFV"} <= set(model.analyze("vija"))
    assert model.analyze("E\u0308SHTE\u0308") == ["jam+V+3+SG+PRS"]
    assert model.generate("xyz", "1", "PL", "PRS") == []
    with pytest.raises(ValueError):
        model.generate("punoj", "1", "PL", "FUT")
    with pytest.raises(ValueError):
        model.analyze("kam punuar")


def test_cli():
    assert len(query(["generate-verb", "punoj"])["forms"]) == 18
    assert query(["generate-verb", "xyz"]) == {"source": "none", "forms": []}
    result = query(["analyze", "vesh"])
    assert result["source"] == "dictionary"
    assert {"vesh+V+1+SG+PRS", "vesh+N+NOM+SG+NDEF"} <= set(result["readings"])
    assert query(["analyze", "erdha"])["source"] == "dictionary"
    assert query(["analyze", "e punoj"])["source"] == "none"


def test_reference():
    stats, errors = evaluate()
    assert stats == json.loads((ROOT / "results/verbs.json").read_text())
    assert stats["rows"] == stats["tested"] * len(SLOTS) == 2628
    with (ROOT / "results/verb-errors.tsv").open(encoding="utf-8") as source:
        assert list(csv.reader(source, delimiter="\t"))[1:] == [list(r) for r in errors]


def test_reserved_spellings_across_categories(model):
    from morphology.adjectives import read_adjectives
    from morphology.evaluate import reference
    from morphology.grammar import plural_parts, singular
    from morphology.lexicon import read_lexicon

    reserved = set(reference()[1])
    noun = reserved & {s for n in read_lexicon().values()
                       for s in singular(n, True) + plural_parts(n, True)}
    adjective = reserved & {s for a in read_adjectives().values() for s in a.forms()}
    verb = reserved & {s for v in model.entries.values() for s in v.forms()}
    assert (len(noun), len(adjective), len(verb), len(noun | adjective | verb)) == (4, 0, 9, 12)
    assert noun & verb == {"qafe"}
    assert "derdh+V+1+SG+IPFV" in query(["analyze", "derdhja"])["readings"]
