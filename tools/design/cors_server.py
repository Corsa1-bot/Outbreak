# Claude Design page bridge (skill dawn-design-part "Boss + zombie models"): run with python -I.
# tiny CORS file server: GET /f/<name> serves from ROOT, POST /save/<name> writes body to OUT
import http.server, sys, os
ROOT, OUT = sys.argv[1], sys.argv[2]
class H(http.server.BaseHTTPRequestHandler):
    def cors(self):
        self.send_header('Access-Control-Allow-Origin', '*'); self.send_header('Access-Control-Allow-Headers', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET,POST,OPTIONS'); self.send_header('Access-Control-Allow-Private-Network', 'true')
    def do_OPTIONS(self):
        self.send_response(204); self.cors(); self.end_headers()
    def do_GET(self):
        p = os.path.join(ROOT, os.path.basename(self.path))
        if not os.path.isfile(p): self.send_response(404); self.cors(); self.end_headers(); return
        b = open(p, 'rb').read(); self.send_response(200); self.cors(); self.send_header('Content-Type', 'text/plain'); self.end_headers(); self.wfile.write(b)
    def do_POST(self):
        n = int(self.headers.get('Content-Length', 0)); b = self.rfile.read(n)
        p = os.path.join(OUT, os.path.basename(self.path)); open(p, 'wb').write(b)
        self.send_response(200); self.cors(); self.end_headers(); self.wfile.write(str(len(b)).encode())
http.server.ThreadingHTTPServer(('127.0.0.1', 8765), H).serve_forever()
