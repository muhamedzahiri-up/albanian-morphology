import SwiftUI

struct Conjugation: View {
    let sq: Bool
    let engine: Engine
    let lemma: String
    let analyze: (String) -> Void
    @State private var forms: [Form]?
    @State private var failed = false
    private let tenses = ["PRS", "IPFV", "PST"]
    private let pronouns = ["unë", "ti", "ai / ajo", "ne", "ju", "ata / ato"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 19) {
                Heading(title: sq ? "Zgjedhimi i foljes" : "Verb conjugation",
                        note: sq ? "Dëftore, forma veprore. Zgjidh një trajtë për ta analizuar."
                                 : "Active indicative. Select any form to see its readings.")
                Text(lemma).font(.title2.bold()).textSelection(.enabled)
                if failed {
                    Text(sq ? "Gjenerimi dështoi." : "Generation failed.")
                } else if let forms {
                    table(forms)
                } else { ProgressView() }
            }.padding(34)
        }
        .task(id: lemma) {
            failed = false
            forms = nil
            do {
                let reply = try await engine.run(["generate-verb", lemma])
                guard !Task.isCancelled else { return }
                forms = reply.forms
                failed = forms?.count != 18
            } catch { if !Task.isCancelled { failed = true } }
        }
    }

    private func table(_ rows: [Form]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 13, verticalSpacing: 12) {
            GridRow {
                Text(sq ? "Përemri" : "Pronoun").frame(width: 85, alignment: .leading)
                ForEach(tenses, id: \.self) { tense in
                    Text(term(tense, sq)).frame(maxWidth: .infinity, alignment: .leading)
                }
            }.foregroundStyle(.secondary)
            Divider()
            ForEach(pronouns.indices, id: \.self) { index in
                GridRow {
                    Text(pronouns[index]).font(.headline)
                    ForEach(tenses, id: \.self) { tense in
                        let key = [String(index % 3 + 1), index < 3 ? "SG" : "PL", tense]
                        if let form = rows.first(where: { $0.features == key }) {
                            Button(form.word) { analyze(form.word) }.buttonStyle(.link).font(.title3)
                        }
                    }
                }
                Divider()
            }
        }
    }
}
