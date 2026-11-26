import SwiftUI

struct MorphologyAssistant: View {
    let sq: Bool
    let engine: Engine
    let initialWord: String

    @State private var word = ""
    @State private var question = ""
    @State private var choices: [String] = []
    @State private var model = ""
    @State private var result: String?
    @State private var evidence: Reply?
    @State private var modelListFailed = false
    @State private var answerFailed = false
    @State private var refreshing = false
    @State private var answering = false
    @State private var refresh = 0
    @State private var submission: Submission?

    private struct Submission: Identifiable {
        let id = UUID()
        let word, question, model: String
        let sq: Bool
    }

    private var canSubmit: Bool {
        !model.isEmpty && !word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && word.count <= 80 && question.count <= 1000 && !answering
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Heading(title: sq ? "Asistenti gjuhësor" : "Language assistant",
                        note: sq ? "Kërko një shpjegim të leximeve të PyFoma-s nga një model Ollama."
                                 : "Ask an Ollama model to explain the PyFoma readings.")
                HStack {
                    if !choices.isEmpty {
                        Picker(sq ? "Modeli" : "Model", selection: $model) {
                            ForEach(choices, id: \.self) { Text($0).tag($0) }
                        }
                    }
                    Button(sq ? "Rifresko modelet" : "Refresh models") { refresh += 1 }.disabled(refreshing || answering)
                    if refreshing { ProgressView().controlSize(.small) }
                }
                if modelListFailed || (choices.isEmpty && !refreshing) {
                    Text(sq ? "Hap Ollama-n dhe instalo një model lokal. Pastaj rifresko listën."
                            : "Start Ollama, install a local model, then refresh the list.")
                        .foregroundStyle(.secondary)
                }
                TextField(sq ? "Fjala (p.sh. librave)" : "Word (e.g. librave)", text: $word)
                TextField(sq ? "Pyetja (opsionale)" : "Question (optional)", text: $question, axis: .vertical)
                    .lineLimit(2...5)
                HStack {
                    Button(sq ? "Shpjego" : "Explain", action: submit).buttonStyle(.borderedProminent)
                        .disabled(!canSubmit)
                    if answering {
                        ProgressView().controlSize(.small)
                        Button(sq ? "Anulo" : "Cancel") {
                            submission = nil
                            answering = false
                        }
                    }
                }
                if let evidence {
                    Text(sq ? "Leximet e motorit" : "Engine readings").font(.headline)
                    if evidence.source == "guess" {
                        Text(sq ? "Hamendësime sipas rregullave" : "Rule-based guesses").foregroundStyle(.secondary)
                    }
                    if (evidence.readings ?? []).isEmpty && (evidence.compounds ?? []).isEmpty {
                        Text(sq ? "S’u gjet asnjë lexim." : "No reading found.").foregroundStyle(.secondary)
                    }
                    ForEach(evidence.readings ?? [], id: \.self) { Text($0).monospaced().textSelection(.enabled) }
                    ForEach(evidence.compounds ?? []) { Text($0.expression).textSelection(.enabled) }
                }
                if answerFailed {
                    Text(sq ? "Kërkesa dështoi. Kontrollo fjalën dhe lidhjen me Ollama."
                            : "The request failed. Check the word and the connection to Ollama.")
                        .foregroundStyle(.secondary)
                } else if let result {
                    Divider()
                    Text(sq ? "Shpjegimi i modelit" : "Model explanation").font(.headline)
                    Text(result).textSelection(.enabled)
                }
            }.padding(34)
        }
        .onAppear { if word.isEmpty { word = initialWord } }
        .task(id: refresh) { await reloadModels() }
        .task(id: submission?.id) {
            if let submission { await explain(submission) }
        }
    }

    private func submit() {
        guard canSubmit else { return }
        let query = question.trimmingCharacters(in: .whitespacesAndNewlines)
        submission = Submission(word: word.trimmingCharacters(in: .whitespacesAndNewlines),
                                question: query.isEmpty ? "Explain the possible readings." : query,
                                model: model, sq: sq)
    }

    private func reloadModels() async {
        refreshing = true
        modelListFailed = false
        do {
            choices = try await OllamaClient().models()
            if !choices.contains(model) { model = choices.first ?? "" }
        } catch {
            guard !Task.isCancelled else { return }
            modelListFailed = true
            choices = []
            model = ""
        }
        refreshing = false
    }

    private func explain(_ request: Submission) async {
        answering = true
        answerFailed = false
        evidence = nil
        result = nil
        do {
            let readings = try await engine.run(["analyze", request.word])
            try Task.checkCancellation()
            evidence = readings
            let text = try await OllamaClient().explanation(model: request.model, word: request.word,
                                                            question: request.question, evidence: readings, sq: request.sq)
            try Task.checkCancellation()
            result = text
        } catch {
            guard !Task.isCancelled else { return }
            answerFailed = true
        }
        answering = false
    }
}
