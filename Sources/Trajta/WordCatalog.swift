import Foundation

enum Category: String {
    case noun = "N", adjective = "ADJ", verb = "V"
}

struct CatalogEntry: Identifiable, Sendable {
    let id: WordClassKey
    let title: String
    let detail: String
    let forms: Set<String>
    let searchText: String

    init(_ lemma: String, _ category: String, title: String? = nil, detail: String = "", forms: [String] = []) {
        id = WordClassKey(lemma: lemma, category: category)
        self.title = title ?? lemma
        self.detail = detail
        self.forms = Set(forms + [lemma])
        searchText = WordCatalog.fold(([lemma] + forms).joined(separator: "\n"))
    }
}

struct WordCatalog: Sendable {
    static let categories = ["N", "ADJ", "V", "ARTCL", "PRON", "ADV", "ADP", "CCONJ", "SCONJ",
                             "PART", "NUM", "INTJ", "COMPOUND"]
    let entries: [CatalogEntry]
    let counts: [String: Int]
    private let bySpelling: [String: [Int]]

    init(nouns: [Noun], adjectives: [Adjective], verbs: [Verb], words: [WordClassEntry], compounds: [String]) {
        var rows = nouns.map { CatalogEntry($0.lemma, "N", detail: $0.plural, forms: $0.forms) }
        for adjective in adjectives {
            let linked = zip(["i", "e", "të", "të"], adjective.bodies).map { $0 + " " + $1 }
            let forms = adjective.article == "ART" ? adjective.bodies + linked : adjective.bodies
            rows.append(CatalogEntry(adjective.lemma, "ADJ", title: adjective.citation, forms: forms))
        }
        rows += verbs.map { CatalogEntry($0.lemma, "V", detail: $0.forms.last ?? "", forms: $0.forms) }
        rows += words.map { CatalogEntry($0.lemma, $0.category, forms: $0.forms) }
        rows += compounds.map { CatalogEntry($0, "COMPOUND") }
        rows.sort { $0.id.lemma < $1.id.lemma }
        var index = [String: [Int]]()
        var totals = [String: Int]()
        for (offset, item) in rows.enumerated() {
            totals[item.id.category, default: 0] += 1
            for key in Set(item.forms.map(Self.fold)) {
                index[key, default: []].append(offset)
            }
        }
        entries = rows
        counts = totals
        bySpelling = index
    }

    static func normalize(_ input: String) -> String {
        input.lowercased().replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "ʼ", with: "'")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func fold(_ word: String) -> String {
        word.replacingOccurrences(of: "ë", with: "e").replacingOccurrences(of: "ç", with: "c")
    }

    // Keep accented and unaccented alternatives, putting the actual spelling first.
    func matches(_ input: String, category: String = "", exactOnly: Bool = false) -> [CatalogEntry] {
        let word = Self.normalize(input)
        let key = Self.fold(word)
        func included(_ row: CatalogEntry) -> Bool { category.isEmpty || row.id.category == category }
        if key.isEmpty { return exactOnly ? [] : (category.isEmpty ? entries : entries.filter(included)) }
        let offsets = bySpelling[key] ?? []
        let exact = offsets.map { entries[$0] }.filter(included)
        var result = exact.filter { $0.id.lemma == word }
        result += exact.filter { $0.id.lemma != word && $0.forms.contains(word) }
        result += exact.filter { !$0.forms.contains(word) }
        if exactOnly { return result }

        let skip = Set(offsets)
        var other = [CatalogEntry]()
        for (offset, row) in entries.enumerated() where included(row) && !skip.contains(offset) {
            if row.searchText.hasPrefix(key) { result.append(row) }
            else if row.searchText.contains(key) { other.append(row) }
        }
        return result + other
    }
}
