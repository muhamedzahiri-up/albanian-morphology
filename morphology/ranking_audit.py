"""Paired top-one comparison on reserved spellings, resampled by lemma."""
import json
from collections import defaultdict
from random import Random
from statistics import quantiles

from .evaluate import OUT, reference
from .guess import hypotheses
from .prediction import ranked


def paired_results(seed=2026, draws=10000):
    _, unseen = reference()
    groups = defaultdict(list)
    for word, gold in sorted(unseen.items()):
        # Each spelling must belong to exactly one resampling unit.
        lemma, = {tag.split("+")[0] for tag in gold}
        candidates = list(hypotheses(word))
        rule, neural = (ranked(candidates, name) for name in ("rules", "neural"))
        if set(rule) != set(neural):
            raise ValueError(f"Candidate sets differ for {word}")
        groups[lemma].append((bool(rule and rule[0] in gold), bool(neural and neural[0] in gold)))

    pairs = [pair for items in groups.values() for pair in items]
    blocks = [(sum(n - r for r, n in items), len(items)) for items in groups.values()]
    rng = Random(seed)
    deltas = []
    for _ in range(draws):
        changes, sizes = zip(*rng.choices(blocks, k=len(blocks)))
        deltas.append(100 * sum(changes) / sum(sizes))
    limits = quantiles(deltas, n=1000, method="inclusive")
    return dict(lemmas=len(groups), forms=len(pairs), both=pairs.count((True, True)),
                neither=pairs.count((False, False)), rules_only=pairs.count((True, False)),
                neural_only=pairs.count((False, True)),
                change_pp=100 * sum(n - r for r, n in pairs) / len(pairs),
                seed=seed, draws=draws, percentile_95_pp=[limits[24], limits[974]])


if __name__ == "__main__":
    report = json.dumps(paired_results(), indent=2)
    (OUT / "ranking-audit.json").write_text(report + "\n", encoding="utf-8")
    print(report)
