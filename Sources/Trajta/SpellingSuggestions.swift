import SwiftUI

struct SpellingSuggestions: View {
    let sq: Bool
    let catalog: WordCatalog
    let input: String
    let apply: (String) -> Void

    var body: some View {
        let suggestions = catalog.suggestions(for: input)
        if !suggestions.isEmpty {
            HStack(alignment: .firstTextBaseline) {
                Text(sq ? "Mos deshe të shkruash" : "Did you mean").foregroundStyle(.secondary)
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(suggestions, id: \.self) { option in
                            Button(option.word) { apply(option.corrected) }
                                .buttonStyle(.link)
                                .accessibilityLabel(option.corrected)
                        }
                    }
                }
            }
        }
    }
}
