"""Notes — tiny HTTP app used by Lab 2 (Terraform) and Chapter 4. Needs PostgreSQL."""
import json, os, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import psycopg

DSN = "host={h} dbname={d} user={u} password={p} connect_timeout=3".format(
    h=os.environ.get("DB_HOST", "db"), d=os.environ.get("DB_NAME", "notes"),
    u=os.environ.get("DB_USER", "notes"), p=os.environ.get("DB_PASSWORD", ""))

def db():
    return psycopg.connect(DSN, autocommit=True)

def init_db():
    for i in range(30):  # the DB may still be starting
        try:
            with db() as c:
                c.execute("CREATE TABLE IF NOT EXISTS notes (id serial PRIMARY KEY, text text NOT NULL, created timestamptz DEFAULT now())")
            return
        except Exception as e:
            print("waiting for the database:", e, file=sys.stderr, flush=True); time.sleep(2)
    sys.exit("database unreachable")

class H(BaseHTTPRequestHandler):
    def send(self, code, obj):
        body = json.dumps(obj).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        try:
            if self.path == "/healthz":
                with db() as c: c.execute("SELECT 1")
                return self.send(200, {"status": "ok", "db": "up"})
            if self.path == "/notes":
                with db() as c: rows = c.execute("SELECT id, text FROM notes ORDER BY id").fetchall()
                return self.send(200, [{"id": r[0], "text": r[1]} for r in rows])
            if self.path == "/":
                return self.send(200, {"app": "notes", "endpoints": ["/healthz", "/notes (GET, POST)"]})
            self.send(404, {"error": "not found"})
        except Exception as e:
            self.send(503, {"status": "error", "detail": str(e)[:120]})
    def do_POST(self):
        if self.path != "/notes": return self.send(404, {"error": "not found"})
        try:
            n = int(self.headers.get("Content-Length", 0))
            text = json.loads(self.rfile.read(n) or b"{}").get("text", "").strip()
            if not text: return self.send(400, {"error": "field 'text' required"})
            with db() as c: nid = c.execute("INSERT INTO notes(text) VALUES (%s) RETURNING id", (text,)).fetchone()[0]
            self.send(201, {"id": nid, "text": text})
        except Exception as e:
            self.send(503, {"status": "error", "detail": str(e)[:120]})

if __name__ == "__main__":
    init_db()
    ThreadingHTTPServer(("0.0.0.0", int(os.environ.get("PORT", "5000"))), H).serve_forever()
