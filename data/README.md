# Data provenance

## Dictionary

`core.csv` contains the original 108 project nouns, selected with knowledge
of UniMorph headwords. The 32 lemmas in `unseen.txt` remain excluded.
`lexicon.csv` preserves the core and adds 9,892 entries adapted from
[UniParser Albanian](https://github.com/timarkh/uniparser-grammar-albanian/tree/28c54799162fe53a16456539411faaa0030323da)
by Maria Morozova, Alexander Rusakov and Timofey Arkhangelskiy
([MIT notice](UNIPARSER-LICENSE.txt)). To rebuild the dictionary from the
repository root, run the following commands. The importer checks both SHA-256 digests.

```sh
base=https://raw.githubusercontent.com/timarkh/uniparser-grammar-albanian/28c54799162fe53a16456539411faaa0030323da
curl -fL "$base/sqi_lexemes_N.txt" -o /tmp/sqi_lexemes_N.txt
curl -fL "$base/wordlists/wordlist.csv" -o /tmp/wordlist.csv
.venv/bin/python scripts/expand.py /tmp/sqi_lexemes_N.txt /tmp/wordlist.csv
```

The importer takes lowercase single words with supported singular and plural
paradigms and excludes the tags listed in the script. For duplicate headwords
it keeps the first eligible source entry and the first listed stem variant.
It ranks the 17,375 eligible entries with a frequency by exact headword count
in the source word list, breaking ties by spelling. This is a surface count,
so it can include other senses or parts of speech. Homonyms with different
declensions may be missing. The analyzer returns every reading in the
compiled relation. The data have not been individually verified.

The first five columns give the lemma, singular gender (M for source mf),
declension class, supplied indefinite plural and optional stem. The last
two encode the plural article and an optional separate singular nominative
stem. Core entries retain their original rules with both columns blank.
The importer assigns *vëlla* the same accusative ending as *baba*.

## UniMorph comparisons

Both `unimorph.tsv` and `additional.tsv` are adapted subsets of [UniMorph Albanian, sqi](https://github.com/unimorph/sqi/tree/63fed8fdd510d14a75d2d2dacb1c5ab1475617e7)
by the UniMorph project, distributed under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
The first extract covers core and reserved nouns. The second retains newly added nouns with exactly one row for each of the 20 core feature bundles. Original forms and tags were retained.
The three tab-separated fields are lemma, surface form and features. No gender is provided.
Reproduce from the repository root using Python and curl.

```sh
curl -fL https://raw.githubusercontent.com/unimorph/sqi/63fed8fdd510d14a75d2d2dacb1c5ab1475617e7/sqi -o /tmp/sqi
.venv/bin/python scripts/extract.py /tmp/sqi
```

The known sample covers 107 of 108 core entries. The additional entry `mik` has no reference row.
The initial comparison revealed errors in plural obliques, articles and -je endings. The
second run also used corrected dictionary plurals for copë and planet. The revised
known scores describe development data. See results/first-pass.json for the original run.
The guesser uses shared endings but never receives the 32 reserved nouns as dictionary entries.

## Adjectives

The UniParser revision and MIT notice above also cover the adapted
`adjectives.csv`. The importer reads `sqi_lexemes_A.txt`, takes one eligible
record per lowercase lemma and uses the first stem variant. It reserves
25 examples of common colors and agreement patterns and fills the remaining
places by headword frequency. Ranking is independent of the UD sample.
It assigns article classes from paradigm IDs and selected endings. This
mapping is heuristic, especially for compounds and participles.

The five columns are the unlinked lemma, class, stem and two plural
overrides. Class **a** changes the feminine plural, **e** both feminine
forms. **plain** adds *-e* to both feminine forms and *-ë* to the masculine
plural. **fixed** has one spelling. For the six **irregular** entries the
stem field stores the complete feminine singular and both plurals are
explicit. Only the positive agreement pattern in an indefinite nominative
context is modeled.

`staf.tsv` and `../results/adjective-forms.tsv` adapt
[UD Albanian-STAF](https://github.com/UniversalDependencies/UD_Albanian-STAF/tree/bb6c2086d18b0f2a4509e83bb8aa2314a11f4bc1)
by Luigi Talamo, Edita Luftiu, Nelda Kote, Rozana Rushiti and Anila Çepani.
These two files are distributed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
The extract retains split and token identifiers, lemma, body and mapped
gender and number for all ADJ tokens. Predictions use lowercase text and
omit rows lacking either feature. No full sentences are redistributed.

To rebuild from the project root, use the same word list as for the nouns.
All five inputs are checked against SHA-256 digests.

```sh
base=https://raw.githubusercontent.com/timarkh/uniparser-grammar-albanian/28c54799162fe53a16456539411faaa0030323da
ud=https://raw.githubusercontent.com/UniversalDependencies/UD_Albanian-STAF/bb6c2086d18b0f2a4509e83bb8aa2314a11f4bc1
curl -fL "$base/sqi_lexemes_A.txt" -o /tmp/sqi_lexemes_A.txt
curl -fL "$base/wordlists/wordlist.csv" -o /tmp/wordlist.csv
for split in train dev test; do
  curl -fL "$ud/sq_staf-ud-$split.conllu" -o "/tmp/staf-$split.conllu"
done
.venv/bin/python scripts/adjectives.py /tmp/sqi_lexemes_A.txt /tmp/wordlist.csv /tmp/staf-train.conllu /tmp/staf-dev.conllu /tmp/staf-test.conllu
.venv/bin/python -m morphology.evaluate_adjectives
```

## Verbs

The [UniParser Albanian](https://github.com/timarkh/uniparser-grammar-albanian/tree/28c54799162fe53a16456539411faaa0030323da)
snapshot and [MIT notice](UNIPARSER-LICENSE.txt) also apply to the stem
data adapted from `sqi_lexemes_V.txt`. The importer selects supported
lowercase active entries, skipping marked nonstandard, dialectal and middle
entries. It takes the first eligible entry and first stem variant, reserves
20 representative examples, then ranks the remainder by surface frequency.
A separate project table supplies explicit paradigms for 30 verbs.
The comparison file has no role in selecting the dictionary entries.

| File | Rows excluding any header | Fields | Bytes |
| --- | ---: | ---: | ---: |
| lexicon.csv | 10,000 | 7 | 307,884 |
| adjectives.csv | 2,000 | 5 | 43,038 |
| verbs.csv | 1,000 | 6 | 42,853 |
| verb_exceptions.tsv | 30 | 4 | 3,424 |
| verb-reference.tsv | 2,628 | 3 | 83,678 |
| compounds.csv | 937 | 4 | 25,682 |
| word-classes.tsv | 453 | 4 | 15,200 |

`verbs.csv` supplies lemma, class, present stem, alternate stem, aorist
singular stem and aorist plural stem. The class controls suffix choice.
For example, *punoj* uses *puno-* and *punua-* while *shkruaj* also
requires *shkro-*. Explicit entries refer to `verb_exceptions.tsv` by
lemma. Its three tense columns list the six persons in singular then
plural order. The active indicative is implicit in the internal notation.
The prediction logic does not consult reference data.

`verb-reference.tsv` is a selection of unchanged lemma, word and tag rows
from the same [UniMorph Albanian](https://github.com/unimorph/sqi/tree/63fed8fdd510d14a75d2d2dacb1c5ab1475617e7)
revision used for the nouns. This selection and the adapted comparison
rows in `../results/verb-errors.tsv` are distributed under
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
Only matching lemmas with supported V, IND and PRS, IPFV or PST tags are kept.
Run the following from the repository root to rebuild and score the data.

```sh
base=https://raw.githubusercontent.com/timarkh/uniparser-grammar-albanian/28c54799162fe53a16456539411faaa0030323da
curl -fL "$base/sqi_lexemes_V.txt" -o /tmp/sqi_lexemes_V.txt
curl -fL "$base/wordlists/wordlist.csv" -o /tmp/wordlist.csv
curl -fL https://raw.githubusercontent.com/unimorph/sqi/63fed8fdd510d14a75d2d2dacb1c5ab1475617e7/sqi -o /tmp/sqi
.venv/bin/python scripts/verbs.py /tmp/sqi_lexemes_V.txt /tmp/wordlist.csv /tmp/sqi
.venv/bin/python -m morphology.evaluate_verbs
```

## Compounds and supplementary word classes

The compound importer uses the same UniParser revision and MIT notice as
the noun and adjective importers. After downloading their inputs above, run

```sh
.venv/bin/python scripts/compounds.py /tmp/sqi_lexemes_N.txt /tmp/sqi_lexemes_A.txt /tmp/wordlist.csv
```

`compounds.csv` contains 937 paths for 934 distinct spellings. The component
boundaries and category rules are project annotations. `uniparser` records
a dictionary entry for the combined form. `wordlist` records a positive
frequency for *faqezi*. Novel `rule` combinations are generated on demand
and never added to that file.

`word-classes.tsv` is an edited project lexicon of 453 tagged rows across
300 lemma–category entries. It follows [Albanian UD](https://universaldependencies.org/sq/index.html)
categories with a separate ARTCL tag for articles, mapped to DET for
context scoring. It is maintained directly, as are the noun core, list
of reserved lemmas and explicit verb exceptions.

## Learned weights

`noun-logistic.json` and `noun-neural.json` encode classifiers fitted to
the project's noun dictionary with the reserved lemmas excluded.
`context-model.json` and [the test report](../results/context.json) derive
from the UD Albanian-STAF revision credited under [Adjectives](#adjectives).
The changes are token-window features, POS and noun-case labels, trained
parameters and aggregated test results. These derivatives are shared under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
See the [training commands](../results/README.md#noun-ranking).
