import Testing
@testable import Trajta

@Test func tracesSpellBothTapes() async throws {
    let reply = try await Engine().run(["trace", "librat"])
    let traces = try #require(reply.traces)
    #expect(traces.count == 2)
    for trace in traces {
        #expect(trace.arcs.map(\.surface).joined() == "librat")
        #expect(trace.arcs.map(\.lexical).joined() == trace.reading)
        #expect(trace.arcs.first?.start == 0)
        #expect(trace.arcs.last?.accepting == true)
        for (left, right) in zip(trace.arcs, trace.arcs.dropFirst()) {
            #expect(left.end == right.start)
        }
    }
}

@Test func modelRankingPreservesCandidates() async throws {
    let engine = Engine()
    let report = try await engine.run(["compare-models"])
    let scores = try #require(report.comparison?.scores)
    #expect(scores.map(\.forms) == [255, 255, 255])
    #expect(scores.map(\.hits) == [201, 201, 201])
    let prediction = try await engine.run(["predict-noun", "pohimet"])
    let rankings = try #require(prediction.rankings)
    #expect(rankings.count == 3)
    let ruleSet = Set(try #require(rankings.first).readings)
    #expect(ruleSet.contains("pohim+N+ACC+PL+DEF"))
    for ranking in rankings { #expect(Set(ranking.readings) == ruleSet) }
    #expect(prediction.paradigms?.count == 2)
}

@Test func contextChangesThePreferredCategory() async throws {
    let engine = Engine()
    let nounContext = try await engine.run(["context", "Më dhemb një vesh."])
    let verbContext = try await engine.run(["context", "Unë vesh një këmishë."])
    let noun = try #require(nounContext.contextTokens?.first { $0.word == "vesh" })
    let verb = try #require(verbContext.contextTokens?.first { $0.word == "vesh" })
    #expect(Set(noun.readings) == Set(verb.readings))
    #expect(noun.preferred.first?.contains("+N+") == true)
    #expect(verb.preferred.first?.contains("+V+") == true)
    #expect(verb.preferred.count == 3)
    #expect(nounContext.contextReport?.eligible == 148)
}

@Test func wordClassesPreserveAmbiguityAndReturnForms() async throws {
    let engine = Engine()
    let articles = try await engine.run(["analyze", "të"])
    let readings = try #require(articles.readings)
    #expect(readings.contains("të+ARTCL+PREART"))
    #expect(readings.contains("të+PART+SBJV"))
    #expect(readings.contains("ti+PRON+PERS+2+SG+DAT+CLITIC"))

    let inventory = try await engine.run(["word-classes"])
    #expect(Set(inventory.wordClasses?.map(\.category) ?? []).count == 9)
    let paradigm = try await engine.run(["word-class-forms", "ai", "PRON"])
    #expect(paradigm.wordClassForms?.contains { $0.word == "atij" && $0.features.contains("DAT") } == true)

    let conjunction = try await engine.run(["analyze", "në qoftë se"])
    #expect(conjunction.readings == ["në qoftë se+SCONJ"])
}
