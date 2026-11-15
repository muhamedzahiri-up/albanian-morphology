"""Evaluate agreement bodies independently of the syntactic linking article."""
import csv
import json

from .adjectives import AdjectiveGrammar, SLOTS
from .lexicon import ROOT


def evaluate():
    model = AdjectiveGrammar()
    rows = []
    with (ROOT / "data/staf.tsv").open(encoding="utf-8") as source:
        for token in csv.DictReader(source, delimiter="\t"):
            lemma = token["lemma"].lower()
            slot = token["gender"], token["number"]
            if slot not in SLOTS:
                continue
            word = token["word"].lower()
            predicted = ""
            hit = False
            if lemma in model.entries:
                form, = model.generate(lemma, *slot)
                predicted = form.split()[-1]
                tag = "+".join((lemma, "ADJ", *slot, model.entries[lemma].article))
                hit = tag in model.analyze(word)
            rows.append([token["split"], token["sentence"], token["token"], lemma,
                         *slot, word, predicted, int(hit)])
        total = len(rows)
    scores = dict(lemmas=len(model.entries),
                  articulated=sum(a.article == "ART" for a in model.entries.values()),
                  eligible=total, covered=sum(bool(r[-2]) for r in rows),
                  correct=sum(r[-2] == r[-3] for r in rows), hits=sum(r[-1] for r in rows))
    return scores, rows


if __name__ == "__main__":
    scores, rows = evaluate()
    out = ROOT / "results"
    with (out / "adjective-forms.tsv").open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, delimiter="\t", lineterminator="\n")
        writer.writerow(["split", "sentence", "token", "lemma", "gender", "number",
                         "reference", "generated_body", "analysis_hit"])
        writer.writerows(rows)
    text = json.dumps(scores, indent=2)
    (out / "adjectives.json").write_text(text+"\n", encoding="utf-8")
    print(text)
