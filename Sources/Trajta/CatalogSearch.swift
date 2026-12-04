import SwiftUI

struct CatalogSearch: View {
    let sq: Bool
    let catalog: WordCatalog
    var browsing = false
    let open: (WordClassKey) -> Void
    let analyze: (String) -> Void

    @State private var text = ""
    @State private var category = ""
    @State private var editing = false
    @State private var alternatives: [CatalogEntry] = []
    @FocusState private var focused: Bool

    private var normalized: String { WordCatalog.normalize(text) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField(sq ? "Shkruaj fjalën ose trajtën" : "Type a word or inflected form", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .onSubmit(submit)
                    .onChange(of: text) { editing = true }
                Button(sq ? "Hap" : "Open", action: submit)
                    .buttonStyle(.borderedProminent).disabled(normalized.isEmpty)
                if !browsing {
                    Button(editing ? (sq ? "Mbyll listën" : "Hide list") : (sq ? "Shfleto" : "Browse")) {
                        editing.toggle()
                    }
                }
            }.controlSize(.large)
            SpellingSuggestions(sq: sq, catalog: catalog, input: text) { correction in
                text = correction
                focused = true
            }
            if browsing || editing {
                results
            } else if alternatives.count > 1 {
                HStack {
                    Text(sq ? "Leximet" : "Readings").foregroundStyle(.secondary)
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(alternatives) { item in
                                Button(item.title + " · " + term(item.id.category, sq)) { open(item.id) }
                            }
                        }.padding(.vertical, 2)
                    }
                }
            }
        }
        .onAppear { focused = true }
    }

    private var results: some View {
        let rows = catalog.matches(text, category: category)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Picker(sq ? "Klasa" : "Class", selection: $category) {
                    Text(sq ? "Të gjitha klasat" : "All word classes").tag("")
                    ForEach(WordCatalog.categories, id: \.self) { code in
                        Text("\(term(code, sq)) (\(catalog.counts[code, default: 0]))").tag(code)
                    }
                }.frame(maxWidth: 330)
                Spacer()
                Text("\(rows.count) / \(catalog.entries.count)").monospacedDigit().foregroundStyle(.secondary)
            }
            if rows.isEmpty {
                Text(sq ? "S’u gjet përputhje në këtë kërkim." : "No matching entries.")
                if !category.isEmpty {
                    Button(sq ? "Kërko në të gjitha klasat" : "Search all classes") { category = "" }
                }
                Button(sq ? "Provo analizuesin" : "Try the analyzer") { analyze(normalized) }
            } else {
                List(rows) { row in
                    Button { choose(row) } label: {
                        HStack {
                            Text(row.title).bold().frame(maxWidth: .infinity, alignment: .leading)
                            if !row.detail.isEmpty {
                                Text(row.detail).foregroundStyle(.secondary)
                            }
                            Text(term(row.id.category, sq)).frame(width: 180, alignment: .leading)
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        }.padding(.vertical, 4).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
                .listStyle(.plain)
                .id([text, category])
                .frame(minHeight: 115, maxHeight: browsing ? .infinity : 190)
            }
        }
    }

    private func submit() {
        guard !normalized.isEmpty else { return }
        var matches = catalog.matches(text, category: category, exactOnly: true)
        if matches.isEmpty {
            let corrections = catalog.corrections(for: text)
            if corrections.count == 1, let correction = corrections.first {
                matches = catalog.matches(correction, category: category, exactOnly: true)
            }
        }
        guard let first = matches.first else {
            editing = true
            return
        }
        choose(first)
    }

    private func choose(_ row: CatalogEntry) {
        alternatives = catalog.matches(text, category: category, exactOnly: true)
        if !alternatives.contains(where: { $0.id == row.id }) { alternatives = [] }
        editing = false
        focused = false
        if !browsing { category = "" }
        open(row.id)
    }
}
