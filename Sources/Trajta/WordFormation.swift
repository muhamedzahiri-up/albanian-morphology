import SwiftUI

func compoundRule(_ item: Compound, _ sq: Bool) -> String {
    let second = term(item.category, sq)
    return term("N", sq) + " + " + second + " → " + second
}

struct WordFormation: View {
    let sq: Bool
    let engine: Engine
    @Binding var input: String
    let analyze: (String) -> Void

    @State private var request = ""
    @State private var reply: Reply?
    @State private var failure: EngineError?
    @State private var busy = false

    private var composing: Bool { input.contains("+") }
    private var trimmed: String { input.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 21) {
                Heading(title: sq ? "Fjalëformimi" : "Word formation",
                        note: sq ? "Bashko dy fjalë me + ose shkruaj një fjalë të përbërë për ta ndarë."
                                 : "Join two words with + or enter a compound to split it.")
                HStack {
                    TextField(sq ? "faqe + zi ose faqezi" : "faqe + zi or faqezi", text: $input)
                        .font(.title2).onSubmit { submit(input) }
                    Button(composing ? (sq ? "Bashko" : "Combine") : (sq ? "Ndaj" : "Split")) {
                        submit(input)
                    }.buttonStyle(.borderedProminent).disabled(trimmed.isEmpty)
                }.controlSize(.extraLarge)
                HStack {
                    Text(sq ? "Provo" : "Try").foregroundStyle(.secondary)
                    ForEach(["faqe + zi", "hekurudhë", "zemër + mirë", "kryeqytet", "robot + zemër"], id: \.self) { sample in
                        Button(sample) { submit(sample) }
                    }
                }
                Divider()
                if trimmed != request {
                    Text(sq ? "Shtyp Enter për të kontrolluar shprehjen." : "Press Return to check your input.")
                        .foregroundStyle(.secondary)
                } else if busy {
                    ProgressView()
                } else if let failure {
                    Text(failure == .invalid
                         ? (sq ? "Përdor një fjalë ose dy pjesë të ndara me +, deri në 64 shkronja gjithsej."
                               : "Enter a word or two parts separated by +, up to 64 letters in total.")
                         : (sq ? "Motori nuk u përgjigj. Provo përsëri." : "The engine did not respond. Try again."))
                } else if let reply {
                    results(reply)
                }
            }.padding(34)
        }
        .onAppear { request = trimmed }
        .task(id: request) {
            guard !request.isEmpty else { return }
            busy = true
            failure = nil
            reply = nil
            do {
                let action = request.contains("+") ? "compose" : "decompose"
                let response = try await engine.run([action, request])
                guard !Task.isCancelled else { return }
                reply = response
            } catch {
                guard !Task.isCancelled else { return }
                failure = error as? EngineError ?? .failed
            }
            busy = false
        }
    }

    private func submit(_ text: String) {
        input = text
        request = text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @ViewBuilder private func results(_ response: Reply) -> some View {
        if let matches = response.compounds, let first = matches.first {
            let proposed = first.evidence == .rule
            HStack {
                Text(first.word).font(.system(size: 32, weight: .semibold, design: .serif))
                    .textSelection(.enabled)
                Spacer()
                if proposed {
                    Label(sq ? "Propozim" : "Proposal", systemImage: "lightbulb")
                        .foregroundStyle(.orange)
                } else {
                    Label(sq ? "E dëshmuar" : "Attested", systemImage: "checkmark.seal")
                        .foregroundStyle(.teal)
                }
            }
            ForEach(matches) { item in
                VStack(alignment: .leading, spacing: 8) {
                    Text(item.expression).font(.title2.weight(.medium)).textSelection(.enabled)
                    Text(compoundRule(item, sq)).font(.headline).foregroundStyle(.secondary)
                }
                Divider()
            }
            Text(explanation(first.evidence)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                if composing {
                    Button(sq ? "Ndaj fjalën" : "Split word") { submit(first.word) }
                } else {
                    Button(sq ? "Bashko pjesët" : "Join parts") { submit(first.expression) }
                }
                if !proposed {
                    Button(sq ? "Hap në analizues" : "Open in analyzer") { analyze(first.word) }
                }
            }.controlSize(.large)
        } else {
            Label(sq ? "Kombinim i pambështetur" : "Unsupported combination",
                  systemImage: "exclamationmark.circle").font(.title2.bold()).foregroundStyle(.red)
            Text(sq ? "Provo një emër të ndjekur nga një emër ose mbiemër i njohur. Modeli bashkon vetëm dy pjesë pa ua ndryshuar drejtshkrimin."
                 : "Try a known noun followed by a noun or adjective. The model joins two parts without changing their spelling.")
        }
        if let count = response.compoundCount {
            Text(sq ? "\(count) fjalë të përbëra në leksikon" : "\(count) compounds in the dictionary")
                .font(.callout).foregroundStyle(.secondary)
        }
    }

    private func explanation(_ evidence: Compound.Evidence) -> String {
        switch evidence {
        case .uniparser:
            sq ? "Fjala gjendet në fjalorin shqip të UniParser." : "This word appears in the UniParser Albanian dictionary."
        case .wordlist:
            sq ? "Fjala është përdorur në korpusin shqip të UniParser." : "This word occurs in the UniParser Albanian corpus."
        case .rule:
            sq ? "Pjesët ndjekin rregullin e modelit. Kuptimi dhe përdorimi në shqipen standarde kërkojnë verifikim."
               : "The parts match a supported pattern. Meaning and standard usage require independent verification."
        }
    }
}
