"""Train the two classifiers and compare rankings on the existing UniMorph holdout."""
import json
from time import perf_counter_ns

from .classifier import train
from .evaluate import reference
from .guess import PATTERNS, hypotheses
from .lexicon import ROOT, read_lexicon
from .prediction import MODELS, matches_pattern, model, ranked, spelling


def evaluate(name, cases):
    hits = top_one = top_three = 0
    reciprocal = 0.0
    if name in MODELS:
        model(name)
    start = perf_counter_ns()
    for gold, candidates in cases:
        readings = ranked(candidates, name)
        rank = next((i for i, reading in enumerate(readings, 1) if reading in gold), None)
        if rank is not None:
            hits += 1
            top_one += rank == 1
            top_three += rank <= 3
            reciprocal += 1 / rank
    elapsed = perf_counter_ns() - start
    return dict(model=name, forms=len(cases), hits=hits, top_one=top_one, top_three=top_three,
                mrr=reciprocal / len(cases), mean_us=elapsed / len(cases) / 1000)


def main():
    _, unseen = reference()
    withheld = {tag.split("+")[0] for readings in unseen.values() for tag in readings}
    examples = [(spelling(noun.lemma), str(class_id)) for noun in read_lexicon().values()
                if noun.lemma not in withheld for class_id, pattern in enumerate(PATTERNS)
                if matches_pattern(noun, pattern)]
    for name, layers, epochs in [("logistic", (), 18), ("neural", (18,), 22)]:
        train(examples, layers, epochs=epochs).save(ROOT / "data" / f"noun-{name}.json")
    cases = [(gold, list(hypotheses(word))) for word, gold in sorted(unseen.items())]
    trained = sum(any(matches_pattern(noun, pattern) for pattern in PATTERNS)
                  for noun in read_lexicon().values() if noun.lemma not in withheld)
    report = dict(train_lemmas=trained, unseen_lemmas=len(withheld),
                  scores=[evaluate(name, cases) for name in ("rules", "logistic", "neural")])
    output = json.dumps(report, indent=2)
    (ROOT / "results/noun-ranking.json").write_text(output + "\n", encoding="utf-8")
    print(output)


if __name__ == "__main__":
    main()
