"""Shared bidirectional PyFoma compiler for tagged paradigms."""
from collections import defaultdict
from itertools import takewhile

from pyfoma import FST


def compile_group(entries, pos, features):
    grammar = defaultdict(list)
    patterns = {}
    for entry in entries:
        forms = entry.forms()
        common = takewhile(lambda letters: len(set(letters)) == 1, zip(*forms))
        stem = "".join(letters[0] for letters in common)
        tags = features(entry)
        suffixes = tuple(form[len(stem):] for form in forms)
        key = tags, suffixes
        if key not in patterns:
            name = f"C{len(patterns)}"
            patterns[key] = name
            grammar[name] = [(("+" + "+".join(slot), suffix), "#")
                             for slot, suffix in zip(tags, suffixes, strict=True)]
        grammar["Root"].append(((entry.lemma+"+"+pos, stem), patterns[key]))
    return FST.rlg(dict(grammar), "Root").determinize().minimize()


class Paradigms:
    """Index every surface prefix so changes like vij → erdha remain invertible."""

    def __init__(self, entries, pos, features):
        self.entries = entries
        self.pos = pos
        self.features = features
        self.groups = defaultdict(list)
        self.machines = {}
        for entry in entries.values():
            for key in {form[:3] for form in entry.forms()} | {entry.lemma[:3]}:
                self.groups[key].append(entry)

    def _machine(self, word):
        key = word[:3]
        if key not in self.machines:
            self.machines[key] = compile_group(self.groups[key], self.pos, self.features)
        return self.machines[key]
