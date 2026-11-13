"""Classify disagreements using the stored evaluation log. No retiming required."""
import csv
import json
from collections import Counter
from .evaluate import OUT


def classify(expected, returned):
    if not returned:
        return "empty"
    if expected.isdisjoint(returned):
        return "wrong"
    if expected < returned:
        return "extra"
    if returned < expected:
        return "missing"
    return "mixed"


def audit():
    metrics = json.loads((OUT / "metrics.json").read_text())
    errors = {name: Counter() for name in ("baseline", "enhanced", "unseen")}
    with (OUT / "differences.tsv").open(encoding="utf-8") as file:
        for row in csv.DictReader(file, delimiter="\t"):
            if row["direction"] == "analyze":
                gold = set(row["expected"].split("|"))
                got = set(row["returned"].split("|")) - {"∅"}
                errors[row["group"]][classify(gold, got)] += 1
    for label, counts in errors.items():
        assert counts.total() == metrics[label]["forms"] - metrics[label]["exact"]
    return errors


if __name__ == "__main__":
    print(json.dumps(audit(), indent=2))
