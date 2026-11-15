"""Compare verb generation and all verb readings with the UniMorph overlap."""
import csv
import json
from collections import defaultdict

from .lexicon import ROOT
from .verbs import VerbGrammar, TENSES


def evaluate():
    model = VerbGrammar()
    gold = defaultdict(set)
    errors = []
    counts = {tense: {"rows": 0, "correct": 0} for tense in TENSES}
    lemmas, mismatches = set(), set()
    with (ROOT / "data/verb-reference.tsv").open(encoding="utf-8") as source:
        for lemma, word, tags in csv.reader(source, delimiter="\t"):
            pos, person, number, mood, tense = tags.split(";")
            if pos != "V" or mood != "IND" or lemma not in model.entries:
                raise ValueError(f"Invalid reference for {lemma}")
            lemmas.add(lemma)
            reading = "+".join((lemma, "V", person, number, tense))
            gold[word].add(reading)
            generated, = model.generate(lemma, person, number, tense)
            counts[tense]["rows"] += 1
            counts[tense]["correct"] += generated == word
            if generated != word:
                errors.append(("generate", reading, word, generated))
                mismatches.add(lemma)
    hits = exact = 0
    for word, expected in sorted(gold.items()):
        predicted = set(model.analyze(word))
        hits += bool(expected & predicted)
        exact += expected == predicted
        if predicted != expected:
            errors.append(("analyze", word, "|".join(sorted(expected)), "|".join(sorted(predicted))))
    return dict(lemmas=len(model.entries), tested=len(lemmas), matching_lemmas=len(lemmas-mismatches),
                rows=sum(r["rows"] for r in counts.values()), correct=sum(r["correct"] for r in counts.values()),
                forms=len(gold), hits=hits, exact=exact, tenses=counts), errors


if __name__ == "__main__":
    scores, errors = evaluate()
    out = ROOT / "results"
    with (out / "verb-errors.tsv").open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, delimiter="\t", lineterminator="\n")
        writer.writerow(["direction", "input", "expected", "returned"])
        writer.writerows(errors)
    text = json.dumps(scores, indent=2)
    (out / "verbs.json").write_text(text+"\n", encoding="utf-8")
    print(text)
