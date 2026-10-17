from pyfoma import FST


def test_unicode_transducer():
    fst = FST.rlg({"Root": [(("libër", "libr"), "Ending")],
                   "Ending": [(("+PL", "at"), "#")]}, "Root")
    assert list(fst.generate("libër+PL")) == ["librat"]
    assert list(fst.analyze("librat")) == ["libër+PL"]
