"""Compare one generated form per feature bundle on newly imported lemmas."""
import csv
import json
from .grammar import Grammar
from .lexicon import ROOT, read_lexicon, SLOTS


def compare():
    grammar = Grammar()
    new = grammar.nouns.keys() - read_lexicon(core_only=True).keys()
    differences = []
    checked = set()
    with (ROOT / "data/additional.tsv").open(encoding="utf-8") as source:
        for lemma, word, tag in csv.reader(source, delimiter="\t"):
            category, *features = tag.split(";")
            key = (lemma, tag)
            if lemma not in new or category != "N" or key in checked:
                raise ValueError(f"Unexpected evaluation row for {lemma}")
            checked.add(key)
            predicted, = grammar.generate(lemma, *features)
            if predicted != word:
                differences.append((lemma, tag, word, predicted))
    lemmas = {lemma for lemma, tag in checked}
    if not lemmas or len(checked) != len(lemmas) * len(SLOTS):
        raise ValueError("Expected complete paradigms")
    return dict(imported=len(new), tested=len(lemmas), rows=len(checked),
                correct=len(checked)-len(differences),
                exact_paradigms=len(lemmas)-len({row[0] for row in differences})), differences


if __name__ == "__main__":
    scores, errors = compare()
    results = ROOT / "results"
    with (results / "expansion-errors.tsv").open("w", encoding="utf-8", newline="") as out:
        writer = csv.writer(out, delimiter="\t", lineterminator="\n")
        writer.writerow(["lemma", "tag", "expected", "generated"])
        writer.writerows(errors)
    text = json.dumps(scores, indent=2)
    (results / "expansion.json").write_text(text+"\n")
    print(text)
