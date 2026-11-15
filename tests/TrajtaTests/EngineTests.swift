import Testing
import Foundation
@testable import Trajta

@Test func liveAnalysis() async throws {
    let result = try await Engine().run(["analyze", "ÇANTA"])
    #expect(result.readings?.contains("çantë+N+NOM+SG+DEF") == true)
}

@Test func absentPython() async {
    await #expect(throws: EngineError.unavailable) {
        try await Engine(root: URL(filePath: "/dev/null")).run(["summary"])
    }
}

@Test func invalidInput() async {
    await #expect(throws: EngineError.invalid) {
        try await Engine().run(["analyze", "?!"])
    }
}

@Test func roundTrip() async throws {
    let engine = Engine()
    let forms = try await engine.run(["generate", "libër"]).forms
    #expect(forms?.count == 20)
    #expect(forms?.filter { $0.word == "librat" }.count == 2)
    #expect(term("NOM", true) == "Emërore")
    #expect(term("NOM", false) == "Nominative")
    let result = try await engine.run(["analyze", "gropat"])
    #expect(result.source == "guess")
}

@Test func chartData() async throws {
    let reply = try await Engine().run(["summary"])
    let report = try #require(reply.metrics)
    #expect(reply.nouns?.count == report.lexicon)
    #expect(report.enhanced.accuracy == 832.0 / 858)
    #expect(report.unseen.exact == 89)
    #expect(report.enhanced.correct == 2081)
    #expect(report.benchmark.medianUs > 0)
}

@Test func extendedDictionary() async throws {
    let engine = Engine()
    let summary = try await engine.run(["summary"])
    #expect(summary.nouns?.count == 10_000)
    #expect(summary.metrics?.referenceLemmas == 107)
    #expect(summary.metrics?.expansion.correct == 2479)
    let forms = try await engine.run(["generate", "grua"]).forms
    #expect(forms?.count == 20)
    #expect(forms?.contains { $0.word == "gratë" } == true)
    let result = try await engine.run(["analyze", "gratë"])
    #expect(result.readings?.contains("grua+N+ACC+PL+DEF") == true)
}

@Test func adjectiveAgreement() async throws {
    let engine = Engine()
    let data = try await engine.run(["summary"])
    #expect(data.adjectives?.count == 2000)
    #expect(data.metrics?.adjectives.eligible == 160)
    #expect(data.adjectives?.first(where: { $0.lemma == "bukur" })?.citation == "i bukur")
    let forms = try await engine.run(["generate-adjective", "madh"]).forms
    #expect(forms?.map(\.word) == ["i madh", "e madhe", "të mëdhenj", "të mëdha"])
    let linked = try await engine.run(["analyze", "të mëdha"])
    #expect(linked.readings == ["madh+ADJ+F+PL+ART"])
    let ambiguous = try await engine.run(["analyze", "shqiptar"])
    #expect(ambiguous.readings?.contains("shqiptar+ADJ+M+SG+PLAIN") == true)
    #expect(ambiguous.readings?.contains("shqiptar+N+NOM+SG+NDEF") == true)
}

@Test func verbConjugation() async throws {
    let engine = Engine()
    let data = try await engine.run(["summary"])
    #expect(data.verbs?.count == 1000)
    #expect(data.metrics?.verbs.tested == 146)
    let forms = try await engine.run(["generate-verb", "punoj"]).forms
    #expect(forms?.count == 18)
    #expect(forms?.contains { $0.features == ["1", "PL", "PST"] && $0.word == "punuam" } == true)
    let ambiguous = try await engine.run(["analyze", "vesh"])
    #expect(ambiguous.readings?.contains("vesh+V+2+SG+PRS") == true)
    #expect(ambiguous.readings?.contains("vesh+N+NOM+SG+NDEF") == true)
    #expect(term("PST", true) == "E kryer e thjeshtë")
    #expect(term("IPFV", false) == "Imperfect")
}

@Test func compoundRoundTrip() async throws {
    let engine = Engine()
    let result = try await engine.run(["compose", "faqe + zi"])
    #expect(result.source == "attested")
    #expect(result.compoundCount == 934)
    let first = try #require(result.compounds?.first)
    #expect(first.word == "faqezi")
    #expect(first.evidence == .wordlist)
    #expect(compoundRule(first, true) == "Emër + Mbiemër → Mbiemër")
    #expect(compoundRule(first, false) == "Noun + Adjective → Adjective")
    let reverse = try await engine.run(["decompose", first.word])
    #expect(reverse.compounds?.first?.id == first.id)
    let analysis = try await engine.run(["analyze", first.word])
    #expect(analysis.source == "dictionary")
    #expect(analysis.compounds?.first?.id == first.id)
    let proposal = try await engine.run(["compose", "robot", "zemër"])
    #expect(proposal.source == "proposed")
    #expect(proposal.compounds?.first?.evidence == .rule)
    let unsupported = try await engine.run(["compose", "xyz", "zi"])
    #expect(unsupported.source == "unsupported")
    #expect(unsupported.compounds?.isEmpty == true)
}
