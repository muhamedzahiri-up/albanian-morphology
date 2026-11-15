import SwiftUI
import Charts

struct Evaluation: View {
    let sq: Bool
    let report: Metrics
    @State private var generation = false

    private func proportion(_ score: Score) -> Double {
        generation ? Double(score.correct) / Double(score.generated) : score.accuracy
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Heading(title: sq ? "Rezultatet" : "Evaluation",
                        note: sq ? "UniMorph • \(report.referenceLemmas) emra nga leksikoni fillestar" : "UniMorph • \(report.referenceLemmas) nouns from the original dictionary")
                Picker(sq ? "Matja" : "Measure", selection: $generation) {
                    Text(sq ? "Analiza e plotë" : "Exact analysis").tag(false)
                    Text(sq ? "Gjenerimi" : "Generation").tag(true)
                }.pickerStyle(.segmented).labelsHidden().frame(width: 340)
                Chart {
                    ForEach([false, true], id: \.self) { enhanced in
                        let score = enhanced ? report.enhanced : report.baseline
                        let name = enhanced ? (sq ? "Me alternime" : "Stem rules") : (sq ? "Bazë" : "Baseline")
                        BarMark(x: .value("Score", proportion(score)), y: .value("Model", name + "   " + proportion(score).formatted(.percent.precision(.fractionLength(2)))))
                            .foregroundStyle(enhanced ? Color.teal : Color.secondary.opacity(0.6))
                            .cornerRadius(5)
                    }
                }
                .chartXScale(domain: 0...1)
                .chartXAxis { AxisMarks(values: [0.0, 0.25, 0.5, 0.75, 1.0]) {
                    AxisGridLine()
                    AxisValueLabel(format: FloatingPointFormatStyle<Double>.Percent.percent)
                } }
                .frame(height: 140)
                let count = generation ? report.enhanced.generated : report.enhanced.forms
                Text(sq ? "Numri i rasteve për model: \(count). Këto të dhëna u përdorën për rishikimin e rregullave."
                     : "Cases per model: \(count). These data informed rule revisions.").foregroundStyle(.secondary)
                Divider()
                let added = report.expansion
                Text(sq ? "Leksikoni i zgjeruar" : "Expanded dictionary").font(.title2.bold())
                Text(sq ? "Nga \(added.imported) emrat e shtuar, \(added.tested) kanë të gjitha trajtat në UniMorph."
                     : "Of \(added.imported) added nouns, \(added.tested) have complete UniMorph paradigms.")
                LabeledContent(sq ? "Trajta të njëjta me UniMorph" : "Forms matching UniMorph",
                               value: "\(added.correct) / \(added.rows)")
                LabeledContent(sq ? "Emra me të 20 trajtat e njëjta" : "Nouns matching in all 20 slots",
                               value: "\(added.exactParadigms) / \(added.tested)")
                Divider()
                let adj = report.adjectives
                Text(sq ? "Mbiemrat në UD Albanian-STAF" : "Adjectives in UD Albanian-STAF")
                    .font(.title2.bold())
                Text(sq ? "Krahasohen trajtat pa nyjë në rastet ku dihet gjinia dhe numri."
                     : "Only adjective bodies with annotated gender and number are compared.")
                LabeledContent(sq ? "Raste me mbiemër në leksikon" : "Tokens with a known lemma",
                               value: "\(adj.covered) / \(adj.eligible)")
                LabeledContent(sq ? "Trajta të sakta për mbiemrat e njohur" : "Matching forms for known adjectives",
                               value: "\(adj.correct) / \(adj.covered)")
                LabeledContent(sq ? "Leximi i pritur në tërë mostrën" : "Expected reading across the full sample",
                               value: "\(adj.hits) / \(adj.eligible)")
                Divider()
                let verbs = report.verbs
                Text(sq ? "Foljet në UniMorph" : "Verbs in UniMorph").font(.title2.bold())
                Text(sq ? "Krahasimi përfshin tri kohë të dëftores në formën veprore."
                     : "The comparison covers three active indicative tenses.")
                LabeledContent(sq ? "Folje me të 18 trajtat në referencë" : "Verbs with all 18 reference slots",
                               value: "\(verbs.tested) / \(verbs.lemmas)")
                LabeledContent(sq ? "Trajta të gjeneruara që përputhen" : "Matching generated forms",
                               value: "\(verbs.correct) / \(verbs.rows)")
                LabeledContent(sq ? "Bashkësi të sakta të leximeve foljore" : "Exact sets of verb readings",
                               value: "\(verbs.exact) / \(verbs.forms)")
                Divider()
                let test = report.unseen
                Text(sq ? "Emrat jashtë leksikonit" : "Nouns outside the dictionary").font(.title2.bold())
                Text(sq ? "\(report.unseenLemmas) emra • \(test.forms) forma të ndryshme" : "\(report.unseenLemmas) nouns • \(test.forms) distinct forms")
                LabeledContent(sq ? "Të paktën një lexim i saktë" : "At least one correct reading", value: "\(test.hits) / \(test.forms)")
                LabeledContent(sq ? "Të gjitha leximet, pa teprica" : "Exact reading set", value: "\(test.exact) / \(test.forms)")
                LabeledContent(sq ? "Pa përgjigje" : "No candidate", value: "\(test.forms - test.answered)")
                Divider()
                LabeledContent(sq ? "Koha e analizës me leksikonin fillestar" : "Analysis time with the original dictionary",
                               value: "\(report.benchmark.medianUs.formatted()) µs")
                Text(sq ? "Mediana e 7 matjeve mesatare. Nuk përfshihet nisja e Python." : "Median of 7 run means. Python startup excluded.")
                    .foregroundStyle(.secondary)
            }.padding(34).font(.title3)
        }
    }
}
