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


def test_paired_audit_reproduces_both_top_one_counts():
    from morphology.ranking_audit import paired_results

    audit = paired_results()
    assert audit == json.loads((OUT / "ranking-audit.json").read_text())
    report = json.loads((OUT / "noun-ranking.json").read_text())
    scores = {row["model"]: row for row in report["scores"]}
    assert audit["lemmas"] == report["unseen_lemmas"]
    assert audit["forms"] == sum(audit[key] for key in ("both", "neither", "rules_only", "neural_only"))
    for model in ("rules", "neural"):
        assert audit["both"] + audit[model + "_only"] == scores[model]["top_one"]
