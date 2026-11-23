import Foundation

struct ContextToken: Decodable, Identifiable, Sendable {
    let token: Int
    let word: String
    let readings, preferred: [String]
    var id: Int { token }
}

struct ContextReport: Decodable, Sendable {
    let trainTokens, tokens, labelCorrect, eligible, contextual, prior: Int
}
