import Testing
@testable import Trajta

@Test func catalogIncludesWholeLexiconAndInflectedForms() async throws {
    let (_, catalog) = try await Engine().loadCatalog()
    #expect(catalog.counts["N"] == 10_000)
    #expect(catalog.counts["ADJ"] == 2_000)
    #expect(catalog.counts["V"] == 1_000)
    #expect(catalog.counts["COMPOUND"] == 934)
    #expect(catalog.entries.count == 14_234)
    #expect(Set(catalog.entries.map(\.id)).count == catalog.entries.count)
    #expect(catalog.matches("", category: "N").count == 10_000)
    #expect(catalog.matches("a", category: "N").count > 50)
    for item in catalog.entries {
        let hits = catalog.matches(item.id.lemma, category: item.id.category, exactOnly: true)
        if hits.first?.id != item.id {
            Issue.record("Direct lookup failed for \(item.id)")
            break
        }
    }
    for (input, lemma, category) in [
        ("  LIBRAVE ", "libër", "N"), ("enderRuesin", "ëndërrues", "N"),
        ("erdha", "vij", "V"), ("të   mëdha", "madh", "ADJ"),
        ("mua", "unë", "PRON"), ("s’", "s'", "PART"),
        ("në qoftë se", "në qoftë se", "SCONJ"), ("faqezi", "faqezi", "COMPOUND")
    ] {
        let ids = catalog.matches(input, exactOnly: true).map(\.id)
        #expect(ids.contains(WordClassKey(lemma: lemma, category: category)))
    }
    let readings = catalog.matches("të", exactOnly: true).map { $0.id.category }
    #expect(Set(readings).isSuperset(of: ["ARTCL", "PART", "PRON"]))
    #expect(catalog.matches("vesh", category: "V", exactOnly: true).first?.id.lemma == "vesh")
    #expect(catalog.matches("xyzq", exactOnly: true).isEmpty)
}
