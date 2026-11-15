"""Active indicative verbs. Slot order within each tense is 1–3 SG, then 1–3 PL."""
import csv
from dataclasses import dataclass

from .grammar import clean
from .lexicon import ROOT
from .transducer import Paradigms

TENSES = ("PRS", "IPFV", "PST")
SLOTS = tuple((p, n, t) for t in TENSES for n in ("SG", "PL") for p in "123")


@dataclass(frozen=True)
class Verb:
    lemma: str
    kind: str
    base: str
    alternate: str
    past: str
    plural: str
    explicit: tuple[str, ...] = ()

    def forms(self):
        if self.kind == "explicit":
            return self.explicit
        b, alt, past, pl = self.base, self.alternate, self.past, self.plural
        if self.kind == "consonant":
            present = (b, b, b, b+"im", alt+"ni", b+"in")
            imp = ("ja", "je", "te", "nim", "nit", "nin")
        else:
            present = tuple(b+s for s in ("j", "n", "n", "jmë", "ni", "jnë"))
            imp = ("ja", "je", "nte", "nim", "nit", "nin")
        imperfect = tuple(alt+s for s in imp)
        if self.kind in {"oj", "ej", "aj"}:
            singular = (past+"va", past+"ve", past+("i" if self.kind == "oj" else "u"))
        elif self.kind in {"consonant", "jt"}:
            third = "u" if past.endswith(("k", "g", "h")) and not past.endswith(("sh", "th", "dh", "xh", "zh")) else "i"
            singular = (past+"a", past+"e", past+third)
        else:
            raise ValueError(f"Unsupported verb class {self.kind}")
        endings = ("më", "të", "në") if self.kind == "aj" else ("m", "t", "n")
        return present + imperfect + singular + tuple(pl+s for s in endings)


def read_verbs():
    explicit = {}
    with (ROOT / "data/verb_exceptions.tsv").open(encoding="utf-8") as source:
        for lemma, *tenses in list(csv.reader(source, delimiter="\t"))[1:]:
            if lemma in explicit or len(tenses) != 3 or any(len(t.split()) != 6 for t in tenses):
                raise ValueError(f"Malformed paradigm for {lemma}")
            explicit[lemma] = tuple(" ".join(tenses).split())
    entries = {}
    with (ROOT / "data/verbs.csv").open(encoding="utf-8") as source:
        for row in list(csv.reader(source))[1:]:
            lemma = row[0]
            verb = Verb(*row, explicit.get(lemma, ()))
            if lemma in entries or (verb.kind == "explicit") != (lemma in explicit):
                raise ValueError(f"Inconsistent verb entry for {lemma}")
            entries[lemma] = verb
    return entries


class VerbGrammar(Paradigms):
    def __init__(self):
        super().__init__(read_verbs(), "V", lambda _: SLOTS)

    def generate(self, lemma, person, number, tense):
        lemma = clean(lemma)
        if (person, number, tense) not in SLOTS:
            raise ValueError("Expected person, number and an indicative tense")
        if lemma not in self.entries:
            return []
        tag = "+".join((lemma, "V", person, number, tense))
        return sorted(set(self._machine(lemma).generate(tag)))

    def analyze(self, text):
        word = clean(text)
        if word[:3] not in self.groups:
            return []
        return sorted(set(self._machine(word).analyze(word)))
