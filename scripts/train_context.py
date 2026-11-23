"""Train with pinned UD Albanian-STAF train and evaluate its held-out test split.

Source: https://github.com/UniversalDependencies/UD_Albanian-STAF/tree/bb6c2086d18b0f2a4509e83bb8aa2314a11f4bc1
Creators: Luigi Talamo, Edita Luftiu, Nelda Kote, Rozana Rushiti, Anila Çepani.
The derived context model and evaluation are shared under CC BY-SA 4.0
(https://creativecommons.org/licenses/by-sa/4.0/). Modifications include
token-window features, POS/case labels, weights and aggregate test metrics.
Usage from repo root: python3 scripts/train_context.py TRAIN.conllu TEST.conllu
"""
import json
import sys
from collections import Counter
from pathlib import Path

from adjectives import SPLITS
from expand import checked

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from morphology.classifier import train
from morphology.context import ContextAnalyzer, candidate_score, category, features
from morphology.lexicon import ROOT


def sentences(path, split):
    for block in checked(path, SPLITS[split]).strip().split("\n\n"):
        rows = []
        for line in block.splitlines():
            fields = line.split("\t")
            if not fields[0].isdigit():
                continue
            form, pos = fields[1], fields[3]
            tags = dict(part.split("=", 1) for part in fields[5].split("|") if "=" in part)
            case = tags.get("Case", "").upper()
            if case not in {"NOM", "ACC", "GEN", "DAT", "ABL"}:
                case = ""
            rows.append((form, pos + "/" + case if pos == "NOUN" and case else pos))
        if rows:
            yield rows


def evaluate(model, train_samples, test):
    priors = Counter(label for _, label in train_samples)
    total = sum(priors.values())
    prior = {label: count / total for label, count in priors.items()}
    analyzer = ContextAnalyzer()
    counts = Counter(tokens=0, label_correct=0, eligible=0, contextual=0, prior=0)
    for sentence in test:
        words, labels = zip(*sentence)
        for index, (word, label) in enumerate(sentence):
            probs = model.probabilities(features(words, index))
            counts["tokens"] += 1
            counts["label_correct"] += max(probs, key=probs.get) == label
            pos, _, case = label.partition("/")
            if pos not in {"NOUN", "VERB", "ADJ"} or not word.isalpha() or len(word) > 64:
                continue
            candidates = analyzer.candidates(word.lower())

            def correct(reading):
                candidate_pos, candidate_case = category(reading)
                return candidate_pos == pos and (not case or candidate_case == case)

            distinctions = {category(reading) for reading in candidates}
            if len(distinctions) <= 1 or not any(map(correct, candidates)):
                continue
            counts["eligible"] += 1
            for name, distribution in (("contextual", probs), ("prior", prior)):
                best = min(candidates, key=lambda reading: (-candidate_score(reading, distribution), reading))
                counts[name] += correct(best)
    return counts


def main(train_path, test_path):
    examples = []
    for sentence in sentences(train_path, "train"):
        words, labels = zip(*sentence)
        examples.extend((features(words, index), label) for index, label in enumerate(labels))
    model = train(examples, (24, 16), epochs=24, rate=0.017)
    model.save(ROOT / "data/context-model.json")
    counts = evaluate(model, examples, sentences(test_path, "test"))
    counts["train_tokens"] = len(examples)
    output = json.dumps(counts, indent=2)
    (ROOT / "results/context.json").write_text(output + "\n", encoding="utf-8")
    print(output)


if __name__ == "__main__":
    main(*sys.argv[1:])
