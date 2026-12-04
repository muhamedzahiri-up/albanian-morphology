import csv

import pytest

from morphology.cli import query
from morphology.compounds import compose, decompose, inventory
from morphology.lexicon import ROOT


@pytest.mark.parametrize("left,right,category", [
    ("faqe", "zi", "ADJ"), ("zemër", "mirë", "ADJ"), ("fjalë", "madh", "ADJ"),
    ("sy", "kaltër", "ADJ"), ("flokë", "zi", "ADJ"), ("kokë", "fortë", "ADJ"),
    ("hekur", "udhë", "N"), ("krye", "qytet", "N"),
])
def test_known(left, right, category):
    item, = compose(left, right)
    assert (item.word, item.category) == (left + right, category)
    assert decompose(item.word) == [item]


def test_every_attested_path_is_reversible():
    with (ROOT / "data/compounds.csv").open(encoding="utf-8") as source:
        records = list(csv.DictReader(source))
    assert len(records) == len(inventory()[0])
    assert 500 <= len(inventory()[1]) <= 1000
    for row in records:
        left, right = row["left"], row["right"]
        matches = compose(left, right)
        assert any(m.category == row["category"] and m.evidence == row["evidence"] for m in matches)
        assert set(matches) <= set(decompose(left + right, known_only=True))


def test_multiple_category_paths_are_preserved():
    analyses = decompose("punëdhënës")
    assert {m.category for m in analyses} == {"N", "ADJ"}
    assert analyses == compose("punë", "dhënës")


def test_novel_words_do_not_become_lexical_entries():
    result = query(["compose", "robot", "zemër"])
    assert result["source"] == "proposed"
    assert result["compounds"][0]["word"] == "robotzemër"
    assert query(["decompose", "robotzemër"]) == result
    assert decompose("robotzemër", known_only=True) == []
    assert not query(["analyze", "robotzemër"]).get("compounds")


def test_cli_normalizes_and_rejects_bad_input():
    assert query(["compose", " FAQE + i ZI "]) == query(["decompose", "faqezi"])
    assert compose("zeme\u0308r", "mire\u0308") == decompose("ZEMËRMIRË")
    assert query(["compose", "xyz", "zi"])["source"] == "unsupported"
    assert query(["decompose", "xyz"])["source"] == "unsupported"
    assert not compose("faqe", "faqe")
    assert not compose("hekur", "i udhë")
    for args in [["compose", "a+b+c"], ["compose", "faqe+"], ["compose", "a"*64, "zi"],
                 ["decompose", "dy fjalë"], ["decompose", "?"], ["compose", "a", "b", "c"]]:
        with pytest.raises(ValueError):
            query(args)


def test_analyzer_prefers_known_compounds_and_keeps_other_readings():
    result = query(["analyze", "faqezi"])
    assert result["source"] == "dictionary" and result["readings"] == []
    assert result["compounds"][0]["category"] == "ADJ"
    assert "hekurudhë+N+NOM+SG+NDEF" in query(["analyze", "hekurudhë"])["readings"]
    assert query(["analyze", "gropat"])["source"] == "guess"


def test_keyboard_without_diacritics_preserves_exact_entries_and_ambiguity():
    from morphology.compounds import restore_spelling

    assert compose("toke", "bardhe") == compose("tokë", "bardhë")
    assert compose("toke", "bardhe")[0].word == "tokëbardhë"
    assert decompose("zemermire") == decompose("zemërmirë")
    assert restore_spelling("te", {"te", "të"}) == "te"
    assert restore_spelling("ce", {"çe", "cë"}) == "ce"
