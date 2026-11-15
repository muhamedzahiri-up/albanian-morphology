import SwiftUI

struct VerbList: View {
    let sq: Bool
    let verbs: [Verb]
    let choose: (String) -> Void
    @State private var query = ""
    @FocusState private var focused: Bool

    private var matches: [Verb] {
        let word = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !word.isEmpty else { return verbs }
        var exact = [Verb]()
        var related = [Verb]()
        var partial = [Verb]()
        for verb in verbs {
            if verb.lemma == word { exact.append(verb) }
            else if verb.forms.contains(word) { related.append(verb) }
            else if verb.lemma.localizedStandardContains(word) { partial.append(verb) }
        }
        return exact + related + partial
    }

    var body: some View {
        let rows = matches
        TextField(sq ? "Kërko një folje ose trajtë, p.sh. erdha" : "Find a verb or form, e.g. erdha", text: $query)
            .controlSize(.large).focused($focused)
            .onSubmit { if let first = rows.first { choose(first.lemma) } }
            .onAppear { focused = true }
        if rows.isEmpty {
            ContentUnavailableView(sq ? "Nuk u gjet asnjë folje" : "No verbs found",
                                   systemImage: "magnifyingglass")
        } else {
            List(rows) { verb in
                Button { choose(verb.lemma) } label: {
                    HStack {
                        Text(verb.lemma).bold()
                        Spacer()
                        if verb.forms.count == 18 {
                            Text(verb.forms[6] + "  ·  " + verb.forms[12]).foregroundStyle(.secondary)
                        }
                        Image(systemName: "chevron.right").accessibilityHidden(true)
                    }.padding(.vertical, 4).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }.listStyle(.plain).id(query)
        }
    }
}

struct Conjugation: View {
    let sq: Bool
    let engine: Engine
    let verbs: [Verb]
    @Binding var lemma: String
    let analyze: (String) -> Void
    @State private var choosing = false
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
                HStack(spacing: 10) {
                    Button { choosing = true } label: {
                        HStack {
                            Text(lemma).lineLimit(1)
                            Spacer()
                            Image(systemName: "magnifyingglass")
                        }.frame(width: 192)
                    }.controlSize(.large)
                    .popover(isPresented: $choosing) {
                        VStack {
                            VerbList(sq: sq, verbs: verbs) { word in
                                lemma = word
                                choosing = false
                            }
                        }.padding().frame(width: 395, height: 360)
                    }
                    Spacer()
                    ForEach(["punoj", "jam", "kam", "shkruaj", "vij"], id: \.self) { word in
                        Button(word) { lemma = word }
                    }
                }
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
