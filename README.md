# Finite-State Morphological Analyzer and Generator for Albanian

**Trajta** is a bilingual macOS application for exploring Albanian nouns.
Enter `librat` to see two readings of *libër*. Both are definite plurals.
One is nominative and the other accusative. Choose **Inflect** to see the
paradigm, then select a form to look it up again.

| Course information | Details |
| --- | --- |
| Student and sole author | Muhamed Zahiri |
| University | University of Prishtina “Hasan Prishtina”, Prishtina, Kosovo |
| Faculty | Faculty of Electrical and Computer Engineering |
| Program | MSc in Computer and Software Engineering, semester III |
| Course | Natural Language Processing (NLP), 2026/2027 |
| Professor | Prof. Asst. Dr. Mërgim H. Hoti |
| Teaching assistant | Asst. Blend Berisha, MSc |

## Run the project

The engine uses Python. The graphical application requires macOS 15 or later
and a Swift 6.2 or newer toolchain with the macOS SDK. The recorded run used
Python 3.15.2, PyFoma 1.1.1 and Swift 6.4.2 on an Apple silicon Mac.
Run these commands at the repository root. The first installation needs
internet access. All noun queries and evaluation runs then work offline.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m pytest -q
swift test
./scripts/build-app.sh
open Trajta.app
```

Keep the locally signed app beside `Package.swift`, the Python package and
`.venv`. It uses that environment at runtime. If you move the checkout,
recreate the virtual environment at its new location. An engine error
indicates a setup or execution problem. A valid query with no candidate is
reported separately. Test the engine directly with these commands.

```sh
.venv/bin/python -m morphology.cli analyze librat
.venv/bin/python -m morphology.cli generate libër
.venv/bin/python -m morphology.cli analyze raketat
.venv/bin/python -m morphology.cli summary
```

The first request returns the following JSON, formatted here for readability.

```json
{
  "source": "dictionary",
  "readings": ["libër+N+ACC+PL+DEF", "libër+N+NOM+PL+DEF"]
}
```

## Demonstration

1. Choose **Shqip** or **English**. Switching languages preserves the query.
2. In **Analyzer**, try `librat`, `djemtë` and `vajzave`. The last form has five readings.
3. Select **Inflect**, switch between singular and plural, and click a form in either definiteness column.
4. Open **Lexicon** to search by lemma. Try `motër` and inspect the plural.
5. Try `raketat` for an explicit guess and `xyz` for no match. Input must be a single word of up to 64 letters.
6. In **Evaluation**, switch between analysis and generation. The chart uses the saved run in `results/metrics.json`. Reopen the app after rerunning evaluation.

## How the system works

The [lexicon](data/lexicon.csv) holds 108 entries. Its five fields are
lemma, singular gender, inflection class, supplied indefinite plural and
optional singular stem. Entries use the masculine classes i and u or the
feminine classes a, e, ia and r. The last class handles alternations such
as *motër* to *motr-*. Singular gender is metadata. The system does not
model adjective agreement, separate genitive articles or sentence context.

[The grammar](morphology/grammar.py) combines five cases (NOM, ACC, GEN,
DAT, ABL), two numbers (SG, PL) and two definiteness values (NDEF, DEF).
The compiler enumerates the 20 slots from class rules, finds each paradigm's
common string prefix and shares continuation states across identical suffix
lists. PyFoma compiles the resulting right-linear grammar into one transducer.
Generation runs from a tagged lemma to its spelling. Analysis traverses the
same relation in reverse and keeps all distinct paths. Internal round trips
test consistency across 2,160 slots. They cannot establish linguistic accuracy.

[The guesser](morphology/guess.py) runs only on a dictionary miss. Six
productive templates strip overt endings and propose candidate lemmas.
The residual stem needs a vowel and at least two letters. A final-letter
filter constrains masculine hypotheses. Guesses have no calibrated confidence.
Avoid using them as verified dictionary entries.

[The Swift bridge](Sources/Trajta/Engine.swift) uses an actor to run a local
Python process off the UI thread. The app passes arguments directly and
decodes UTF-8 JSON from standard output. Queries start fresh processes,
which simplifies setup and isolates failures but adds startup overhead.

## Data and reproducibility

The [data notes](data/README.md) give attribution, licensing, a pinned
revision and extraction commands. The 2,780 tab-separated rows cover 139
lemmas. Each row contains a lemma, word form and a tag bundle. The known
partition includes 107 dictionary nouns. *Mik* has no corresponding reference
entry. All forms of another 32 nouns were reserved for the fallback.
No reserved spelling has a dictionary path. The selection is small and
nonrandom. Neither set estimates coverage on unrestricted text.

```sh
.venv/bin/python -m morphology.evaluate
.venv/bin/python -m morphology.audit
.venv/bin/python -m pytest -q
```

Evaluation rewrites [counts and timing](results/metrics.json) and
[all disagreements](results/differences.tsv). Timing varies by machine.
The audit classifies failures into missing, extra, disjoint, mixed or empty
sets. Tests recompute the scores and compare them with the saved run.

### Known nouns

| Measure | Baseline | Extended |
| --- | ---: | ---: |
| Exact reading sets | 790/858 (92.07%) | 832/858 (96.97%) |
| Correct generation | 1,984/2,140 (92.71%) | 2,081/2,140 (97.24%) |
| Forms with a dictionary response | 803/858 | 840/858 |

Both models receive plural forms and class information. The extended model
uses stored singular stems and the exception *njerëzish*. It recovered 42
additional complete sets. Exact agreement requires all reference readings
and no extra ones. Generation compares the string for each tagged row.
Gender is absent from the reference and therefore excluded from scoring.

These are **development results**. The [first pass](results/first-pass.json)
identified errors in endings and plural choices. After review, the grammar
kept ë before *-ve*, treated *-je* separately and distinguished final *gj*
in *zogjtë* from *j* in *kuajt*. Five lemmas account for all 59 remaining
generation differences. For example, the dictionary uses *flamuj* where the
reference supplies *flamurë*. Each plural choice affects multiple cases.
Review such variants against an independent dictionary before expanding coverage.

### Reserved nouns

| Outcome | Distinct spellings |
| --- | ---: |
| Exact set | 89 |
| All expected readings plus extra ones | 112 |
| Only incorrect readings | 28 |
| No guess | 26 |

The guesser reached 201/255 forms with at least one correct candidate
(78.82%), while exact agreement was 89/255 (34.90%). For *pohimet*, it
returns *pohim* and the extra lemma *pohime*. Across the reserved sample,
515 of 1,285 guessed readings matched the reference. These extra readings
motivate a future ranking experiment. The guesser shares the grammar's endings.

The median of seven mean analysis times was 157.8 microseconds per form
over 858 forms. The measurement excludes compilation, Python startup and
UI rendering. Shared continuations limit grammar duplication. A persistent
worker could reduce interactive latency on repeated queries.

## Sources

- J. Trommer and D. Kallulli, [A morphological analyzer for Standard Albanian](https://aclanthology.org/L04-1350/), LREC 2004.
- B. Kabashi, [Automatische Verarbeitung der Morphologie des Albanischen](https://www.besim-kabashi.net/pdf/Kabashi_2015_Morphology-of-Albanian.pdf), FAU University Press, 2015.
- M. Hulden et al., [PyFoma](https://aclanthology.org/2024.acl-demos.24/), ACL 2024.
- K. Batsuren et al., [UniMorph 4.0](https://aclanthology.org/2022.lrec-1.89/), LREC 2022.
- [UniMorph Albanian](https://github.com/unimorph/sqi), CC BY-SA 3.0.
