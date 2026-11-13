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
    let result = try await engine.run(["analyze", "raketat"])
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
