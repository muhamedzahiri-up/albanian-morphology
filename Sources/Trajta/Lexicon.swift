import SwiftUI

struct Lexicon: View {
    let sq: Bool
    let nouns: [Noun]
    let generate: (String) -> Void
    @State private var filter = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Heading(title: sq ? "Leksikoni" : "Lexicon",
                    note: sq ? "\(nouns.count) emra • Zgjidh një emër për ta lakuar." : "\(nouns.count) nouns • Select a noun to inflect it.")
            TextField(sq ? "Kërko në leksikon" : "Search dictionary", text: $filter).controlSize(.large)
            List(nouns.filter { filter.isEmpty || $0.lemma.localizedStandardContains(filter) }
                .sorted { $0.lemma.localizedStandardCompare($1.lemma) == .orderedAscending }) { noun in
                Button { generate(noun.lemma) } label: {
                    HStack {
                        Text(noun.lemma).bold().frame(maxWidth: .infinity, alignment: .leading)
                        Text(noun.plural).frame(maxWidth: .infinity, alignment: .leading)
                        Text(term(noun.gender, sq)).foregroundStyle(.secondary)
                        Image(systemName: "chevron.right").accessibilityHidden(true)
                    }.padding(.vertical, 5).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }.listStyle(.plain)
        }.padding(34)
    }
}
