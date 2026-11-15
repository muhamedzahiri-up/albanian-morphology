"""Evaluate closed vocabulary and unseen nouns separately, with auditable errors."""
import csv
import json
import platform
from collections import defaultdict
from statistics import median
from time import perf_counter_ns

from .grammar import Grammar
from .guess import lookup
from .lexicon import ROOT, read_lexicon

OUT = ROOT / "results"


def reference():
    known, unseen = defaultdict(set), defaultdict(set)
    reserved = set((ROOT / "data/unseen.txt").read_text().splitlines())
    with (ROOT / "data/unimorph.tsv").open(encoding="utf-8") as file:
        for lemma, word, tags in csv.reader(file, delimiter="\t"):
            group = unseen if lemma in reserved else known
            group[word].add(lemma + "+" + tags.replace(";", "+"))
    return known, unseen


def measure(engine, refs, group, log):
    exact = hits = links = proposed = answered = matched = 0
    generated = correct = 0
    for word, gold in sorted(refs.items()):
        if group == "unseen":
            pred = lookup(engine, word)
            got = set(pred.readings)
        else:
            got = set(engine.analyze(word))
            for reading in sorted(gold):
                lemma, _, *slot = reading.split("+")
                forms = engine.generate(lemma, *slot)
                generated += 1
                correct += word in forms
                if word not in forms:
                    log.writerow([group, "generate", reading, word, "|".join(forms) or "∅"])
        matched += len(gold & got)
        links += len(gold)
        proposed += len(got)
        answered += bool(got)
        hits += bool(gold & got)
        exact += got == gold
        if got != gold:
            log.writerow([group, "analyze", word, "|".join(sorted(gold)), "|".join(sorted(got)) or "∅"])
    return dict(forms=len(refs), answered=answered, hits=hits, exact=exact, matched=matched,
                expected=links, proposed=proposed, generated=generated, correct=correct)


def benchmark(engine, forms):
    times = []
    for _ in range(7):
        start = perf_counter_ns()
        for form in forms:
            engine.analyze(form)
        times.append(round((perf_counter_ns()-start)/len(forms)/1000, 2))
    return dict(median_us=median(times), runs_us=times, machine=platform.machine(),
                system=platform.system(), python=platform.python_version())


def main():
    known, unseen = reference()
    engine = Grammar(core_only=True)
    OUT.mkdir(exist_ok=True)
    results = {"lexicon": len(read_lexicon()), "core_lemmas": len(engine.nouns),
               "reference_lemmas": len({tag.split("+")[0] for tags in known.values() for tag in tags}),
               "unseen_lemmas": len(set(
        tag.split("+")[0] for readings in unseen.values() for tag in readings))}
    with (OUT / "differences.tsv").open("w", encoding="utf-8", newline="") as f:
        log = csv.writer(f, delimiter="\t", lineterminator="\n")
        log.writerow(["group", "direction", "input", "expected", "returned"])
        for label, model, refs in [("baseline", Grammar(False, core_only=True), known),
                                   ("enhanced", engine, known), ("unseen", engine, unseen)]:
            results[label] = measure(model, refs, label, log)
    results["benchmark"] = benchmark(engine, sorted(known))
    text = json.dumps(results, indent=2)
    (OUT / "metrics.json").write_text(text+"\n")
    print(text)


if __name__ == "__main__":
    main()
