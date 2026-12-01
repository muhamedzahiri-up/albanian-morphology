import SwiftUI

struct Lexicon: View {
    let sq: Bool
    let catalog: WordCatalog
    let open: (WordClassKey) -> Void
    let analyze: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Heading(title: sq ? "Leksikoni" : "Lexicon",
                    note: sq ? "Kërko me fjalën bazë ose me një nga trajtat e saj."
                             : "Search for a base word or any of its forms.")
            CatalogSearch(sq: sq, catalog: catalog, browsing: true, open: open, analyze: analyze)
        }.padding(34)
    }
}
