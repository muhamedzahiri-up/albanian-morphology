# Finite-State Morphological Analyzer and Generator for Albanian

**Trajta** is an Albanian and English macOS app with a Python / PyFoma engine.
Type `librat` to see the nominative and accusative definite plural of *libër*.
Generate its paradigm, select a form to analyze it again, or follow both paths
through the transducer. The analyzer keeps alternative readings. Sentence
analysis can indicate a preference among them.

[Paper (PDF)](deliverables/Paper.pdf) · [Apple Pages](deliverables/Paper.pages) ·
[Word](deliverables/Paper.docx) · [Albanian slides](deliverables/Trajta.pptx) ·
[Legacy DOC](deliverables/Paper.doc) · [Legacy PPT](deliverables/Trajta.ppt)

| Course information | Details |
| --- | --- |
| Student | Muhamed Zahiri · muhamed.zahiri@student.uni-pr.edu |
| University | University of Prishtina “Hasan Prishtina”, Prishtina, Kosovo |
| Faculty | Faculty of Electrical and Computer Engineering |
| Program | MSc in Computer and Software Engineering, semester III |
| Course | Natural Language Processing (NLP), 2026/2027 |
| Professor | Prof. Asst. Dr. Mërgim H. Hoti |
| Teaching assistant | Asst. Blend Berisha, MSc |

## What to install

| Goal | Requirements |
| --- | --- |
| Python CLI, evaluation or training | Python 3 with `venv` and `pip`. Use a recent [Python 3 release](https://www.python.org/downloads/macos/). No Swift, Xcode, notebook or server is needed for the engine itself. |
| SwiftUI app and Swift tests | The Python environment below, macOS 15 or later, Swift 6.2+ and a macOS SDK. The supported setup here uses [Xcode](https://developer.apple.com/support/xcode/). Choose a release compatible with your Mac and the required Swift version. |
| Optional language assistant | [Ollama](https://ollama.com/) running locally and a downloaded chat model. The other features use the included data and model weights. |

A clean build used Apple silicon, Python 3.15.2, PyFoma 1.1.1,
pytest 9.2.0, Xcode 27.2 and Swift 6.4.2. The package manifest sets the
deployment target. Xcode itself can require a newer macOS version.
No developer membership or signing certificate is needed for local use.

## First run

1. Extract the archive or use the existing checkout. Open Terminal in
   `albanian-morphology`, the folder containing `Package.swift` and
   `requirements.txt`. In Finder you can drag the folder into Terminal after
   typing `cd ` and then press Return. Keep all directories together.
2. Create the environment at exactly `.venv`. Installation needs internet
   access unless the packages are cached. Run every command from this root.

```sh
python3 --version
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m morphology.cli analyze librat
```

The last command should return the following JSON. For engine-only use,
continue with [CLI examples](#cli-examples).

```json
{
  "source": "dictionary",
  "readings": ["libër+N+ACC+PL+DEF", "libër+N+NOM+PL+DEF"]
}
```

3. For the desktop app, install [Xcode](https://www.swift.org/install/macos/),
   open it once and finish component installation. Select that Xcode under
   **Xcode → Settings → Locations → Command Line Tools** if necessary.
   Check the active tools, build the app and open it.

```sh
xcode-select -p
swift --version
xcrun --sdk macosx --show-sdk-path
sh scripts/build-app.sh
open Trajta.app
```

The script builds the release executable, creates the eagle icon from
[Assets/Trajta.png](Assets/Trajta.png), packages the bundle and applies an
ad hoc signature. Keep `Trajta.app` at the project root alongside `.venv`,
`morphology/`, `data/` and `results/`. The bundle calls the local interpreter.
It is not a standalone installer. On subsequent launches use `open Trajta.app`
or double-click it. Quit and rebuild after changing Swift code or the icon.
For development, use `swift run Trajta` from this directory. You may also
open `Package.swift` in Xcode, choose **Trajta → My Mac**, set the Run
scheme's custom working directory to this root and press **Run**.

### Troubleshooting

- If Swift reports an unsupported tools version, check `swift --version`
  and the toolchain selected in Xcode. If the SDK is missing, finish
  installing Xcode and its components before rebuilding.
- If the engine is unavailable, run the `librat` command above from the root.
  Check `.venv/bin/python -m pip show pyfoma`. If the directory moved, create
  a fresh virtual environment in its new location and reinstall dependencies.
  Allow the app to read its project folder if macOS asks for access.
- A valid result with `source: none` means the engine found no candidate.
  An executable, permission or import error indicates a setup problem.
- For an archive without executable permissions, use the `sh` invocation
  above. Relaunch after replacing data files or saved metrics.

### Optional local explanations

Start the Ollama app or run `ollama serve` in another terminal if no server
is running. Download a local chat model once, for example
[llama3.2:1b](https://ollama.com/library/llama3.2:1b).

```sh
ollama pull llama3.2:1b
ollama list
curl -fsS http://127.0.0.1:11434/api/tags
```

Open **Language assistant → Refresh models**, choose the local model and
enter a word and question. The app sends the question, word and up to 40
analysis rows to the local [Ollama chat endpoint](https://docs.ollama.com/api/chat).
If the list is empty, check the server and installed models. Cloud-suffixed
model names are filtered. Generated explanations may be wrong. They have no
role in generating forms, ranking candidates or scoring experiments.

## Demonstration

| View | Try it |
| --- | --- |
| Analyzer | Type `librat`, `e bukur` or `vesh`. Check how noun and verb readings coexist. Type `keng` or `kenge` and select the suggestion *këngë*. |
| Generator | Type a lemma or an inflected form. Open the appropriate category and select any generated form to analyze it. |
| Lexicon | Search by lemma or inflection. Try `gra` for *grua*, `mëdha` for *madh* and `erdha` for *vij*. |
| Word classes | Explore `të`, `dje` and `sepse`. The inventory includes articles, pronouns, adverbs, prepositions, coordinating and subordinating conjunctions, particles, numerals and interjections. |
| Word formation | Compare `faqe + zi`, `faqezi` and `robot + zemër`. A proposed compound has no inventory evidence. A sentence in this field is split into tokens. |
| Sentence analysis | Try `Alba eci në shkollë`. The model prefers the accusative for *shkollë*. Both verb readings of *eci* can remain tied. |
| FST explorer | Trace the two successful noun paths for `librat` in the PyFoma machine. |
| Model comparison | Compare ending length, logistic regression and neural ranking on the same candidates. |
| Evaluation | Switch between analysis and generation. The charts use the reports saved in `results/`. |

The catalog indexes **14,234 entries** across categories. These include
10,000 nouns, 2,000 adjectives, 1,000 verbs, 300 supplementary lemma–class
entries and 934 compound spellings. Spellings can occur in several classes.
The 937 compound paths represent project segmentations of recorded words.
A rule-based combination alone gives no evidence of semantic acceptability.

## CLI examples

```sh
.venv/bin/python -m morphology.cli generate libër
.venv/bin/python -m morphology.cli analyze gropat
.venv/bin/python -m morphology.cli analyze 'të mëdhenj'
.venv/bin/python -m morphology.cli generate-adjective bukur
.venv/bin/python -m morphology.cli generate-verb punoj
.venv/bin/python -m morphology.cli word-class-forms dje ADV
.venv/bin/python -m morphology.cli compose 'faqe + zi'
.venv/bin/python -m morphology.cli decompose hekurudhë
.venv/bin/python -m morphology.cli split 'Alba eci në shkollë'
.venv/bin/python -m morphology.cli context 'Lexova librat.'
.venv/bin/python -m morphology.cli predict-noun gropat
.venv/bin/python -m morphology.cli compare-models
.venv/bin/python -m morphology.cli trace librat
```

The `summary` and `word-classes` actions return large JSON catalogs.
Spelling suggestions belong to the Swift interface. A single-word query
accepts up to 64 letters. The sentence endpoint allows up to 80 tokens
and 1,024 characters. Normal queries work offline.

## Run the tests

```sh
.venv/bin/python -m pytest -q
swift test
```

Run the second command on macOS with the Swift setup above. The integration
tests need the same Python environment as the app. Tests use fixtures for
the optional assistant and do not need a running Ollama model.

## Verb conjugation

The [verb component](morphology/verbs.py) handles the active indicative.
Its 18 slots per lemma combine three persons, two numbers and three tenses.
The [shared compiler](morphology/transducer.py) groups verb and adjective
paradigms by prefix. It shares identical endings within a machine and
indexes all surface prefixes so *erdha* can be traced back to *vij*.
The lexical tag `punoj+V+2+SG+PRS` generates *punon*. The reverse path
also returns `punoj+V+3+SG+PRS`. A single spelling can match other tenses
or another lemma, as in *vija* from *vij* and *vë*.

| Indicative | Tag | First person singular | First person plural |
| --- | --- | --- | --- |
| Present | PRS | punoj | punojmë |
| Imperfect | IPFV | punoja | punonim |
| Simple past (aorist) | PST | punova | punuam |

Five classes combine supplied stems with tense and person endings for 970
entries. The importer keeps a single paradigm per lemma. A separate table
supplies 30 full paradigms for common exceptions and alternations. It includes
*jam*, *kam*, *bëj*, *vij* and *flas*. Only one sense of *pres* (wait) is
encoded. Some alternatives, homographs, defective verbs and restrictions on
person are unmodeled. The system excludes non-active forms, compound tenses,
other moods and clitics. Tests cover all 18,000 verb paths.

## Adjective agreement

The [adjective transducer](morphology/adjectives.py) accepts four gender and
number combinations per lemma. The examples assume an indefinite noun in
the nominative. Linkers can change with case, definiteness and syntax.
The tool handles single lexical items, with or without a preceding linker.
It does not infer agreement from a sentence.

| Lemma | Masculine singular | Feminine singular | Masculine plural | Feminine plural |
| --- | --- | --- | --- | --- |
| bukur | i bukur | e bukur | të bukur | të bukura |
| madh | i madh | e madhe | të mëdhenj | të mëdha |
| shqiptar | shqiptar | shqiptare | shqiptarë | shqiptare |
| blu | blu | blu | blu | blu |

PyFoma relates the tagged lemma to the adjective body. A separate rule
selects or checks the linker. Bare `bukur` has three agreement readings.
With `e bukur`, only `bukur+ADJ+F+SG+ART` survives. The tag ART indicates
an articulated adjective, PLAIN an unarticulated one. The combined analyzer
retains matches across supported categories. Suffix guessing remains noun-only
and runs on a bare word when no dictionary has an analysis.

The [2,000 entries](data/adjectives.csv) include 1,377 articulated and 623
unarticulated adjectives. Tests check all 8,000 paths in both directions,
including lookup with the linker omitted. See [data notes](data/README.md)
for the selection strategy, sources and limitations.

## Noun morphology

The [lexicon](data/lexicon.csv) combines a [108-noun core](data/core.csv)
and 9,892 additions from the UniParser Albanian dictionary. The seven fields
encode lemma, singular gender, inflection class, indefinite plural, optional
singular stem, plural article and optional nominative stem. The two extra
fields distinguish patterns such as *natë → net → netët* and *grua → gruaja*.
Singular gender is metadata. Noun generation excludes separate genitive articles and sentence context.

[The grammar](morphology/grammar.py) combines five cases (NOM, ACC, GEN,
DAT, ABL), two numbers (SG, PL) and two definiteness values (NDEF, DEF).
The compiler enumerates the 20 slots from class rules, finds each paradigm's
common string prefix and shares continuation states across identical suffix
lists. At query time the app groups nouns by every three-letter prefix found
in their forms, including the lemma. PyFoma compiles only the requested
group. Indexing both directions keeps *grua* reachable from *gratë*.
Generation runs from a tagged lemma to its spelling. Analysis traverses the
same relation in reverse and keeps all distinct paths. Internal round trips
test consistency across 200,000 slots (20 per lemma). They cannot establish linguistic accuracy.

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

The [data notes](data/README.md) give attribution, licensing, pinned
revisions and extraction commands. The original 2,780 tab-separated rows cover 139
lemmas. Each row contains a lemma, word form and a tag bundle. The known
partition includes 107 dictionary nouns. *Mik* has no corresponding reference
entry. All forms of another 32 nouns were reserved for the fallback.
The original comparison uses the fixed core in one transducer. No reserved
spelling has a path there. In the full app, 12 reserved spellings now
match other lemmas. Four match nouns and nine match verbs, with *qafe*
in both sets. For example, *derdhja* can be analyzed as a verb even
though the noun *derdhje* is held out. Dictionary paths take priority.
The historical guesser scores apply to the fixed noun core only.
The selection is small and
nonrandom. Neither set estimates coverage on unrestricted text.

```sh
.venv/bin/python -m morphology.evaluate
.venv/bin/python -m morphology.audit
.venv/bin/python -m morphology.expansion
.venv/bin/python -m morphology.evaluate_adjectives
.venv/bin/python -m morphology.evaluate_verbs
.venv/bin/python -m morphology.benchmark
.venv/bin/python -m pytest -q
```

Evaluation rewrites [counts and timing](results/metrics.json) and
[all disagreements](results/differences.tsv). Timing varies by machine.
The audit classifies failures into missing, extra, disjoint, mixed or empty
sets. Tests recompute the scores and compare them with the saved run.

### Verbs in UniMorph

The pinned [reference extract](data/verb-reference.tsv) overlaps with 146
of the 1,000 selected verbs. Each has all 18 supported slots. The comparison
uses only verb readings, so the noun readings of *vesh* do not count against
the verb model. The sample is an overlap between dictionaries, not a random
sample of Albanian usage.

| Measure | Result |
| --- | ---: |
| Present generation | 864 / 876 |
| Imperfect generation | 858 / 876 |
| Simple past generation | 849 / 876 |
| All generated rows | 2,571 / 2,628 (97.83%) |
| Complete paradigms matching | 138 / 146 |
| Spellings with a correct verb reading | 2,391 / 2,443 |
| Exact verb reading sets | 2,386 / 2,443 (97.67%) |

Eight lemmas account for the 57 generation differences. For example, the
explicit paradigm for *iki* yields *ika* where the reference records *ikia*.
This raises a source-quality question for review. The report keeps both
spellings and counts the difference. See [scores](results/verbs.json) and
[all differences](results/verb-errors.tsv). The check that all 226,000 slots
across the three components round-trip measures internal consistency only.

### Adjectives in UD Albanian-STAF

The pinned UniMorph Albanian file contains no adjective rows. Instead,
we pooled all three UD Albanian-STAF splits for a descriptive check.
Of 178 adjective tokens, 160 have both gender and number. No sentence
context or article is scored. Each eligible token counts once, including
repeated words. Exact lemma lookup covers 117/160 tokens (73.13%).
The generator matches the annotated body on 112/117 covered tokens
(95.73%). The analyzer includes the annotated lemma, gender and number
for 112/160 eligible tokens (70.00%). Additional readings are allowed.

Forty-three tokens have out-of-dictionary lemmas and five covered tokens
differ in spelling. For example, the corpus contains *njëjtën* while the
isolated agreement rule gives *njëjtë*. These counts do not measure linker
accuracy or exact reading sets. See [scores](results/adjectives.json) and
[token-level predictions](results/adjective-forms.tsv).

### Generation for the new noun entries

Of the 9,892 additions, 130 had exactly one reference row for every feature
bundle in the pinned UniMorph data. Generation matched **2,479/2,600 rows
(95.35%)**, with complete agreement for 115 of 130 nouns. The 121 differences
include competing plurals such as *skllevër* and *skllavë*. This comparison
only covers the overlap. A difference can reflect a variant or a different
lexical sense. See the [counts](results/expansion.json) and
[all differing rows](results/expansion-errors.tsv).

### Known nouns in the original core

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
515 of 1,285 guessed readings matched the reference. The paired ranking experiment below uses these same candidates.
The guesser shares the grammar's endings.

For the original core, the median of seven mean analysis times was 157.8 microseconds per form
over 858 forms. The measurement excludes compilation, Python startup and
UI rendering. Shared continuations limit grammar duplication. A persistent
worker could reduce interactive latency on repeated queries.

### End-to-end local timing

The [CLI benchmark](results/cli-timing.json) covers six analyses and three
generations repeated five times each. The median was **96.52 ms** across
45 fresh processes, including Python startup, dictionary loading, PyFoma
compilation and JSON decoding. This excludes SwiftUI rendering. It differs
from the original core timing above in both scope and units. Both timings are archived runs and vary with the machine.

## Ranking experiments

The [noun rankers](morphology/prediction.py) score the same rule-generated
readings for 255 spellings of 32 reserved lemmas. Training uses 8,087 other
dictionary lemmas with compatible patterns. Top 1 and top 3 count spellings
with a reference reading in the corresponding positions. MRR is the mean
reciprocal rank of the first correct reading, counting a miss as zero.

| Ranking | Top 1 | Top 3 | MRR |
| --- | ---: | ---: | ---: |
| Longest ending | 170 | 187 | 0.700 |
| Logistic regression | 162 | 177 | 0.676 |
| Neural network | 172 | 180 | 0.703 |

In the [paired comparison](results/ranking-audit.json) the two top-one
predictions both succeed on 146 spellings and both fail on 59. The neural
model wins 26 cases and loses 24. Its difference of +0.78 percentage points
has a 95% lemma-bootstrap interval of −9.06 to +9.80 points. All three
methods miss the same 54 spellings at any rank.

The [sentence model](morphology/context.py) predicts part of speech and,
for nouns, case. It uses word and suffix features in a five-token window.
It predicted 245/372 test labels correctly. Restricting the test to 148
tokens with competing labels and at least one valid candidate, the training
frequency prior selected 70 correct labels and the model selected 113.
The model also sees the target spelling, so the difference cannot be
attributed solely to neighboring words.

Run the paired audit with the included weights or retrain the noun models
first. Training overwrites the weights and ranking report. For the sentence
model, download the pinned train and test files as shown in the
[reproduction guide](results/README.md#sentence-model).

```sh
.venv/bin/python -m morphology.train_nouns
.venv/bin/python -m morphology.ranking_audit
```

## Sources

Numbers follow the paper. The [data notes](data/README.md) include the full
revision identifiers, license terms and import commands.

| Ref. | Source | Use in the project |
| --- | --- | --- |
| [1] | J. Trommer and D. Kallulli, [A morphological analyzer for Standard Albanian](https://aclanthology.org/L04-1350/), LREC 2004. | Prior work on Albanian morphology. |
| [2] | M. Morozova, A. Rusakov and T. Arkhangelskiy, [Albanian morphological analyzer](https://github.com/timarkh/uniparser-grammar-albanian/tree/28c54799162fe53a16456539411faaa0030323da), [MIT](data/UNIPARSER-LICENSE.txt). | Source lexemes and frequency list. Trajta supplies the segmentation rules. |
| [3] | M. Hulden, M. Ginn, M. Silfverberg and M. Hammond, [PyFoma: A Python finite-state compiler module](https://aclanthology.org/2024.acl-demos.24/), ACL 2024, pp. 258–265, [doi:10.18653/v1/2024.acl-demos.24](https://doi.org/10.18653/v1/2024.acl-demos.24). | Finite-state compilation from right-linear grammars. |
| [4] | K. Batsuren et al., [UniMorph 4.0: Universal morphology](https://aclanthology.org/2022.lrec-1.89/), LREC 2022, pp. 840–855. | Cross-linguistic framework for inflectional data. |
| [5] | [UniMorph Albanian](https://github.com/unimorph/sqi/tree/63fed8fdd510d14a75d2d2dacb1c5ab1475617e7), CC BY-SA 3.0. | Reference paradigms for noun and verb comparisons. |
| [6] | L. Talamo, E. Luftiu, N. Kote, R. Rushiti and A. Çepani, [UD Albanian-STAF](https://universaldependencies.org/treebanks/sq_staf/index.html), CC BY-SA 4.0. | Adjective tokens and the train/test splits for context ranking. |
