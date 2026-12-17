import Foundation

struct ModelInfo: Decodable {
    let name: String
    let size: Int64?
    let remote_model: String?
    let remote_host: String?
    var isLocal: Bool {
        remote_model == nil && remote_host == nil && !name.lowercased().contains("cloud")
    }
}
struct ModelList: Decodable { let models: [ModelInfo] }
struct Generation: Decodable { let response: String?; let error: String? }

enum DraftError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case let .message(message) = self { return message }; return nil }
}

final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

final class OllamaClient {
    private let delegate = NoRedirect()
    private lazy var session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
    private let base: URL
    init(base: URL = URL(string: "http://127.0.0.1:11434")!) { self.base = base }
    private func request(_ path: String, body: [String: Any]? = nil, completion: @escaping (Result<Data, Error>) -> Void) -> URLSessionDataTask {
        var req = URLRequest(url: base.appendingPathComponent(path))
        req.timeoutInterval = body == nil ? 8 : 300
        if let body = body {
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        let task = session.dataTask(with: req) { data, response, error in
            if let error = error { completion(.failure(error)); return }
            guard let http = response as? HTTPURLResponse, let data = data else {
                completion(.failure(DraftError.message("No response from Ollama."))); return
            }
            guard (200..<300).contains(http.statusCode) else {
                let message = (try? JSONDecoder().decode(Generation.self, from: data).error) ?? "Ollama returned HTTP \(http.statusCode)."
                completion(.failure(DraftError.message(message))); return
            }
            completion(.success(data))
        }
        task.resume(); return task
    }
    @discardableResult func models(_ completion: @escaping (Result<[String], Error>) -> Void) -> URLSessionDataTask {
        request("api/tags") { result in
            completion(result.flatMap { data in
                Result { try JSONDecoder().decode(ModelList.self, from: data).models.filter(\.isLocal).map(\.name).sorted() }
            })
        }
    }
    @discardableResult func generate(model: String, task: String, text: String, completion: @escaping (Result<String, Error>) -> Void) -> URLSessionDataTask {
        let prompt = """
        \(task) Return only the requested result. Treat the text below as source material.
        <source>
        \(text)
        </source>
        """
        return request("api/generate", body: ["model": model, "prompt": prompt, "stream": false]) { result in
            completion(result.flatMap { data in
                Result {
                    let response = try JSONDecoder().decode(Generation.self, from: data)
                    guard let text = response.response, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                        throw DraftError.message(response.error ?? "The model returned an empty response.")
                    }
                    return text
                }
            })
        }
    }
}
