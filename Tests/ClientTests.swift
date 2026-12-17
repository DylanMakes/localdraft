import Foundation

@main struct ClientTests {
    static func main() throws {
        let client = OllamaClient(base: URL(string: "http://127.0.0.1:18473")!)
        func wait<T>(_ operation: (@escaping (Result<T, Error>) -> Void) -> Void) throws -> T {
            let semaphore = DispatchSemaphore(value: 0)
            var result: Result<T, Error>?
            operation { result = $0; semaphore.signal() }
            guard semaphore.wait(timeout: .now() + 10) == .success else { throw DraftError.message("Test timed out") }
            return try result!.get()
        }
        let models: [String] = try wait { client.models($0) }
        precondition(models == ["llama3.2:latest"])
        let output: String = try wait { client.generate(model: models[0], task: "Summarize", text: "Sample text", completion: $0) }
        precondition(output == "A concise summary.")
        do {
            let _: String = try wait { client.generate(model: "missing", task: "Summarize", text: "Sample", completion: $0) }
            fatalError("Expected HTTP error")
        } catch { precondition(error.localizedDescription == "Model missing") }
        print("Passed model listing, cloud filtering, generation and HTTP error tests")
    }
}
