"""One JSON reply per invocation. The app never passes input through a shell."""
import json
import sys
from dataclasses import asdict
from .grammar import Grammar, clean
from .guess import lookup
from .lexicon import ROOT, SLOTS


def query(args):
    action, *rest = args
    if action == "summary":
        from .lexicon import read_lexicon
        return {"nouns": [asdict(n) for n in read_lexicon().values()],
                "metrics": json.loads((ROOT / "results/metrics.json").read_text())}
    if len(rest) != 1:
        raise ValueError("Expected one noun")
    word = clean(rest[0])
    grammar = Grammar()
    if action == "analyze":
        return asdict(lookup(grammar, word))
    if action == "generate":
        if word not in grammar.nouns:
            return {"source": "none", "forms": []}
        return {"source": "dictionary", "forms": [
            {"features": list(slot), "word": form}
            for slot in SLOTS for form in grammar.generate(word, *slot)]}
    raise ValueError("Unknown action")


if __name__ == "__main__":
    try:
        print(json.dumps(query(sys.argv[1:]), ensure_ascii=False))
    except ValueError as error:
        print(json.dumps({"error": str(error)}))
        sys.exit(2)
