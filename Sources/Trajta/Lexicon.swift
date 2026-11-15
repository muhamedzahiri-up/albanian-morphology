import SwiftUI

enum Category: String, CaseIterable {
    case noun = "N", adjective = "ADJ", verb = "V"
}

struct CategoryPicker: View {
    let sq: Bool
    @Binding var category: Category

    var body: some View {
        Picker(sq ? "Kategoria" : "Category", selection: $category) {
            Text(sq ? "Emra" : "Nouns").tag(Category.noun)
            Text(sq ? "Mbiemra" : "Adjectives").tag(Category.adjective)
            Text(sq ? "Folje" : "Verbs").tag(Category.verb)
        }.pickerStyle(.segmented).labelsHidden().controlSize(.large).frame(width: 358)
    }
}

struct Lexicon: View {
    let sq: Bool
    let nouns: [Noun]
    let adjectives: [Adjective]
    let verbs: [Verb]
    @Binding var category: Category
    let generate: (String, Category) -> Void
    @State private var filter = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Heading(title: sq ? "Leksikoni" : "Lexicon",
                    note: sq ? "\(nouns.count) emra  •  \(adjectives.count) mbiemra  •  \(verbs.count) folje"
                             : "\(nouns.count) nouns  •  \(adjectives.count) adjectives  •  \(verbs.count) verbs")
            CategoryPicker(sq: sq, category: $category)
            switch category {
            case .verb:
                VerbList(sq: sq, verbs: verbs) { generate($0, .verb) }
            case .adjective:
                AdjectiveList(sq: sq, adjectives: adjectives) { generate($0, .adjective) }
            case .noun:
                TextField(sq ? "Kërko një emër" : "Search nouns", text: $filter).controlSize(.large)
                List(nouns.filter { filter.isEmpty || $0.lemma.localizedStandardContains(filter)
                    || $0.plural.localizedStandardContains(filter) }) { noun in
                    Button { generate(noun.lemma, .noun) } label: {
                        HStack {
                            Text(noun.lemma).bold().frame(maxWidth: .infinity, alignment: .leading)
                            Text(noun.plural).frame(maxWidth: .infinity, alignment: .leading)
                            Text(term(noun.gender, sq)).foregroundStyle(.secondary)
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        }.padding(.vertical, 5).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }.listStyle(.plain)
            }
        }.padding(34)
    }
}
