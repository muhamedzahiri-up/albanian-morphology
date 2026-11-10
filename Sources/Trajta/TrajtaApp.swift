import SwiftUI

@main
struct TrajtaApp: App {
    var body: some Scene {
        WindowGroup("Trajta") {
            Workspace()
                .frame(minWidth: 940, minHeight: 610)
                .tint(.teal)
        }
        .defaultSize(width: 1060, height: 710)
    }
}

enum Pane: String, CaseIterable, Identifiable {
    case analyze = "text.magnifyingglass", generate = "wand.and.stars", lexicon = "books.vertical", evaluate = "chart.bar.xaxis"
    var id: Self { self }
    func title(_ sq: Bool) -> String {
        switch self {
        case .analyze: sq ? "Analizuesi" : "Analyzer"
        case .generate: sq ? "Gjeneruesi" : "Generator"
        case .lexicon: sq ? "Leksikoni" : "Lexicon"
        case .evaluate: sq ? "Vlerësimi" : "Evaluation"
        }
    }
}

struct Workspace: View {
    @State private var pane = Pane.analyze
    @AppStorage("albanian") private var sq = true
    @State private var data = Reply()
    @State private var failed = false
    @State private var lemma = "libër"
    @State private var input = "librat"
    @State private var engine = Engine()

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $pane) { item in
                Label(item.title(sq), systemImage: item.rawValue)
                    .tag(item).padding(.vertical, 5)
            }
            .safeAreaInset(edge: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Trajta").font(.system(size: 32, weight: .bold, design: .serif))
                    Text(sq ? "Morfologjia e shqipes" : "Albanian morphology")
                        .foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .safeAreaInset(edge: .bottom) {
                Picker("Language / Gjuha", selection: $sq) {
                    Text("Shqip").tag(true)
                    Text("English").tag(false)
                }.pickerStyle(.segmented).labelsHidden().padding()
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 215, max: 260)
        } detail: {
            Group {
                if failed {
                    ContentUnavailableView {
                        Label(sq ? "Motori nuk u hap" : "Engine unavailable", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(sq ? "Kontrolloni instalimin e Python dhe PyFoma në dosjen e projektit." : "Check Python and PyFoma in the project folder.")
                    } actions: {
                        Button(sq ? "Riprovo" : "Retry") { Task { await load() } }
                    }
                } else if let nouns = data.nouns {
                    switch pane {
                    case .analyze:
                        Analyzer(sq: sq, engine: engine, nouns: nouns, input: $input) { word in
                            lemma = word
                            pane = .generate
                        }
                    case .generate:
                        Generator(sq: sq, engine: engine, nouns: nouns, lemma: $lemma) { word in
                            input = word
                            pane = .analyze
                        }
                    case .evaluate:
                        if let report = data.metrics { Evaluation(sq: sq, report: report) }
                    case .lexicon:
                        Lexicon(sq: sq, nouns: nouns) { word in
                            lemma = word
                            pane = .generate
                        }
                    }
                } else { ProgressView() }
            }
            .navigationTitle(pane.title(sq))
            .task { await load() }
        }
    }

    private func load() async {
        failed = false
        do { data = try await engine.run(["summary"]) }
        catch { failed = true }
    }
}

func term(_ code: String, _ sq: Bool) -> String {
    let terms = ["NOM": ("Emërore", "Nominative"), "ACC": ("Kallëzore", "Accusative"),
                 "GEN": ("Gjinore", "Genitive"), "DAT": ("Dhanore", "Dative"),
                 "ABL": ("Rrjedhore", "Ablative"), "PL": ("Shumës", "Plural"),
                 "SG": ("Njëjës", "Singular"), "DEF": ("E shquar", "Definite"),
                 "NDEF": ("E pashquar", "Indefinite"), "M": ("Mashkullore", "Masculine"),
                 "F": ("Femërore", "Feminine")]
    guard let pair = terms[code] else { return code }
    return sq ? pair.0 : pair.1
}

struct Heading: View {
    let title: String
    let note: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 34, weight: .semibold, design: .serif))
            Text(note).foregroundStyle(.secondary).font(.title3)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
