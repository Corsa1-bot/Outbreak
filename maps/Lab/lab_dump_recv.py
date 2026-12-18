"""Receiver for tools/review/lab_dump.luau (Map 3 preship): Studio POSTs the built Level1's geometry here in chunks.
    python maps/Lab/lab_dump_recv.py        (port 34993, writes maps/Lab/out/dump/<name>; Ctrl+C when the dump says DONE)
Then: blender -b --python maps/Lab/lab_scene.py -> maps/Lab/out/lab.blend -> maps/_gate/preship.py (maps/Lab/preship.json)."""
import os, http.server

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'dump')
os.makedirs(OUT, exist_ok=True)


class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        name = os.path.basename(self.path.strip('/')) or 'chunk'
        body = self.rfile.read(int(self.headers.get('Content-Length', 0)))
        open(os.path.join(OUT, name), 'wb').write(body)
        self.send_response(200); self.end_headers(); self.wfile.write(b'ok')

    def log_message(self, *a): pass


if __name__ == '__main__':
    print('lab_dump_recv on 127.0.0.1:34993 ->', OUT, flush=True)
    http.server.HTTPServer(('127.0.0.1', 34993), H).serve_forever()
