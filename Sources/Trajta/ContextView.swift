import SwiftUI

struct ContextView: View {
    let sq: Bool
    let engine: Engine
    let catalog: WordCatalog

    @State private var sentence = "Më dhemb një vesh."
    @State private var request = "Më dhemb një vesh."
    @State private var reply: Reply?
    @State private var selected: Int?
    @State private var failed = false
    @State private var loading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Heading(title: sq ? "Analiza në fjali" : "Sentence analysis",
                        note: sq ? "Modeli neural rendit leximet e PyFoma-s sipas fjalëve përreth."
                                 : "A neural model ranks PyFoma readings using neighboring words.")
                HStack {
                    TextField(sq ? "Fjali në shqip" : "Albanian sentence", text: $sentence).onSubmit { submit(sentence) }
                    Button(sq ? "Analizo" : "Analyze") { submit(sentence) }.buttonStyle(.borderedProminent)
                }.controlSize(.large)
                SpellingSuggestions(sq: sq, catalog: catalog, input: sentence) {
                    submit($0)
                }
                HStack {
                    ForEach(["Më dhemb një vesh.", "Unë vesh një këmishë.", "Unë lexoj librat."], id: \.self) { sample in
                        Button(sample) { submit(sample) }
                    }
                }
                if loading {
                    ProgressView()
                } else if failed {
                    Text(sq ? "Kërkimi dështoi. Provo një fjali deri në 80 fjalë e shenja pikësimi."
                            : "The search failed. Try up to 80 words and punctuation tokens.")
                } else if let reply, let tokens = reply.contextTokens {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(tokens) { token in
                                Button(token.word) { selected = token.id }
                                    .buttonStyle(.bordered)
                                    .tint(selected == token.id ? .teal : .secondary)
                                    .accessibilityAddTraits(selected == token.id ? .isSelected : [])
                            }
                        }.padding(.vertical, 2)
                    }
                    if let token = tokens.first(where: { $0.id == selected }) {
                        readings(token)
                    }
                    if let report = reply.contextReport {
                        Divider()
                        Text(sq ? "Testi UD Albanian-STAF" : "UD Albanian-STAF test split").font(.headline)
                        Text(sq ? "Rezultatet për kategorinë dhe rasën e emrit në \(report.eligible) raste ku FST-ja dha të paktën një kandidat të saktë dhe kandidatë nga kategori ose rasa të ndryshme."
                                : "Part-of-speech and noun case results on \(report.eligible) cases with a correct FST candidate and competing categories or cases.")
                            .foregroundStyle(.secondary)
                        LabeledContent(sq ? "Me kontekst" : "With context", value: "\(report.contextual) / \(report.eligible)")
                        LabeledContent(sq ? "Sipas frekuencave të trajnimit" : "Training frequency baseline", value: "\(report.prior) / \(report.eligible)")
                    }
                }
            }.padding(34)
        }
        .task(id: request) {
            loading = true
            failed = false
            do {
                let result = try await engine.run(["context", request])
                guard !Task.isCancelled else { return }
                reply = result
                let categoryAmbiguity = result.contextTokens?.first { token in
                    Set(token.readings.compactMap { $0.split(separator: "+").dropFirst().first }).count > 1
                }
                selected = categoryAmbiguity?.id ?? result.contextTokens?.last(where: { !$0.readings.isEmpty })?.id
                    ?? result.contextTokens?.first?.id
            } catch {
                guard !Task.isCancelled else { return }
                reply = nil
                failed = true
            }
            loading = false
        }
    }

    private func submit(_ text: String) {
        sentence = text
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { request = value }
    }

    @ViewBuilder private func readings(_ token: ContextToken) -> some View {
        Text(token.word).font(.title2.bold())
        if token.readings.isEmpty {
            Text(sq ? "FST-ja nuk gjeti lexim në leksikon." : "The FST found no dictionary reading.")
                .foregroundStyle(.secondary)
        } else {
            ForEach(token.readings, id: \.self) { reading in
                let best = token.preferred.contains(reading)
                LabeledContent(reading.split(separator: "+").map { term(String($0), sq) }.joined(separator: " · ")) {
                    if best { Text(sq ? "I renditur i pari" : "Top-ranked").foregroundStyle(.teal) }
                }.textSelection(.enabled)
            }
        }
    }
}
