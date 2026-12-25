#!/bin/bash
# Tests the updater against a stand-in for GitHub on this machine.
cd "$(dirname "$0")/.."; f=$(mktemp)
python3 - >$f <<'P' &
import http.server,json,hashlib
D=b'PK'+b'x'*3000000; good=hashlib.sha256(D).hexdigest()
class H(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def send(s,c,b): s.send_response(c); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
    def do_GET(s):
        me='http://127.0.0.1:%d/'%s.server.server_port
        if s.path.startswith('/repos/'):
            n=s.path.split('/')[3]
            if n=='missing': return s.send(404,b'{}')
            if n=='broken': return s.send(200,b'<html>')
            u=(me if n!='foreign' else 'https://example.com/')+'me/%s/releases/download/v0.4.0/a.apk'%n
            a=[] if n=='nofile' else [dict(name='a.apk',size=len(D),browser_download_url=u,digest='sha256:'+(good if n!='forged' else '0'*64))]
            return s.send(200,json.dumps(dict(tag_name='v0.3.0' if n=='old' else 'v0.4.0',body='Neu',assets=a)).encode())
        if s.path.startswith('/files/'): return s.send(200,D)
        s.send_response(302); s.send_header('Location',me+'files/a'); s.send_header('Content-Length','0'); s.end_headers()
v=http.server.ThreadingHTTPServer(('127.0.0.1',0),H); print(v.server_port,flush=True); v.serve_forever()
P
p=$!; trap "kill $p; rm -f $f" EXIT; until [ -s $f ]; do sleep 0.1; done
GFX=--headless LIMIT=50 tools/run.sh update "http://127.0.0.1:$(cat $f)"
