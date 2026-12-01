import SwiftUI

struct WordClassesView: View {
    let sq: Bool
    let engine: Engine
    let selection: WordClassKey?
    let analyze: (String) -> Void

    @State private var forms: [WordClassForm] = []
    @State private var formsFailed = false
    @State private var loadingForms = false

    var body: some View {
        WordClassFormsView(sq: sq, selection: selection, forms: forms, loading: loadingForms,
                           failed: formsFailed, analyze: analyze)
            .padding(34)
            .task(id: selection) { await loadForms(selection) }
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
