import SwiftUI

@main
struct TrajtaApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var result = ""
    @State private var word = "librat"
    private let engine = Engine()

    var body: some View {
        VStack {
            TextField("Noun", text: $word)
            Button("Analyze") {
                Task {
                    do {
                        let response = try await engine.run(["analyze", word])
                        result = response.readings?.joined(separator: "\n") ?? ""
                    } catch {
                        result = error.localizedDescription
                    }
                }
            }
            Text(result)
        }
        .padding()
    }
}
