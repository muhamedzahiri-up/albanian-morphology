import SwiftUI

struct WordClassesView: View {
    let sq: Bool
    let engine: Engine
    @Binding var selection: WordClassKey?
    let analyze: (String) -> Void

    @State private var entries: [WordClassEntry] = []
    @State private var forms: [WordClassForm] = []
    @State private var category = "ARTCL"
    @State private var search = ""
    @State private var listFailed = false
    @State private var formsFailed = false
    @State private var loadingForms = false

    private let categories = ["ARTCL", "PRON", "ADV", "ADP", "CCONJ", "SCONJ", "PART", "NUM", "INTJ"]

    private var filtered: [WordClassEntry] {
        entries.filter { entry in
            entry.category == category && (search.isEmpty || entry.lemma.localizedStandardContains(search))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Heading(title: sq ? "Klasat e fjalëve" : "Word classes",
                    note: sq ? "Shfleto lemat, analizat dhe trajtat e regjistruara për secilën klasë."
                             : "Browse the lemmas, readings and forms recorded for each class.")
            if listFailed {
                Text(sq ? "Leksikoni nuk u ngarkua." : "The lexicon could not be loaded.")
            } else if entries.isEmpty {
                ProgressView()
            } else {
                HStack(alignment: .top, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker(sq ? "Klasa" : "Word class", selection: $category) {
                            ForEach(categories, id: \.self) { Text(term($0, sq)).tag($0) }
                        }.labelsHidden()
                        TextField(sq ? "Kërko në këtë klasë" : "Search this class", text: $search)
                        List(filtered, selection: $selection) { entry in
                            HStack {
                                Text(entry.lemma)
                                Spacer()
                                Text(entry.count, format: .number).foregroundStyle(.secondary)
                            }.tag(entry.id)
                        }.listStyle(.inset)
                    }.frame(minWidth: 190, idealWidth: 230, maxWidth: 260)
                    Divider()
                    WordClassFormsView(sq: sq, selection: selection, forms: forms, loading: loadingForms,
                                       failed: formsFailed, analyze: analyze)
                }
            }
        }
        .padding(34)
        .onChange(of: category) {
            search = ""
            if selection?.category != category {
                selection = entries.first(where: { $0.category == category })?.id
            }
        }
        .task { await loadInventory() }
        .task(id: selection) { await loadForms(selection) }
    }

    private func loadInventory() async {
        if let selection { category = selection.category }
        do {
            let result = try await engine.run(["word-classes"])
            try Task.checkCancellation()
            entries = (result.wordClasses ?? []).sorted { $0.lemma.localizedStandardCompare($1.lemma) == .orderedAscending }
            if selection == nil {
                selection = entries.first(where: { $0.category == category })?.id
            }
        } catch {
            if !Task.isCancelled { listFailed = true }
        }
    }

    private func loadForms(_ key: WordClassKey?) async {
        forms = []
        formsFailed = false
        loadingForms = false
        guard let key else { return }
        loadingForms = true
        do {
            let result = try await engine.run(["word-class-forms", key.lemma, key.category])
            try Task.checkCancellation()
            forms = result.wordClassForms ?? []
        } catch {
            if Task.isCancelled { return }
            formsFailed = true
        }
        loadingForms = false
    }
}
