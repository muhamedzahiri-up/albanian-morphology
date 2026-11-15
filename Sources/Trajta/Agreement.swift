import SwiftUI

struct AdjectiveList: View {
    let sq: Bool
    let adjectives: [Adjective]
    let choose: (String) -> Void
    @State private var query = ""
    @FocusState private var focused: Bool

    private var matches: [Adjective] {
        guard let last = query.lowercased().split(whereSeparator: \.isWhitespace).last else { return adjectives }
        let text = String(last)
        var exact = [Adjective]()
        var partial = [Adjective]()
        for item in adjectives {
            if item.bodies.contains(text) { exact.append(item) }
            else if item.bodies.contains(where: { $0.localizedStandardContains(text) }) { partial.append(item) }
        }
        return exact + partial
    }

    var body: some View {
        let rows = matches
        TextField(sq ? "Kërko një mbiemër ose trajtë" : "Find an adjective or form", text: $query)
            .controlSize(.large).focused($focused)
            .onSubmit { if let first = rows.first { choose(first.lemma) } }
            .onAppear { focused = true }
        if rows.isEmpty {
            ContentUnavailableView(sq ? "Nuk u gjet asnjë mbiemër" : "No adjectives found",
                                   systemImage: "magnifyingglass")
        } else {
            List(rows) { item in
                Button { choose(item.lemma) } label: {
                    HStack {
                        Text(item.citation).bold()
                        Spacer()
                        Text(term(item.article, sq)).foregroundStyle(.secondary)
                        Image(systemName: "chevron.right").accessibilityHidden(true)
                    }.padding(.vertical, 4).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }.listStyle(.plain).id(query)
        }
    }
}

struct Agreement: View {
    let sq: Bool
    let engine: Engine
    let adjectives: [Adjective]
    @Binding var lemma: String
    let analyze: (String) -> Void
    @State private var choosing = false
    @State private var forms: [Form]?
    @State private var failed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Heading(title: sq ? "Përshtatja e mbiemrit" : "Adjective agreement",
                        note: sq ? "Zgjidh një trajtë për ta analizuar." : "Select a form to see all its readings.")
                if let entry = adjectives.first(where: { $0.lemma == lemma }) {
                    HStack(spacing: 14) {
                        Button { choosing = true } label: {
                            HStack {
                                Text(entry.citation).lineLimit(1)
                                Spacer()
                                Image(systemName: "magnifyingglass")
                            }.frame(width: 230)
                        }.controlSize(.large)
                        .popover(isPresented: $choosing) {
                            VStack {
                                AdjectiveList(sq: sq, adjectives: adjectives) { word in
                                    lemma = word
                                    choosing = false
                                }
                            }.padding().frame(width: 360, height: 360)
                        }
                        Text(term(entry.article, sq)).foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Text(sq ? "Provo" : "Try").foregroundStyle(.secondary)
                    ForEach(["bukur", "madh", "ri", "shqiptar", "blu"], id: \.self) { word in
                        Button(word) { lemma = word }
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
