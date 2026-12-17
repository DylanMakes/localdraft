from http.server import BaseHTTPRequestHandler, HTTPServer
import json

class Handler(BaseHTTPRequestHandler):
    def reply(self, status, value):
        data = json.dumps(value).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/api/tags":
            self.reply(200, {"models": [{"name": "llama3.2:latest", "size": 123}, {"name": "example:cloud", "size": 0}]})
        else:
            self.reply(404, {"error": "Not found"})

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if self.path == "/api/generate" and body.get("stream") is False and "source" in body.get("prompt", ""):
            if body.get("model") == "missing":
                self.reply(404, {"error": "Model missing"})
            else:
                self.reply(200, {"response": "A concise summary.", "done": True})
        else:
            self.reply(400, {"error": "Invalid request"})

HTTPServer(("127.0.0.1", 18473), Handler).serve_forever()
