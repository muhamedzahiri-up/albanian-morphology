import SwiftUI

struct Analyzer: View {
    let sq: Bool
    let engine: Engine
    let nouns: [Noun]
    @Binding var input: String
    let generate: (String) -> Void
    @State private var query = ""
    @State private var result = Reply()
    @State private var busy = false
    @State private var failure: EngineError?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Heading(title: sq ? "Analizo një emër" : "Analyze a noun",
                        note: sq ? "Gjej trajtën bazë dhe të gjitha leximet e mundshme." : "Find the dictionary form and every possible reading.")
                HStack {
                    TextField(sq ? "Shkruaj një fjalë" : "Enter a word", text: $input)
                        .font(.title2).onSubmit { query = input }
                    Button(sq ? "Analizo" : "Analyze") { query = input }
                        .buttonStyle(.borderedProminent).disabled(input.isEmpty)
                }.controlSize(.extraLarge)
                HStack {
                    Text(sq ? "Provo" : "Try").foregroundStyle(.secondary)
                    ForEach(["librat", "djemtë", "vajzave", "shtëpinë", "raketat"], id: \.self) { word in
                        Button(word) { input = word; query = word }
                    }
                }
                Divider()
                if busy { ProgressView() }
                else if let failure {
                    Text(failure == .invalid
                         ? (sq ? "Shkruaj vetëm një fjalë me deri në 64 shkronja." : "Use a single word of up to 64 letters.")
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
                    ForEach(rows, id: \.self) { reading in
                        let tags = reading.components(separatedBy: "+")
                        if tags.count == 5 {
                            HStack(spacing: 16) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tags[0]).font(.title2.bold())
                                    if known, let noun = nouns.first(where: { $0.lemma == tags[0] }) {
                                        Text(term(noun.gender, sq)).foregroundStyle(.secondary)
                                    }
                                }.frame(width: 145, alignment: .leading)
                                ForEach(2..<5, id: \.self) { i in
                                    Text(term(tags[i], sq)).frame(maxWidth: .infinity, alignment: .leading)
                                }
                                if known {
                                    Button { generate(tags[0]) } label: {
                                        Label(sq ? "Lako" : "Inflect", systemImage: "arrow.right")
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
