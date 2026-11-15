from morphology.lexicon import ROOT, SLOTS, read_lexicon


def test_partitions():
    nouns = read_lexicon()
    reserved = set((ROOT / "data/unseen.txt").read_text().splitlines())
    assert len(SLOTS) == 20
    assert not nouns.keys() & reserved
    assert len(nouns) == 10_000
    assert read_lexicon(core_only=True).items() <= nouns.items()
    assert all(n.gender in {"M", "F"} for n in nouns.values())
    assert all(n.article in {"", "t", "të", "it", "ët"} for n in nouns.values())
    assert all(n.lemma.isalpha() and n.plural.isalpha() for n in nouns.values())
    references = (ROOT / "data/unimorph.tsv").read_text().splitlines()
    assert reserved <= {r.split("\t")[0] for r in references}
