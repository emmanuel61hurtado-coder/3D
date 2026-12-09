"""Sirve la versión web del juego en http://localhost:8060 (y en la red local)."""
import http.server, os, socket, socketserver

PORT = 8060
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "web"))


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        # Cabeceras de aislamiento que piden los navegadores para algunas funciones de Godot web.
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


Handler.extensions_map[".wasm"] = "application/wasm"
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
try:
    s.connect(("10.255.255.255", 1))
    lan = s.getsockname()[0]
except OSError:
    lan = "127.0.0.1"
finally:
    s.close()
print(f"Local:     http://localhost:{PORT}")
print(f"Red local: http://{lan}:{PORT}")
socketserver.ThreadingTCPServer.allow_reuse_address = True
with socketserver.ThreadingTCPServer(("0.0.0.0", PORT), Handler) as httpd:
    httpd.serve_forever()
