import Foundation

struct WordClassKey: Hashable, Sendable {
    let lemma, category: String
}

struct WordClassEntry: Decodable, Identifiable, Sendable {
    let lemma, category: String
    let count: Int
    let forms: [String]
    var id: WordClassKey { WordClassKey(lemma: lemma, category: category) }
}

struct WordClassForm: Decodable, Identifiable, Sendable {
    let word: String
    let features: [String]
    var id: String { ([word] + features).joined(separator: "+") }
}
