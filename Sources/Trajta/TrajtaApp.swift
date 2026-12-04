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
    case analyze = "text.magnifyingglass", generate = "wand.and.stars"
    case formation = "plus.square.on.square", lexicon = "books.vertical", evaluate = "chart.bar.xaxis"
    case wordClasses = "list.bullet.rectangle"
    case assistant = "text.bubble"
    case context = "text.alignleft"
    case models = "chart.bar.doc.horizontal"
    case trace = "point.3.connected.trianglepath.dotted"
    var id: Self { self }
    func title(_ sq: Bool) -> String {
        switch self {
        case .analyze: sq ? "Analizuesi" : "Analyzer"
        case .generate: sq ? "Gjeneruesi" : "Generator"
        case .formation: sq ? "Fjalëformimi" : "Word formation"
        case .lexicon: sq ? "Leksikoni" : "Lexicon"
        case .wordClasses: sq ? "Klasat e fjalëve" : "Word classes"
        case .assistant: sq ? "Asistenti gjuhësor" : "Language assistant"
        case .context: sq ? "Analiza në fjali" : "Sentence analysis"
        case .models: sq ? "Krahasimi i modeleve" : "Model comparison"
        case .trace: sq ? "Transduktori" : "FST explorer"
        case .evaluate: sq ? "Vlerësimi" : "Evaluation"
        }
    }
}

struct Workspace: View {
    @State private var pane = Pane.analyze
    @AppStorage("albanian") private var sq = true
    @State private var data = Reply()
    @State private var failed = false
    @State private var catalog: WordCatalog?
    @State private var selected = WordClassKey(lemma: "libër", category: "N")
    @State private var input = "librat"
    @State private var wordClassSelection = WordClassKey(lemma: "unë", category: "PRON")
    @State private var expression = "faqe + zi"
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
                } else if let nouns = data.nouns, let adjectives = data.adjectives, let catalog {
                    switch pane {
                    case .analyze:
                        Analyzer(sq: sq, engine: engine, catalog: catalog, nouns: nouns, input: $input,
                                 generate: generate, formWord: formWord, browseWordClass: browseWordClass)
                    case .formation:
                        WordFormation(sq: sq, engine: engine, catalog: catalog, input: $expression, analyze: analyze)
                    case .generate:
                        VStack(alignment: .leading, spacing: 0) {
                            CatalogSearch(sq: sq, catalog: catalog, open: showForms, analyze: analyze)
                                .padding(.horizontal, 34).padding(.top, 24)
                            switch Category(rawValue: selected.category) {
                            case .verb:
                                Conjugation(sq: sq, engine: engine, lemma: selected.lemma, analyze: analyze)
                            case .adjective:
                                Agreement(sq: sq, engine: engine, adjectives: adjectives,
                                          lemma: selected.lemma, analyze: analyze)
                            case .noun:
                                Generator(sq: sq, engine: engine, lemma: selected.lemma, analyze: analyze)
                            case nil:
                                WordClassesView(sq: sq, engine: engine, selection: selected, analyze: analyze)
                            }
                        }
                    case .wordClasses:
                        VStack(alignment: .leading, spacing: 0) {
                            CatalogSearch(sq: sq, catalog: catalog, open: openClass, analyze: analyze)
                                .padding(.horizontal, 34).padding(.top, 24)
                            WordClassesView(sq: sq, engine: engine, selection: wordClassSelection, analyze: analyze)
                        }
                    case .assistant:
                        MorphologyAssistant(sq: sq, engine: engine, initialWord: input)
                    case .context:
                        ContextView(sq: sq, engine: engine, catalog: catalog)
                    case .models:
                        PredictionView(sq: sq, engine: engine, catalog: catalog)
                    case .trace:
                        FSTExplorer(sq: sq, engine: engine, catalog: catalog, initialWord: input)
                    case .evaluate:
                        if let report = data.metrics { Evaluation(sq: sq, report: report) }
                    case .lexicon:
                        Lexicon(sq: sq, catalog: catalog, open: showForms, analyze: analyze)
                    }
                } else { ProgressView() }
            }
            .navigationTitle(pane.title(sq))
            .task { await load() }
        }
    }

    private func formWord(_ word: String) {
        expression = word
        pane = .formation
    }

    private func browseWordClass(_ key: WordClassKey) {
        wordClassSelection = key
        pane = .wordClasses
    }

    private func analyze(_ word: String) {
        input = word
        pane = .analyze
    }

    private func generate(_ word: String, _ category: Category) {
        showForms(WordClassKey(lemma: word, category: category.rawValue))
    }

    private func showForms(_ key: WordClassKey) {
        if key.category == "COMPOUND" {
            formWord(key.lemma)
        } else {
            selected = key
            pane = .generate
        }
    }

    private func openClass(_ key: WordClassKey) {
        if Category(rawValue: key.category) != nil || key.category == "COMPOUND" {
            showForms(key)
        } else {
            wordClassSelection = key
        }
    }

    private func load() async {
        failed = false
        do {
            let (summary, index) = try await engine.loadCatalog()
            data = summary
            catalog = index
        }
        catch { failed = true }
    }
}

func term(_ code: String, _ sq: Bool) -> String {
    let words = [
        "COMPOUND": ("Fjalë e përbërë", "Compound"),
        "ARTCL": ("Nyjë", "Article"), "PRON": ("Përemër", "Pronoun"), "ADV": ("Ndajfolje", "Adverb"),
        "ADP": ("Parafjalë", "Preposition"), "CCONJ": ("Lidhëz bashkërenditëse", "Coordinating conjunction"),
        "SCONJ": ("Lidhëz nënrenditëse", "Subordinating conjunction"), "PART": ("Pjesëz", "Particle"),
        "NUM": ("Numëror", "Numeral"), "INTJ": ("Pasthirrmë", "Interjection"),
        "PREART": ("E përparme", "Preposed"), "INDEFART": ("E pashquar", "Indefinite"),
        "PERS": ("Vetor", "Personal"), "DEM": ("Dëftor", "Demonstrative"), "REL": ("Lidhor", "Relative"),
        "REFL": ("Vetvetor", "Reflexive"), "INDEF": ("I pacaktuar", "Indefinite"),
        "INTERR": ("Pyetës", "Interrogative"), "POSS": ("Pronor", "Possessive"),
        "OWNER_SG": ("Zotërues në njëjës", "Singular possessor"), "OWNER_PL": ("Zotërues në shumës", "Plural possessor"),
        "CLITIC": ("Trajtë e shkurtër", "Clitic"), "TIME": ("Kohë", "Time"), "PLACE": ("Vend", "Place"),
        "MANNER": ("Mënyrë", "Manner"), "DEGREE": ("Sasi a shkallë", "Degree"),
        "MODAL": ("Modalitet", "Modality"), "CAUSE": ("Shkak", "Cause"), "NEG": ("Mohore", "Negative"),
        "FUT": ("E ardhme", "Future"), "SBJV": ("Lidhore", "Subjunctive"),
        "GER": ("Përcjellore", "Gerund"), "CARD": ("Themelor", "Cardinal"),
    ]
    let terms = ["NOM": ("Emërore", "Nominative"), "ACC": ("Kallëzore", "Accusative"),
                 "GEN": ("Gjinore", "Genitive"), "DAT": ("Dhanore", "Dative"),
                 "ABL": ("Rrjedhore", "Ablative"), "PL": ("Shumës", "Plural"),
                 "SG": ("Njëjës", "Singular"), "DEF": ("E shquar", "Definite"),
                 "NDEF": ("E pashquar", "Indefinite"), "M": ("Mashkullore", "Masculine"),
                 "F": ("Femërore", "Feminine"), "ART": ("Me nyjë", "Articulated"),
                 "PLAIN": ("Pa nyjë", "Unarticulated"), "N": ("Emër", "Noun"),
                 "ADJ": ("Mbiemër", "Adjective"), "V": ("Folje", "Verb"),
                 "1": ("Veta I", "1st person"), "2": ("Veta II", "2nd person"),
                 "3": ("Veta III", "3rd person"), "PRS": ("E tashme", "Present"),
                 "IPFV": ("E pakryer", "Imperfect"), "PST": ("E kryer e thjeshtë", "Simple past")]
    guard let pair = terms[code] ?? words[code] else { return code }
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
