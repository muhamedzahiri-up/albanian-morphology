import SwiftUI

struct Agreement: View {
    let sq: Bool
    let engine: Engine
    let adjectives: [Adjective]
    let lemma: String
    let analyze: (String) -> Void
    @State private var forms: [Form]?
    @State private var failed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Heading(title: sq ? "Përshtatja e mbiemrit" : "Adjective agreement",
                        note: sq ? "Zgjidh një trajtë për ta analizuar." : "Select a form to see all its readings.")
                if let entry = adjectives.first(where: { $0.lemma == lemma }) {
                    HStack(spacing: 14) {
                        Text(entry.citation).font(.title2.bold()).textSelection(.enabled)
                        Text(term(entry.article, sq)).foregroundStyle(.secondary)
                    }
                }
                if failed {
                    Text(sq ? "Gjenerimi dështoi." : "Generation failed.")
                } else if let forms {
                    agreementGrid(forms)
                    Text(sq ? "Trajtat vlejnë për emra të pashquar në rasën emërore. Nyja mund të ndryshojë sipas kontekstit."
                         : "Forms assume an indefinite noun in the nominative. The linker can change in other contexts.")
                        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                } else { ProgressView() }
            }.padding(34)
        }
        .task(id: lemma) {
            failed = false
            forms = nil
            do {
                let reply = try await engine.run(["generate-adjective", lemma])
                guard !Task.isCancelled else { return }
                forms = reply.forms
                failed = forms?.count != 4
            } catch { if !Task.isCancelled { failed = true } }
        }
    }

    private func agreementGrid(_ rows: [Form]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 16) {
            GridRow {
                Text(sq ? "Gjinia" : "Gender").frame(maxWidth: .infinity, alignment: .leading)
                ForEach(["SG", "PL"], id: \.self) { number in
                    Text(term(number, sq)).frame(maxWidth: .infinity, alignment: .leading)
                }
            }.foregroundStyle(.secondary)
            Divider()
            ForEach(["M", "F"], id: \.self) { gender in
                GridRow {
                    Text(term(gender, sq)).font(.headline)
                    ForEach(["SG", "PL"], id: \.self) { number in
                        if let form = rows.first(where: { $0.features == [gender, number] }) {
                            Button(form.word) { analyze(form.word) }.buttonStyle(.link).font(.title3)
                        }
                    }
                }
                Divider()
            }
        }
    }
}
