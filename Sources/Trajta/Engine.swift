import Foundation

struct Noun: Decodable, Identifiable, Sendable {
    let lemma, gender, kind, plural, stem: String
    var id: String { lemma }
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
    let baseline, enhanced, unseen: Score
    let benchmark: Timing
    let lexicon, unseenLemmas: Int
}

struct Reply: Decodable, Sendable {
    var nouns: [Noun]?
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
        return try decoder.decode(Reply.self, from: data)
    }
}
