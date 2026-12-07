#!/usr/bin/env python3
"""Token-protected LAN remote control panel for the Lyne shell.

Started by lyne remote gui. It only exposes a fixed whitelist of shell
actions; no arbitrary command execution.
"""
import argparse
import hmac
import json
import os
import re
import shutil
import subprocess
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HTML = """<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>Lyne remote</title>
<style>
:root { color-scheme: dark; --bg:#0b0b0f; --card:#1a1a21; --line:#30303a; --text:#f5f5f7; --sub:#9b9ba6; --accent:#d98b6a; }
* { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
body { margin:0; background:var(--bg); color:var(--text); font-family:system-ui,-apple-system,"Segoe UI",sans-serif; padding:18px 14px 30px; }
header { display:flex; align-items:baseline; gap:10px; margin-bottom:14px; }
h1 { font-size:22px; margin:0; letter-spacing:.02em; }
#dot { width:9px; height:9px; border-radius:50%; background:#6c6c78; }
#dot.on { background:#7ad19a; box-shadow:0 0 10px #7ad19a; }
#host { margin-left:auto; color:var(--sub); font-size:12px; }
#status { background:var(--card); border:1px solid var(--line); border-radius:18px; padding:14px; margin-bottom:16px; display:grid; grid-template-columns:1fr 1fr; gap:8px 14px; font-size:13px; }
#status b { color:var(--sub); font-weight:500; display:block; font-size:11px; text-transform:uppercase; letter-spacing:.06em; }
#status span { overflow:hidden; text-overflow:ellipsis; white-space:nowrap; display:block; }
h2 { font-size:11px; color:var(--accent); text-transform:uppercase; letter-spacing:.1em; margin:20px 0 8px; }
.grid { display:grid; grid-template-columns:repeat(auto-fit,minmax(112px,1fr)); gap:9px; }
button, select { background:var(--card); color:var(--text); border:1px solid var(--line); border-radius:16px; padding:16px 10px; font-size:14px; font-family:inherit; min-height:60px; cursor:pointer; }
button:active { background:var(--accent); color:#1a1a1f; border-color:var(--accent); }
.row { display:flex; gap:9px; align-items:stretch; }
.row select { flex:1; }
.row button { flex:0 0 auto; }
#toast { position:fixed; left:50%; bottom:22px; transform:translateX(-50%) translateY(20px); background:var(--accent); color:#1a1a1f; padding:10px 16px; border-radius:999px; font-size:13px; font-weight:600; opacity:0; transition:.2s; pointer-events:none; }
#toast.show { opacity:1; transform:translateX(-50%) translateY(0); }
.note { color:var(--sub); font-size:11px; line-height:1.5; margin-top:18px; }
</style>
</head>
<body>
<header><span id="dot"></span><h1>Lyne remote</h1><span id="host"></span></header>
<div id="status">
  <div><b>Thème</b><span id="s-theme">—</span></div>
  <div><b>Fond</b><span id="s-wall">—</span></div>
  <div><b>Média</b><span id="s-media">—</span></div>
  <div><b>Volume</b><span id="s-vol">—</span></div>
  <div><b>Batterie</b><span id="s-bat">—</span></div>
  <div><b>Jour/nuit</b><span id="s-pair">—</span></div>
</div>
<h2>Interface</h2>
<div class="grid">
  <button data-a="launcher">Lanceur</button>
  <button data-a="dashboard">Dashboard</button>
  <button data-a="qs">Quick Settings</button>
  <button data-a="notifications">Notifications</button>
  <button data-a="dnd">DND</button>
  <button data-a="screenshot">Screenshot</button>
  <button data-a="ambient">Ambient</button>
  <button data-a="screensaver">Screensaver</button>
  <button data-a="widgets">Déplacer widgets</button>
  <button data-a="overview">Exposé</button>
  <button data-a="switcher">Alt-Tab</button>
</div>
<h2>Média et volume</h2>
<div class="grid">
  <button data-a="media">Lecture / pause</button>
  <button data-a="next">Suivant</button>
  <button data-a="prev">Précédent</button>
  <button data-a="vol-down">Vol −</button>
  <button data-a="mute">Muet</button>
  <button data-a="vol-up">Vol +</button>
  <button data-a="bright-down">Lum −</button>
  <button data-a="bright-up">Lum +</button>
</div>
<h2>Bureau</h2>
<div class="row"><select id="ws">__WORKSPACES__</select><button data-a="workspace">Aller</button></div>
<div class="row" style="margin-top:9px"><select id="layout">__LAYOUTS__</select><button data-a="layout">Appliquer</button></div>
<div class="grid" style="margin-top:9px">
  <button data-a="theme-dark">Thème sombre</button>
  <button data-a="theme-light">Thème clair</button>
  <button data-a="daynight-on">Jour/nuit ON</button>
  <button data-a="daynight-off">Jour/nuit OFF</button>
</div>
<h2>Système</h2>
<div class="grid">
  <button data-a="lock">Verrouiller</button>
  <button data-a="power">Menu power</button>
</div>
<p class="note">Panneau local protégé par un jeton. Le port 8787 n'est ouvert qu'au LAN. Pour un accès hors du LAN, passe par un VPN (Tailscale/WireGuard) ou un tunnel SSH.</p>
<div id="toast"></div>
<script>
const token = new URLSearchParams(location.search).get('t') || '';
history.replaceState({}, '', location.pathname);
const $ = id => document.getElementById(id);
function toast(text) { const t=$('toast'); t.textContent=text; t.classList.add('show'); clearTimeout(t._h); t._h=setTimeout(()=>t.classList.remove('show'),1400); }
async function api(path, body) {
  const r = await fetch(path, {method: body ? 'POST' : 'GET', headers: {'X-Token': token, 'Content-Type':'application/json'}, body: body ? JSON.stringify(body) : undefined});
  if (!r.ok) throw new Error(await r.text() || r.status);
  return r.json();
}
async function refresh() {
  try {
    const s = await api('/api/status');
    $('dot').classList.toggle('on', s.shell);
    $('host').textContent = s.host || '';
    $('s-theme').textContent = s.theme || '—';
    $('s-wall').textContent = s.wallpaper || '—';
    $('s-media').textContent = s.media || '—';
    $('s-vol').textContent = s.volume || '—';
    $('s-bat').textContent = s.battery || '—';
    $('s-pair').textContent = s.pair ? 'activé' : 'désactivé';
  } catch (e) {}
}
async function act(action, arg) {
  try { const r = await api('/api/action', {action, arg}); toast(r.message || 'OK'); refresh(); }
  catch (e) { toast('Erreur : ' + e.message); }
}
document.querySelectorAll('[data-a]').forEach(b => b.addEventListener('click', () => {
  let arg = '';
  if (b.dataset.a === 'workspace') arg = $('ws').value;
  if (b.dataset.a === 'layout') arg = $('layout').value;
  act(b.dataset.a, arg);
}));
if (!token) { toast('Ouvre le lien avec ?t=…'); }
refresh(); setInterval(refresh, 4000);
</script>
</body>
</html>"""

HTML = HTML.replace("__WORKSPACES__", "".join('<option value="%d">Workspace %d</option>' % (i, i) for i in range(1, 11)))
HTML = HTML.replace("__LAYOUTS__", "".join('<option value="%s">%s</option>' % (name, name.capitalize()) for name in ["minimal", "island", "dock", "amoled", "work", "rail"]))


def state_path():
    return os.path.expanduser("~/.config/quickshell/state.json")


def load_state():
    try:
        with open(state_path(), encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {}


def run(cmd, timeout=6):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env=os.environ)
        return p.returncode == 0, (p.stdout or p.stderr).strip()
    except Exception as e:
        return False, str(e)


def qs(*args):
    return run([shutil.which("qs") or "/usr/bin/qs", "ipc", "call", *args])


def hypr_global(name):
    return run(["hyprctl", "dispatch", 'hl.dsp.global("quickshell:%s")' % name])


def status():
    st = load_state()
    theme = (st.get("theme") or {}).get("scheme") or "?"
    wall = os.path.basename((st.get("wallpaper") or {}).get("current") or "")
    pair = bool((st.get("wallpaper") or {}).get("dayNight", {}).get("enabled"))
    ok, media = run(["playerctl", "metadata", "--format", "{{artist}} — {{title}}"])
    media = media.splitlines()[0] if ok and media else ""
    ok, vol = run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"])
    volume = ""
    m = re.search(r"([0-9.]+)", vol)
    if ok and m:
        volume = str(round(float(m.group(1)) * 100)) + "%"
    try:
        with open("/sys/class/power_supply/BAT0/capacity") as f:
            battery = f.read().strip() + "%"
    except Exception:
        battery = ""
    return {
        "shell": bool(run(["pgrep", "-x", "quickshell"])[0]),
        "host": os.uname().nodename,
        "theme": theme,
        "wallpaper": wall,
        "media": media,
        "volume": volume,
        "battery": battery,
        "pair": pair,
    }


LAYOUTS = ["minimal", "island", "dock", "amoled", "work", "rail"]


def action(name, arg):
    if name == "launcher":
        return qs("launcher", "toggle")
    if name == "dashboard":
        return qs("dashboard", "toggle", arg or "overview")
    if name == "qs":
        return qs("quicksettings", "toggle", "")
    if name == "notifications":
        return qs("notifications", "toggleWindow")
    if name == "dnd":
        return qs("notifications", "toggleDnd")
    if name == "media":
        return run(["playerctl", "play-pause"])
    if name == "next":
        return run(["playerctl", "next"])
    if name == "prev":
        return run(["playerctl", "previous"])
    if name == "vol-up":
        return hypr_global("volume_up")
    if name == "vol-down":
        return hypr_global("volume_down")
    if name == "mute":
        return hypr_global("volume_mute")
    if name == "bright-up":
        return hypr_global("brightness_up")
    if name == "bright-down":
        return hypr_global("brightness_down")
    if name == "workspace":
        try:
            n = int(arg)
        except Exception:
            return False, "workspace invalide"
        if not 1 <= n <= 10:
            return False, "workspace invalide"
        return run(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = %d })" % n])
    if name == "ambient":
        return qs("ambient", "toggle")
    if name == "screensaver":
        return qs("screensaver", "toggle")
    if name == "widgets":
        return qs("desktopwidgets", "toggleEdit")
    if name == "overview":
        return qs("windowoverview", "toggle")
    if name == "switcher":
        return qs("windowswitcher", "toggle")
    if name == "theme-dark":
        return qs("theme", "scheme", "dark")
    if name == "theme-light":
        return qs("theme", "scheme", "light")
    if name == "layout":
        if arg not in LAYOUTS:
            return False, "layout inconnu"
        return qs("layouts", "apply", arg)
    if name == "lock":
        return qs("lock", "lock")
    if name == "power":
        return qs("power", "toggle")
    if name == "screenshot":
        return hypr_global("take_screenshot")
    if name == "daynight-on":
        return qs("wallpaper", "dayNightEnabled", "true")
    if name == "daynight-off":
        return qs("wallpaper", "dayNightEnabled", "false")
    return False, "action inconnue"


class Handler(BaseHTTPRequestHandler):
    token = ""
    server_version = "LyneRemote/1.0"

    def log_message(self, fmt, *args):
        sys.stderr.write("%s %s\n" % (time.strftime("%H:%M:%S"), fmt % args))

    def _send(self, code, body, ctype="application/json"):
        data = body.encode("utf-8") if isinstance(body, str) else body
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _token_ok(self):
        supplied = self.headers.get("X-Token", "")
        if not supplied:
            from urllib.parse import urlparse, parse_qs
            supplied = (parse_qs(urlparse(self.path).query).get("t") or [""])[0]
        return hmac.compare_digest(str(supplied), self.token)

    def do_GET(self):
        from urllib.parse import urlparse
        path = urlparse(self.path).path
        if path == "/":
            if not self._token_ok():
                self._send(403, "Lien invalide : relance lyne remote gui.", "text/plain; charset=utf-8")
                return
            self._send(200, HTML, "text/html; charset=utf-8")
            return
        if path == "/api/status":
            if not self._token_ok():
                self._send(403, "forbidden", "text/plain")
                return
            self._send(200, json.dumps(status()))
            return
        self._send(404, "not found", "text/plain")

    def do_POST(self):
        from urllib.parse import urlparse
        if urlparse(self.path).path != "/api/action":
            self._send(404, "not found", "text/plain")
            return
        if not self._token_ok():
            self._send(403, "forbidden", "text/plain")
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length > 4096:
                raise ValueError("too large")
            payload = json.loads(self.rfile.read(length) or b"{}")
            name = str(payload.get("action", ""))
            arg = str(payload.get("arg", ""))
            ok, message = action(name, arg)
            self._send(200 if ok else 400, json.dumps({"ok": ok, "message": message or ("OK" if ok else "échec")}))
        except Exception as e:
            self._send(400, json.dumps({"ok": False, "message": str(e)}))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8787)
    ap.add_argument("--host", default="0.0.0.0")
    ap.add_argument("--token", required=True)
    args = ap.parse_args()
    Handler.token = args.token
    httpd = ThreadingHTTPServer((args.host, args.port), Handler)
    print("Lyne remote GUI on http://%s:%d" % (args.host, args.port), flush=True)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()


if __name__ == "__main__":
    main()
