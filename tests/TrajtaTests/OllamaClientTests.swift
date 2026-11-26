import Foundation
import Testing
@testable import Trajta

private final class OllamaStub: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "127.0.0.1" }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        let path = request.url?.path
        let payload: String
        switch (request.httpMethod, path) {
        case ("GET", "/api/tags"):
            payload = #"{"models":[{"name":"local:latest"},{"name":"model:cloud"}]}"#
        case ("POST", "/api/chat"):
            payload = #"{"message":{"role":"assistant","content":"  Shpjegimi i kthyer.  "}}"#
        default:
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        guard let url = request.url, let response = HTTPURLResponse(url: url, statusCode: 200,
                                                                   httpVersion: nil, headerFields: nil) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(payload.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@Test func localAssistantListsAndCallsModels() async throws {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [OllamaStub.self]
    let client = OllamaClient(session: URLSession(configuration: config))
    let models = try await client.models()
    #expect(models == ["local:latest"])
    let evidence = try await Engine().run(["analyze", "librave"])
    let answer = try await client.explanation(model: "local:latest", word: "librave",
                                              question: "Shpjego rasën.", evidence: evidence, sq: true)
    #expect(answer == "Shpjegimi i kthyer.")
}
