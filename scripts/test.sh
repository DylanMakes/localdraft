#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/cache
swiftc -module-cache-path "$PWD/build/cache" Sources/Ollama.swift Tests/ClientTests.swift -o build/client-tests
python3 Tests/mock_ollama.py &
SERVER=$!
trap 'kill "$SERVER" 2>/dev/null || true' EXIT
sleep 1
build/client-tests
