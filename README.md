# LocalDraft

A native macOS writing assistant for summarizing, rewriting, simplifying and extracting action items from text using an Ollama model.

## Setup

1. Install and start [Ollama](https://ollama.com/download).
2. Download a model in Terminal, for example `ollama pull llama3.2`. Model downloads require internet access and disk space.
3. Extract LocalDraft and move LocalDraft.app to Applications.
4. Open the app, refresh models, paste text and choose a task.

LocalDraft connects to Ollama at 127.0.0.1:11434. It lists installed models while filtering entries identified as cloud models. Use a locally installed model for offline processing. The app does not provide or download model weights. Ollama configuration and model choice determine how inference runs.

## Features

- Summarize, rewrite, change tone, simplify and extract action items
- Select an installed model
- Edit and copy the result
- Cancel a request

Review generated text for accuracy. The app limits input to 40,000 characters, and model context limits may be lower. The current build is ad hoc signed and unnotarized.

## Build and test

Requires macOS 12 or later and Xcode Command Line Tools. Tests also require Python 3.

```sh
./scripts/test.sh
./scripts/build-macos.sh
```

The build produces a universal Intel and Apple silicon app in `build/LocalDraft.app`. Tests use a local mock server and do not require a model download.
