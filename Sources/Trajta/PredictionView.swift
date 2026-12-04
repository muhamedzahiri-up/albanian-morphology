import Charts
import SwiftUI

struct PredictionView: View {
    let sq: Bool
    let engine: Engine
    let catalog: WordCatalog

    @State private var word = "pohimet"
    @State private var request = "pohimet"
    @State private var prediction: Reply?
    @State private var report: ModelComparison?
    @State private var predictionFailed = false
    @State private var reportFailed = false
    @State private var loading = false
    @State private var firstOnly = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Heading(title: sq ? "Krahasimi i modeleve" : "Model comparison",
                        note: sq ? "Renditja e analizave për emra jashtë fjalorit."
                                 : "Ranking analyses for nouns outside the dictionary.")
                if let report {
                    comparison(report)
                } else if reportFailed {
                    Text(sq ? "Raporti i eksperimentit s’u ngarkua." : "The experiment report could not be loaded.")
                } else {
                    ProgressView()
                }
                Divider()
                Text(sq ? "Provo një formë" : "Try a word form").font(.title2.bold())
                HStack {
                    TextField(sq ? "Forma" : "Word form", text: $word).onSubmit(submit)
                    Button(sq ? "Krahaso" : "Compare", action: submit).buttonStyle(.borderedProminent)
                        .disabled(word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }.controlSize(.large)
                SpellingSuggestions(sq: sq, catalog: catalog, input: word) {
                    word = $0
                    submit()
                }
                if loading {
                    ProgressView()
                } else if predictionFailed {
                    Text(sq ? "Kërkimi dështoi. Shkruaj një fjalë të vetme." : "The lookup failed. Enter a single word.")
                } else if let prediction {
                    predictions(prediction)
                }
            }.padding(34)
        }
        .task {
            do { report = try await engine.run(["compare-models"]).comparison }
            catch { reportFailed = true }
        }
        .task(id: request) {
            loading = true
            predictionFailed = false
            do {
                let reply = try await engine.run(["predict-noun", request])
                guard !Task.isCancelled else { return }
                prediction = reply
            } catch {
                guard !Task.isCancelled else { return }
                prediction = nil
                predictionFailed = true
            }
            loading = false
        }
    }

    private func submit() {
        let value = word.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { request = value }
    }

    private func name(_ model: String) -> String {
        switch model {
        case "rules": sq ? "Rregullat" : "Rules"
        case "logistic": sq ? "Regresion logjistik + rregullat" : "Logistic regression + rules"
        default: sq ? "Rrjet neural + rregullat" : "Neural network + rules"
        }
    }

    private func comparison(_ report: ModelComparison) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(sq ? "\(report.trainLemmas) lema në trajnim • \(report.unseenLemmas) lema të rezervuara për testim"
                    : "\(report.trainLemmas) training lemmas • \(report.unseenLemmas) held-out lemmas")
                .foregroundStyle(.secondary)
            Picker(sq ? "Pozita" : "Rank", selection: $firstOnly) {
                Text(sq ? "Leximi i parë" : "Top 1").tag(true)
                Text(sq ? "Tre leximet e para" : "Top 3").tag(false)
            }.pickerStyle(.segmented).frame(maxWidth: 330)
            Chart(report.scores) { result in
                let score = Double(firstOnly ? result.topOne : result.topThree) / Double(result.forms)
                BarMark(x: .value("Rate", score), y: .value("Model", name(result.model)))
                    .foregroundStyle(result.model == "rules" ? Color.secondary : Color.teal)
                    .annotation(position: .trailing) { Text(score.formatted(.percent.precision(.fractionLength(1)))) }
            }.chartXScale(domain: 0...1).frame(height: 150)
            ForEach(report.scores) { result in
                LabeledContent(name(result.model),
                               value: "MRR \(result.mrr.formatted(.number.precision(.fractionLength(3)))) · \(result.meanUs.formatted(.number.precision(.fractionLength(1)))) µs")
            }
            if let first = report.scores.first {
                Text(sq ? "Një lexim i saktë ekziston mes kandidatëve në \(first.hits)/\(first.forms) forma. Koha mat vetëm renditjen."
                        : "A correct candidate exists for \(first.hits)/\(first.forms) forms. Timing covers ranking only.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private func predictions(_ reply: Reply) -> some View {
        if reply.source == "dictionary" {
            Text(sq ? "Leksikoni ka lexime për \(request)." : "The dictionary has readings for \(request).").font(.headline)
            ForEach(reply.readings ?? [], id: \.self) { Text($0).monospaced().textSelection(.enabled) }
        } else {
            ForEach(reply.rankings ?? []) { ranking in
                DisclosureGroup(name(ranking.model)) {
                    if ranking.readings.isEmpty {
                        Text(sq ? "Pa kandidatë nga rregullat." : "No rule-based candidates.")
                    }
                    ForEach(ranking.readings, id: \.self) { Text($0).monospaced().textSelection(.enabled) }
                }
                if let first = ranking.readings.first { Text(first).monospaced().foregroundStyle(.secondary) }
            }
            if let paradigms = reply.paradigms, !paradigms.isEmpty {
                Text(sq ? "Nëse ‘\(request)’ është lemë" : "If ‘\(request)’ is a lemma").font(.title2.bold())
                ForEach(paradigms) { item in
                    DisclosureGroup(name(item.model) + " · " + term(item.gender, sq) + " · " + item.plural) {
                        ForEach(item.forms) { form in
                            LabeledContent(form.features.map { term($0, sq) }.joined(separator: " · "), value: form.word)
                        }
                    }
                }
                Text(sq ? "Trajtat janë propozime sipas klasës së parashikuar."
                        : "The forms are hypotheses generated from the predicted class.").foregroundStyle(.secondary)
            }
        }
    }
}
