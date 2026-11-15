import SwiftUI

struct Analyzer: View {
    let sq: Bool
    let engine: Engine
    let nouns: [Noun]
    @Binding var input: String
    let generate: (String, Category) -> Void
    let formWord: (String) -> Void
    @State private var query = ""
    @State private var result = Reply()
    @State private var busy = false
    @State private var failure: EngineError?

    private func submit() {
        if input.contains("+") { formWord(input) }
        else { query = input }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Heading(title: sq ? "Analizo një fjalë" : "Analyze a word",
                        note: sq ? "Gjej leximet e mundshme për një emër, mbiemër ose folje." : "Explore all readings of a noun, adjective or verb.")
                HStack {
                    TextField(sq ? "Shkruaj një fjalë" : "Enter a word", text: $input)
                        .font(.title2).onSubmit(submit)
                    Button(sq ? "Analizo" : "Analyze", action: submit)
                        .buttonStyle(.borderedProminent).disabled(input.isEmpty)
                }.controlSize(.extraLarge)
                HStack {
                    Text(sq ? "Provo" : "Try").foregroundStyle(.secondary)
                    ForEach(["librat", "e bukur", "faqezi", "punon", "vesh", "gropat"], id: \.self) { word in
                        Button(word) { input = word; query = word }
                    }
                }
                Divider()
                if busy { ProgressView() }
                else if let failure {
                    Text(failure == .invalid
                         ? (sq ? "Shkruaj një fjalë me deri në 64 shkronja, me ose pa nyjën i, e ose të." : "Enter up to 64 letters, optionally preceded by i, e or të.")
                         : (sq ? "Gabim gjatë ekzekutimit të Python." : "Python could not run the query."))
                } else if result.source == "none" {
                    Text(sq ? "Pa përputhje për “\(query)”." : "No match for “\(query)”.")
                } else if let rows = result.readings {
                    let known = result.source == "dictionary"
                    HStack {
                        Text(query).font(.title.bold())
                        Spacer()
                        Label(known ? (sq ? "Nga leksikoni" : "Dictionary") : (sq ? "Hamendësime" : "Rule-based guesses"),
                              systemImage: known ? "book.closed" : "questionmark.circle")
                            .foregroundStyle(known ? Color.teal : Color.orange)
                    }
                    if let compounds = result.compounds {
                        ForEach(compounds) { item in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.expression).font(.title2.bold())
                                    Text(compoundRule(item, sq)).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button { formWord(item.word) } label: {
                                    Label(sq ? "Fjalëformimi" : "Word formation", systemImage: "arrow.right")
                                }
                            }
                            Divider()
                        }
                    }
                    ForEach(rows, id: \.self) { reading in
                        let tags = reading.components(separatedBy: "+")
                        if tags.count == 5, let category = Category(rawValue: tags[1]) {
                            HStack(spacing: 16) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tags[0]).font(.title2.bold())
                                    if known, tags[1] == "N", let noun = nouns.first(where: { $0.lemma == tags[0] }) {
                                        Text(term("N", sq) + " · " + term(noun.gender, sq))
                                            .font(.callout).foregroundStyle(.secondary)
                                    } else {
                                        Text(term(tags[1], sq)).font(.callout).foregroundStyle(.secondary)
                                    }
                                }.frame(width: 145, alignment: .leading)
                                ForEach(2..<5, id: \.self) { i in
                                    Text(term(tags[i], sq)).frame(maxWidth: .infinity, alignment: .leading)
                                }
                                if known {
                                    Button { generate(tags[0], category) } label: {
                                        Label(sq ? "Gjenero" : "Inflect", systemImage: "arrow.right")
                                    }
                                }
                            }.font(.title3).textSelection(.enabled)
                            Divider()
                        }
                    }
                }
            }.padding(34)
        }
        .onAppear { query = input }
        .task(id: query) {
            guard !query.isEmpty else { return }
            busy = true
            failure = nil
            do {
                let reply = try await engine.run(["analyze", query])
                guard !Task.isCancelled else { return }
                result = reply
            } catch {
                guard !Task.isCancelled else { return }
                failure = error as? EngineError ?? .failed
            }
            busy = false
        }
    }
}
