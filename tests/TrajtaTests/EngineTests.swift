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
