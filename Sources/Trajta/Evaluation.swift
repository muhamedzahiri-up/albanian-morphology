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
                        note: sq ? "Krahasimi me UniMorph • emrat në leksikon" : "UniMorph comparison • dictionary nouns")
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
                let test = report.unseen
                Text(sq ? "Emrat jashtë leksikonit" : "Nouns outside the dictionary").font(.title2.bold())
                Text(sq ? "\(report.unseenLemmas) emra • \(test.forms) forma të ndryshme" : "\(report.unseenLemmas) nouns • \(test.forms) distinct forms")
                LabeledContent(sq ? "Të paktën një lexim i saktë" : "At least one correct reading", value: "\(test.hits) / \(test.forms)")
                LabeledContent(sq ? "Të gjitha leximet, pa teprica" : "Exact reading set", value: "\(test.exact) / \(test.forms)")
                LabeledContent(sq ? "Pa përgjigje" : "No candidate", value: "\(test.forms - test.answered)")
                Divider()
                LabeledContent(sq ? "Koha për analizë në motorin e ngarkuar" : "Analysis time with engine loaded",
                               value: "\(report.benchmark.medianUs.formatted()) µs")
                Text(sq ? "Mediana e 7 matjeve mesatare. Nuk përfshihet nisja e Python." : "Median of 7 run means. Python startup excluded.")
                    .foregroundStyle(.secondary)
            }.padding(34).font(.title3)
        }
    }
}
