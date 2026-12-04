import SwiftUI

struct SentenceBreakdown: View {
    let sq: Bool
    let tokens: [ContextToken]
    let analyze: (String) -> Void

    var body: some View {
        let words = tokens.filter { $0.word.contains(where: \.isLetter) }
        VStack(alignment: .leading, spacing: 14) {
            Text(sq ? "\(words.count) fjalë" : "\(words.count) words").font(.title2.bold())
            Text(tokens.map(\.word).joined(separator: "  ·  "))
                .font(.title3).textSelection(.enabled)
            ForEach(words) { token in
                Divider()
                HStack(alignment: .firstTextBaseline, spacing: 18) {
                    Button(token.word) { analyze(token.word) }
                        .buttonStyle(.link).font(.title3.bold())
                        .frame(width: 130, alignment: .leading)
                    if token.readings.isEmpty {
                        Text(token.word.first?.isUppercase == true
                             ? (sq ? "Emër i përveçëm i mundshëm" : "Possible proper name")
                             : (sq ? "Pa lexim në leksikon" : "No dictionary reading"))
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(token.readings, id: \.self) { reading in
                                let labels = reading.split(separator: "+").map { term(String($0), sq) }
                                Text(labels.joined(separator: " · "))
                                    .foregroundStyle(token.preferred.contains(reading) ? Color.primary : Color.secondary)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                }
            }
        }
    }
}
