import csv
import io
import json

from morphology.evaluate import measure, reference, OUT
from morphology.grammar import Grammar


def test_saved_counts_match_models():
    known, unseen = reference()
    assert not known.keys() & unseen.keys()
    report = json.loads((OUT / "metrics.json").read_text())
    for group, refs in [("baseline", known), ("enhanced", known), ("unseen", unseen)]:
        model = Grammar(group != "baseline", core_only=True)
        assert measure(model, refs, group, csv.writer(io.StringIO())) == report[group]


def test_extra_readings_account_for_partial_hits():
    from morphology.audit import audit
    assert audit()["unseen"] == {"extra": 112, "wrong": 28, "empty": 26}


def test_new_nouns_against_complete_paradigms():
    from morphology.expansion import compare
    scores, differences = compare()
    assert scores == json.loads((OUT / "expansion.json").read_text())
    assert scores["rows"] == scores["tested"] * 20 == 2600
    with (OUT / "expansion-errors.tsv").open(encoding="utf-8") as source:
        assert list(csv.reader(source, delimiter="\t"))[1:] == [list(row) for row in differences]
