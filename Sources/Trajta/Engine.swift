import Foundation

struct Noun: Decodable, Identifiable, Sendable {
    let lemma, gender, kind, plural, stem: String
    let forms: [String]
    var id: String { lemma }
}

struct Adjective: Decodable, Identifiable, Sendable {
    let lemma, article: String
    let bodies: [String]
    var id: String { lemma }
    var citation: String { article == "ART" ? "i " + lemma : lemma }
}

struct Verb: Decodable, Identifiable, Sendable {
    let lemma: String
    let forms: [String]
    var id: String { lemma }
}

struct Compound: Decodable, Identifiable, Sendable {
    enum Evidence: String, Decodable, Sendable {
        case uniparser, wordlist, rule
    }

    let word, left, right, category: String
    let evidence: Evidence
    var id: String { [left, right, category].joined(separator: "+") }
    var expression: String { left + " + " + right }
}

struct Form: Decodable, Identifiable, Sendable {
    let features: [String]
    let word: String
    var id: String { features.joined(separator: "+") }
}

struct Score: Decodable, Sendable {
    let forms, answered, hits, exact, matched, expected, proposed, generated, correct: Int
    var accuracy: Double { Double(exact) / Double(forms) }
}

struct Metrics: Decodable, Sendable {
    struct Timing: Decodable, Sendable { let medianUs: Double }
    struct Expansion: Decodable, Sendable {
        let imported, tested, rows, correct, exactParadigms: Int
    }
    struct Agreement: Decodable, Sendable {
        let lemmas, articulated, eligible, covered, correct, hits: Int
    }
    struct Conjugation: Decodable, Sendable {
        let lemmas, tested, rows, correct, forms, exact, hits: Int
    }
    let verbs: Conjugation
    let adjectives: Agreement
    let expansion: Expansion
    let baseline, enhanced, unseen: Score
    let benchmark: Timing
    let lexicon, referenceLemmas, unseenLemmas: Int
}

struct Reply: Decodable, Sendable {
    var compoundWords: [String]?
    var wordClasses: [WordClassEntry]?
    var wordClassForms: [WordClassForm]?
    var contextTokens: [ContextToken]?
    var contextReport: ContextReport?
    var comparison: ModelComparison?
    var rankings: [ReadingRanking]?
    var paradigms: [PredictedParadigm]?
    var traces: [FSTTrace]?
    var nouns: [Noun]?
    var adjectives: [Adjective]?
    var verbs: [Verb]?
    var compounds: [Compound]?
    var compoundCount: Int?
    var metrics: Metrics?
    var readings: [String]?
    var forms: [Form]?
    var source: String?
}

enum EngineError: Error, Equatable { case unavailable, invalid, failed }

actor Engine {
    private let root: URL
    init(root: URL = Engine.findRoot()) { self.root = root }

    static func findRoot() -> URL {
        for start in [Bundle.main.bundleURL, URL(fileURLWithPath: FileManager.default.currentDirectoryPath)] {
            var url = start
            for _ in 0..<10 {
                if FileManager.default.fileExists(atPath: url.appending(path: "morphology/cli.py").path) {
                    return url
                }
                url.deleteLastPathComponent()
            }
        }
        return Bundle.main.bundleURL
    }

    func loadCatalog() throws -> (Reply, WordCatalog) {
        let reply = try run(["summary"])
        guard let nouns = reply.nouns, let adjectives = reply.adjectives, let verbs = reply.verbs,
              let words = reply.wordClasses, let compounds = reply.compoundWords else {
            throw EngineError.failed
        }
        return (reply, WordCatalog(nouns: nouns, adjectives: adjectives, verbs: verbs,
                                   words: words, compounds: compounds))
    }

    func run(_ args: [String]) throws -> Reply {
        let python = root.appending(path: ".venv/bin/python")
        guard FileManager.default.isExecutableFile(atPath: python.path) else { throw EngineError.unavailable }
        let task = Process()
        let pipe = Pipe()
        task.currentDirectoryURL = root
        task.executableURL = python
        task.arguments = ["-E", "-s", "-X", "utf8", "-m", "morphology.cli"] + args
        task.standardOutput = pipe
        try task.run()
        let data = try pipe.fileHandleForReading.readToEnd() ?? Data()
        task.waitUntilExit()
        if task.terminationStatus == 2 { throw EngineError.invalid }
        guard task.terminationStatus == 0 else { throw EngineError.failed }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        var reply = try decoder.decode(Reply.self, from: data)
        reply.nouns?.sort { $0.lemma.localizedStandardCompare($1.lemma) == .orderedAscending }
        reply.adjectives?.sort { $0.lemma.localizedStandardCompare($1.lemma) == .orderedAscending }
        reply.verbs?.sort { $0.lemma.localizedStandardCompare($1.lemma) == .orderedAscending }
        return reply
    }
}
