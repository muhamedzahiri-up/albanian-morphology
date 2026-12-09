# Reproducing the evaluations

From the repository root, run `.venv/bin/python -m morphology.evaluate`
to compare the two original models on the fixed 108-noun core. This rewrites
`metrics.json` and `differences.tsv`. The symbol ∅ denotes no prediction.
The lexicon count in the metadata includes the additions. Timing varies by machine.

Run `.venv/bin/python -m morphology.expansion` to evaluate generation for
the new nouns with complete reference paradigms. This rewrites
`expansion.json` and `expansion-errors.tsv`. The latter has one row per
mismatched feature bundle. Counts for both experiments are checked in
`tests/test_evaluation.py`.

## Historical first pass

With Git history available, the following commands reconstruct the
`first-pass.json` counts in a temporary directory using the Java VI
grammar and dictionary together with the Java VII evaluation script.

```sh
scratch=$(mktemp -d)
git archive 4a71fee | tar -x -C "$scratch"
git show 8f090d6:morphology/grammar.py > "$scratch/morphology/grammar.py"
git show 8f090d6:data/lexicon.csv > "$scratch/data/lexicon.csv"
python_path="$PWD/.venv/bin/python"
(cd "$scratch" && "$python_path" -m morphology.evaluate)
```

## Adjective agreement

Run `.venv/bin/python -m morphology.evaluate_adjectives` to regenerate
`adjectives.json` and `adjective-forms.tsv`. In the latter, a blank generated
body means the lemma was absent. A hit requires the annotated lemma, gender
and number in the analysis set. Each row corresponds to one eligible token.
See [the corpus attribution and license](../data/README.md#adjectives).

## Verbs and runtime

Run `.venv/bin/python -m morphology.evaluate_verbs` to reproduce `verbs.json`
and `verb-errors.tsv`. The generation denominator is feature rows. Analysis
counts distinct word forms and compares sets of verb readings only. A blank
returned field means the verb transducer had no match. The selected reference
rows and error file are attributed in [data notes](../data/README.md#verbs).

Run `.venv/bin/python -m morphology.benchmark` to refresh `cli-timing.json`.
This times 45 separate processes. The original `metrics.json` timing only
measures a precompiled noun transducer. Both measurements vary by machine.

## Noun ranking

From the repository root, use the Python environment described in the
[setup instructions](../README.md#first-run). To recompute just the paired
audit using the saved weights, run the second command alone.

```sh
.venv/bin/python -m morphology.train_nouns
.venv/bin/python -m morphology.ranking_audit
```

Training replaces both noun model JSON files and `noun-ranking.json`.
The logistic and neural models use 18 and 22 epochs respectively, with
seed 154. The six templates supply identical candidates for each ranking.
`mean_us` measures scoring and ordering per spelling and varies by run.
`ranking-audit.json` records the paired top-one outcomes. Each draw samples
32 reference lemmas with replacement and includes every spelling of each
sampled lemma. For 10,000 draws with seed 2026 the reported interval uses
the 2.5th and 97.5th percentiles of the neural minus rule difference in
percentage points. Training is held fixed. The script rejects spellings
that would belong to more than one resampling group.

## Sentence model

The two source files below are needed only for retraining and evaluation.
The application already includes the weights and the test report. Run from
the repository root. This replaces `data/context-model.json` and `results/context.json`.

```sh
ud=https://raw.githubusercontent.com/UniversalDependencies/UD_Albanian-STAF/bb6c2086d18b0f2a4509e83bb8aa2314a11f4bc1
curl -fL "$ud/sq_staf-ud-train.conllu" -o /tmp/staf-train.conllu
curl -fL "$ud/sq_staf-ud-test.conllu" -o /tmp/staf-test.conllu
.venv/bin/python scripts/train_context.py /tmp/staf-train.conllu /tmp/staf-test.conllu
```

The script checks both hashes, fits a 24/16-unit network for 24 epochs
on 2,879 train tokens, and uses the corpus tokenization for 372 test tokens.
Only 148 meet the conditional choice criterion. A compatible analysis and
at least two distinguishable categories or noun cases must be present.
The adjective analysis pools all splits separately and supplies no training
examples to this model. See [attribution and license](../data/README.md#learned-weights).
