import SwiftUI

struct Generator: View {
    let sq: Bool
    let engine: Engine
    let nouns: [Noun]
    @Binding var lemma: String
    let analyze: (String) -> Void
    @State private var number = "SG"
    @State private var forms: [Form]?
    @State private var failed = false
    @State private var choosing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 23) {
                Heading(title: sq ? "Lakimi i emrit" : "Noun declension",
                        note: sq ? "Zgjidh një trajtë për ta analizuar." : "Choose any form to see its analyses.")
                HStack {
                    Text(sq ? "Emri" : "Noun")
                    Button { choosing = true } label: {
                        HStack {
                            Text(lemma).lineLimit(1)
                            Spacer()
                            Image(systemName: "magnifyingglass")
                        }.frame(width: 214)
                    }
                    .popover(isPresented: $choosing) {
                        NounSearch(sq: sq, nouns: nouns) { selection in
                            lemma = selection
                            choosing = false
                        }
                    }
                    Spacer()
                    Picker(sq ? "Numri" : "Number", selection: $number) {
                        Text(term("SG", sq)).tag("SG")
                        Text(term("PL", sq)).tag("PL")
                    }.pickerStyle(.segmented).labelsHidden().frame(width: 230)
                }.controlSize(.large)
                if failed {
                    Text(sq ? "Gjenerimi dështoi." : "Generation failed.")
                } else if let forms {
                    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 16) {
                        GridRow {
                            Text(sq ? "Rasa" : "Case").frame(maxWidth: .infinity, alignment: .leading)
                            ForEach(["NDEF", "DEF"], id: \.self) { key in
                                Text(term(key, sq)).frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }.foregroundStyle(.secondary)
                        Divider()
                        ForEach(["NOM", "ACC", "GEN", "DAT", "ABL"], id: \.self) { key in
                            GridRow {
                                Text(term(key, sq)).font(.headline)
                                ForEach(["NDEF", "DEF"], id: \.self) { mark in
                                    if let form = forms.first(where: { $0.features == [key, number, mark] }) {
                                        Button(form.word) { analyze(form.word) }.buttonStyle(.link).font(.title3)
                                    }
                                }
                            }
                            Divider()
                        }
                    }
                } else { ProgressView() }
            }.padding(34)
        }
        .task(id: lemma) {
            forms = nil
            failed = false
            do {
                let reply = try await engine.run(["generate", lemma])
                if !Task.isCancelled { forms = reply.forms }
            } catch { if !Task.isCancelled { failed = true } }
        }
    }
}

private struct NounSearch: View {
    let sq: Bool
    let nouns: [Noun]
    let choose: (String) -> Void
    @State private var query = ""
    @FocusState private var searching: Bool

    var body: some View {
        let prefix = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let results = Array(nouns.lazy.filter { prefix.isEmpty ||
            $0.lemma.range(of: prefix, options: [.anchored, .caseInsensitive, .diacriticInsensitive]) != nil
        }.prefix(50))
        VStack(alignment: .leading) {
            TextField(sq ? "Shkruaj fillimin e emrit" : "Type the start of a noun", text: $query)
                .focused($searching)
                .onSubmit { if let first = results.first { choose(first.lemma) } }
            if results.isEmpty {
                ContentUnavailableView(sq ? "Nuk u gjet asnjë emër" : "No nouns found", systemImage: "magnifyingglass")
            } else {
                List(results) { noun in
                    Button { choose(noun.lemma) } label: {
                        HStack {
                            Text(noun.lemma).bold()
                            Spacer()
                            Text(noun.plural).foregroundStyle(.secondary)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }.listStyle(.plain).id(prefix)
            }
        }.padding().frame(width: 355, height: 360)
            .onAppear { searching = true }
    }
}
