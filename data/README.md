# Data provenance

`lexicon.csv` is a project lexicon. Each row identifies a citation form, singular gender,
inflection class, indefinite plural and optional singular stem. These are dictionary inputs.
The plural is supplied, so this experiment does not predict it from spelling alone.
The lemma inventory was selected with knowledge of UniMorph's headword list.
`unseen.txt` lists nouns reserved from the dictionary for testing the fallback.

`unimorph.tsv` is an adapted subset of [UniMorph Albanian, sqi](https://github.com/unimorph/sqi/tree/63fed8fdd510d14a75d2d2dacb1c5ab1475617e7)
by the UniMorph project, distributed under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
Only noun rows for project and reserved lemmas were kept. Original forms and tags were retained.
The three tab-separated fields are lemma, surface form and features. No gender is provided.
Reproduce from the repository root using Python and curl.

```sh
curl -fL https://raw.githubusercontent.com/unimorph/sqi/63fed8fdd510d14a75d2d2dacb1c5ab1475617e7/sqi -o /tmp/sqi
python3 scripts/extract.py /tmp/sqi
```
