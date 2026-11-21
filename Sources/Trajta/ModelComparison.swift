import Foundation

struct ModelComparison: Decodable, Sendable {
    struct Result: Decodable, Identifiable, Sendable {
        let model: String
        let forms, hits, topOne, topThree: Int
        let mrr, meanUs: Double
        var id: String { model }
    }

    let trainLemmas, unseenLemmas: Int
    let scores: [Result]
}

struct ReadingRanking: Decodable, Identifiable, Sendable {
    let model: String
    let readings: [String]
    var id: String { model }
}

struct PredictedParadigm: Decodable, Identifiable, Sendable {
    let model, gender, kind, plural: String
    let confidence: Double
    let forms: [Form]
    var id: String { model }
}
