# Reproducing the first pass

The original scores in first-pass.json used the grammar and lexicon from Java VI.
To rerun, copy this directory's parent project to a scratch directory, replace
morphology/grammar.py and data/lexicon.csv there with their Java VI versions, then
run the current evaluation module. The timing will vary. The file differences.tsv
describes the current run only. The symbol ∅ denotes no prediction.
