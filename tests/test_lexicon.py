from morphology.lexicon import ROOT, SLOTS, read_lexicon


def test_partitions():
    nouns = read_lexicon()
    reserved = set((ROOT / "data/unseen.txt").read_text().splitlines())
    assert len(SLOTS) == 20
    assert not nouns.keys() & reserved
    assert all(n.gender == ("M" if n.kind in ("i", "u") else "F") for n in nouns.values())
    assert all(n.lemma.isalpha() and n.plural.isalpha() for n in nouns.values())
    references = (ROOT / "data/unimorph.tsv").read_text().splitlines()
    assert reserved <= {r.split("\t")[0] for r in references}
