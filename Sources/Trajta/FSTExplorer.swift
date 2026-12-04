import SwiftUI

struct FSTExplorer: View {
    let sq: Bool
    let engine: Engine
    let catalog: WordCatalog
    let initialWord: String

    @State private var word = ""
    @State private var request = ""
    @State private var traces: [FSTTrace] = []
    @State private var selected = ""
    @State private var step = 0
    @State private var reversed = true
    @State private var failed = false
    @State private var loading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Heading(title: sq ? "Transduktori i emrave" : "Noun transducer",
                        note: sq ? "Ndiq tranzicionet e një leximi nga motori PyFoma."
                                 : "Step through a reading on the PyFoma machine.")
                HStack {
                    TextField(sq ? "Trajta e emrit" : "Noun form", text: $word).onSubmit(submit)
                    Button(sq ? "Gjej rrugët" : "Find paths", action: submit).buttonStyle(.borderedProminent)
                    Button("librat") { word = "librat"; submit() }
                    Button("gra") { word = "gra"; submit() }
                }.controlSize(.large)

                SpellingSuggestions(sq: sq, catalog: catalog, input: word) {
                    word = $0
                    submit()
                }
                if loading {
                    ProgressView()
                } else if failed {
                    Text(sq ? "Kërkimi dështoi. Shkruaj një fjalë të vetme." : "The search failed. Enter a single word.")
                } else if let trace = traces.first(where: { $0.id == selected }) {
                    Picker(sq ? "Leximi" : "Reading", selection: $selected) {
                        ForEach(traces) { Text($0.reading).tag($0.id) }
                    }.onChange(of: selected) { step = 0 }
                    Picker(sq ? "Drejtimi" : "Direction", selection: $reversed) {
                        Text(sq ? "Analizë" : "Analysis").tag(true)
                        Text(sq ? "Gjenerim" : "Generation").tag(false)
                    }.pickerStyle(.segmented).onChange(of: reversed) { step = 0 }
                    path(trace)
                } else if !request.isEmpty {
                    Text(sq ? "S’u gjet rrugë për këtë emër në leksikon." : "No dictionary noun path was found for this form.")
                }
            }.padding(34)
        }
        .onAppear {
            if word.isEmpty { word = initialWord; submit() }
        }
        .task(id: request) {
            guard !request.isEmpty else { return }
            loading = true
            failed = false
            do {
                let reply = try await engine.run(["trace", request])
                guard !Task.isCancelled else { return }
                traces = reply.traces ?? []
                selected = traces.first?.id ?? ""
                step = 0
            } catch {
                guard !Task.isCancelled else { return }
                traces = []
                failed = true
            }
            loading = false
        }
    }

    private func submit() {
        let value = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        request = value
    }

    private func path(_ trace: FSTTrace) -> some View {
        let taken = trace.arcs.prefix(step)
        let input = taken.map { reversed ? $0.surface : $0.lexical }.joined()
        let output = taken.map { reversed ? $0.lexical : $0.surface }.joined()
        return VStack(alignment: .leading, spacing: 14) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        node(0, accepting: false, active: step == 0).id(0)
                        ForEach(Array(trace.arcs.enumerated()), id: \.offset) { index, arc in
                            VStack(spacing: 4) {
                                Text(pair(arc)).font(.system(.caption, design: .monospaced))
                                Image(systemName: "arrow.right").accessibilityHidden(true)
                            }.foregroundStyle(index < step ? Color.teal : Color.secondary)
                                .accessibilityLabel(pair(arc))
                            node(arc.end, accepting: arc.accepting, active: step == index + 1).id(index + 1)
                        }
                    }.padding(12)
                }.onChange(of: step) { proxy.scrollTo(step, anchor: .center) }
            }.background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
            HStack {
                Button(sq ? "Prapa" : "Back") { step -= 1 }.disabled(step == 0)
                Button(sq ? "Hapi tjetër" : "Next step") { step += 1 }.disabled(step == trace.arcs.count)
                    .buttonStyle(.borderedProminent)
                Text("\(step) / \(trace.arcs.count)").monospacedDigit().foregroundStyle(.secondary)
            }
            LabeledContent(sq ? "Hyrja e lexuar" : "Input consumed", value: display(input))
            LabeledContent(sq ? "Dalja e prodhuar" : "Output emitted", value: display(output))
            Text(sq ? "Çdo shigjetë tregon hyrjen / daljen. ε tregon mungesë simboli."
                    : "Every arrow shows input / output. ε denotes an empty symbol.")
                .foregroundStyle(.secondary)
        }
    }

    private func node(_ value: Int, accepting: Bool, active: Bool) -> some View {
        Text("q\(value)").font(.system(.body, design: .monospaced))
            .frame(width: 46, height: 46)
            .background(active ? Color.teal.opacity(0.2) : Color.clear, in: Circle())
            .overlay(Circle().strokeBorder(active ? Color.teal : Color.secondary))
            .overlay { if accepting { Circle().strokeBorder(.secondary).padding(4) } }
            .accessibilityLabel(accepting ? "q\(value), \(sq ? "gjendje pranuese" : "accepting state")" : "q\(value)")
    }

    private func display(_ value: String) -> String { value.isEmpty ? "ε" : value }

    private func pair(_ arc: FSTTrace.Arc) -> String {
        reversed ? "\(display(arc.surface)) / \(display(arc.lexical))"
                 : "\(display(arc.lexical)) / \(display(arc.surface))"
    }
}
