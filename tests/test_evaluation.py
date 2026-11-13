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
        model = Grammar(group != "baseline")
        assert measure(model, refs, group, csv.writer(io.StringIO())) == report[group]


def test_extra_readings_account_for_partial_hits():
    from morphology.audit import audit
    assert audit()["unseen"] == {"extra": 112, "wrong": 28, "empty": 26}
