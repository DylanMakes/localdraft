import SwiftUI
import AppKit

final class DraftStore: ObservableObject {
    @Published var models: [String] = []
    @Published var model = ""
    @Published var input = ""
    @Published var output = ""
    @Published var status = "Checking Ollama…"
    @Published var busy = false
    private let client = OllamaClient()
    private var task: URLSessionDataTask?
    private var requestID = UUID()

    func refresh() {
        guard !busy else { return }
        busy = true; status = "Checking Ollama…"
        let id = UUID(); requestID = id
        task = client.models { result in
            DispatchQueue.main.async {
                guard self.requestID == id else { return }
                self.busy = false; self.task = nil
                switch result {
                case let .success(names):
                    self.models = names
                    if !names.contains(self.model) { self.model = names.first ?? "" }
                    self.status = names.isEmpty ? "No local models installed. See Setup." : "Ready · \(names.count) model(s)"
                case let .failure(error):
                    self.models = []; self.model = ""
                    self.status = "Ollama unavailable: \(error.localizedDescription)"
                }
            }
        }
    }
    func generate(mode: Int) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !busy, !model.isEmpty, !text.isEmpty else { status = "Select a model and enter source text."; return }
        guard text.count <= 40000 else { status = "Limit source text to 40,000 characters."; return }
        let instructions = ["Summarize the source concisely.", "Rewrite clearly, preserving meaning.", "Rewrite in a professional tone.", "Extract action items as bullets. Do not invent tasks.", "Explain the source in simple language."]
        busy = true; status = "Generating…"
        let id = UUID(); requestID = id
        task = client.generate(model: model, task: instructions[mode], text: text) { result in
            DispatchQueue.main.async {
                guard self.requestID == id else { return }
                self.busy = false; self.task = nil
                switch result {
                case let .success(text): self.output = text; self.status = "Done"
                case let .failure(error): self.status = "Failed: \(error.localizedDescription)"
                }
            }
        }
    }
    func cancel() {
        requestID = UUID(); task?.cancel(); task = nil; busy = false; status = "Cancelled"
    }
}

struct DraftView: View {
    @StateObject private var store = DraftStore()
    @State private var mode = 0
    @State private var setup = false
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("LocalDraft").font(.largeTitle.bold())
            Text("Summarize and rewrite text with Ollama.").foregroundColor(.secondary)
            HStack {
                Text("Model")
                Picker("Model", selection: $store.model) {
                    if store.models.isEmpty { Text("No model available").tag("") }
                    ForEach(store.models, id: \.self) { Text($0).tag($0) }
                }.labelsHidden().frame(minWidth: 150, maxWidth: 230)
                Button("Refresh models") { store.refresh() }.disabled(store.busy)
                Button("Setup") { setup = true }
            }
            Picker("Task", selection: $mode) {
                ForEach(Array(["Summarize", "Rewrite clearly", "Make professional", "Extract action items", "Explain simply"].enumerated()), id: \.offset) { index, name in
                    Text(name).tag(index)
                }
            }.frame(maxWidth: 360)
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading) {
                    Text("Source text").font(.headline)
                    TextEditor(text: $store.input).font(.body).border(Color.secondary.opacity(0.35))
                }
                VStack(alignment: .leading) {
                    Text("Result").font(.headline)
                    TextEditor(text: $store.output).font(.body).border(Color.secondary.opacity(0.35))
                }
            }.frame(maxHeight: .infinity)
            HStack {
                Button("Generate") { store.generate(mode: mode) }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(store.busy || store.model.isEmpty || store.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Cancel") { store.cancel() }.disabled(!store.busy)
                Button("Copy result") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(store.output, forType: .string)
                }.disabled(store.output.isEmpty)
            }
            Text(store.status).font(.caption).foregroundColor(.secondary).textSelection(.enabled)
        }
        .padding(22)
        .frame(minWidth: 650, minHeight: 450)
        .onAppear { store.refresh() }
        .alert("Set up Ollama", isPresented: $setup) {
            Button("Ollama website") { NSWorkspace.shared.open(URL(string: "https://ollama.com/download")!) }
            Button("Close", role: .cancel) {}
        } message: {
            Text("Install and start Ollama. In Terminal run: ollama pull llama3.2. Then click Refresh models.")
        }
    }
}

@main struct LocalDraftApp: App {
    var body: some Scene {
        WindowGroup("LocalDraft") { DraftView() }
    }
}
