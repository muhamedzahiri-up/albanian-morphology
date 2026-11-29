import SwiftUI

struct WordClassFormsView: View {
    let sq: Bool
    let selection: WordClassKey?
    let forms: [WordClassForm]
    let loading, failed: Bool
    let analyze: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let selection {
                Text(selection.lemma).font(.title2.bold())
                Text(term(selection.category, sq)).foregroundStyle(.secondary)
                if loading {
                    ProgressView()
                } else if failed {
                    Text(sq ? "Trajtat nuk u ngarkuan." : "The forms could not be loaded.")
                } else {
                    List(forms) { form in
                        HStack(alignment: .firstTextBaseline) {
                            Button(form.word) { analyze(form.word) }.buttonStyle(.link)
                            Spacer()
                            Text(form.features.map { term($0, sq) }.joined(separator: " · "))
                                .foregroundStyle(.secondary)
                        }
                    }.listStyle(.inset)
                }
            } else {
                Text(sq ? "Zgjidh një lemë nga lista." : "Select a lemma from the list.")
                    .foregroundStyle(.secondary)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
