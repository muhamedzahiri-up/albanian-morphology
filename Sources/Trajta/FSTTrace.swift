import Foundation

struct FSTTrace: Decodable, Identifiable, Sendable {
    struct Arc: Decodable, Sendable {
        let start, end: Int
        let lexical, surface: String
        let accepting: Bool
    }

    let reading, surface: String
    let arcs: [Arc]
    var id: String { reading }
}
