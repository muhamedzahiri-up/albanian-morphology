"""Read successful noun paths from the same PyFoma machine used by the app."""
from .grammar import Grammar, clean


def paths(machine, lexical, surface):
    # Match both tapes so an alternate branch cannot appear in a trace.
    active = [(machine.initialstate, 0, 0, [])]
    while active:
        state, left, right, path = active.pop()
        if left == len(lexical) and right == len(surface) and state in machine.finalstates:
            yield path
        for label, targets in sorted(state.transitions.items()):
            lower, upper = label[-1], label[0]
            if lexical.startswith(upper, left) and surface.startswith(lower, right):
                for arc in targets:
                    # Noun paradigms are finite and acyclic. Each step is one real arc.
                    step = (state, arc.targetstate, upper, lower)
                    active.append((arc.targetstate, left + len(upper), right + len(lower), path + [step]))


def trace(text):
    word = clean(text)
    grammar = Grammar()
    machine = grammar._machine(word)
    if machine is None:
        return []
    ids = {machine.initialstate: 0}
    result = []
    for reading in grammar.analyze(word):
        path = next(paths(machine, reading, word), None)
        if path is None:
            continue
        arcs = []
        for start, end, lexical, surface in path:
            start_id = ids.setdefault(start, len(ids))
            end_id = ids.setdefault(end, len(ids))
            arcs.append(dict(start=start_id, end=end_id, lexical=lexical, surface=surface,
                             accepting=end in machine.finalstates))
        result.append(dict(reading=reading, surface=word, arcs=arcs))
    return result
