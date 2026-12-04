"""One JSON reply per invocation. The app never passes input through a shell."""
import json
import sys
from dataclasses import asdict
from unicodedata import normalize
from . import adjectives, compounds, verbs, word_classes
from .grammar import Grammar, clean, realize
from .guess import lookup
from .lexicon import ROOT, SLOTS


def query(args):
    action, *rest = args
    if action == "word-classes":
        if rest:
            raise ValueError("Expected no additional arguments")
        return {"word_classes": word_classes.inventory()}
    if action == "word-class-forms":
        if len(rest) != 2:
            raise ValueError("Expected a lemma and a word class")
        forms = word_classes.forms(*rest)
        return {"source": "dictionary" if forms else "none", "word_class_forms": forms}
    if action == "compare-models":
        if rest:
            raise ValueError("Expected no additional arguments")
        return {"comparison": json.loads((ROOT / "results/noun-ranking.json").read_text())}
    if action == "summary":
        from .lexicon import read_lexicon
        metrics = json.loads((ROOT / "results/metrics.json").read_text())
        metrics["expansion"] = json.loads((ROOT / "results/expansion.json").read_text())
        metrics["adjectives"] = json.loads((ROOT / "results/adjectives.json").read_text())
        metrics["verbs"] = json.loads((ROOT / "results/verbs.json").read_text())
        entries = adjectives.read_adjectives().values()
        return {"word_classes": word_classes.inventory(),
                "compound_words": sorted(compounds.inventory()[1]),
                "verbs": [{"lemma": v.lemma, "forms": v.forms()} for v in verbs.read_verbs().values()],
                "adjectives": [{"lemma": a.lemma, "article": a.article, "bodies": a.forms()}
                               for a in entries],
                "nouns": [dict(asdict(n), forms=sorted({realize(n, *slot) for slot in SLOTS}))
                          for n in read_lexicon().values()],
                "metrics": metrics}
    if action in {"compose", "decompose"}:
        if action == "compose":
            if len(rest) == 1:
                rest = rest[0].split("+")
            if len(rest) != 2:
                raise ValueError("Expected a pair of components")
            matches = compounds.compose(*rest)
        else:
            if len(rest) != 1:
                raise ValueError("Expected one compound")
            matches = compounds.decompose(rest[0])
        status = "unsupported"
        if matches:
            status = "proposed" if matches[0].evidence == "rule" else "attested"
        return {"source": status, "compounds": [asdict(m) for m in matches],
                "compound_count": len(compounds.inventory()[1])}
    if len(rest) != 1:
        raise ValueError("Expected one word or linked adjective")
    text = rest[0]
    if action == "split":
        # The word-formation field also accepts running text. Preserve the
        # existing decompose operation for callers expecting a single compound.
        word = normalize("NFC", text.strip())
        if "+" in word:
            return query(["compose", word])
        if not word.isalpha():
            return query(["context", word])
        result = query(["decompose", word])
        if result["compounds"]:
            return result
        return query(["analyze", word])
    if action == "context":
        from .context import ContextAnalyzer
        return {"context_tokens": ContextAnalyzer().sentence(text),
                "context_report": json.loads((ROOT / "results/context.json").read_text())}
    if action == "predict-noun":
        from .prediction import predict
        return predict(text)
    if action == "trace":
        from .trace import trace
        return {"traces": trace(text)}
    if action == "analyze":
        extra = word_classes.analyze(text)
        try:
            linker, word = adjectives.split_input(text)
        except ValueError:
            if extra:
                return {"source": "dictionary", "readings": extra}
            raise
        readings = extra + adjectives.AdjectiveGrammar().analyze(text)
        known_compounds = []
        if not linker:
            known_compounds = compounds.decompose(word, known_only=True)
            readings.extend(verbs.VerbGrammar().analyze(word))
            nouns = lookup(Grammar(), word)
            if nouns.source == "dictionary":
                readings.extend(nouns.readings)
            elif not readings and not known_compounds:
                return asdict(nouns)
        reply = {"source": "dictionary" if readings or known_compounds else "none",
                 "readings": sorted(readings)}
        if known_compounds:
            reply["compounds"] = [asdict(m) for m in known_compounds]
        return reply
    if action == "generate-verb":
        word = clean(text)
        model = verbs.VerbGrammar()
        if word not in model.entries:
            return {"source": "none", "forms": []}
        return {"source": "dictionary", "forms": [
            {"features": list(slot), "word": form}
            for slot in verbs.SLOTS for form in model.generate(word, *slot)]}
    if action == "generate-adjective":
        model = adjectives.AdjectiveGrammar()
        linker, word = adjectives.split_input(text)
        if word not in model.entries or (linker and (linker != "i" or model.entries[word].article != "ART")):
            return {"source": "none", "forms": []}
        return {"source": "dictionary", "forms": [
            {"features": list(slot), "word": form}
            for slot in adjectives.SLOTS for form in model.generate(word, *slot)]}
    if action == "generate":
        word = clean(text)
        grammar = Grammar()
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
