#!/usr/bin/env python3
"""PixelGlass MCP — donne à Claude (Claude Code) des mains sur le bureau PixelGlass.

Serveur MCP minimal (JSON-RPC 2.0 sur stdin/stdout, sans dépendance).
Enregistré par install.sh avec :
    claude mcp add --transport stdio --scope user pixelglass -- python3 ~/.local/share/pixelglass/mcp/pixelglass_mcp.py

Outils : état du bureau, notifications, ambiance du ciel, musique, volume,
luminosité, capture d'écran (Claude voit l'écran), fenêtres, bureaux, ouvrir une appli / un lien.
"""
import base64
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

HOME = os.path.expanduser("~")
BIN = os.path.join(HOME, ".local", "bin")
ENV = dict(os.environ, PATH=BIN + ":" + os.environ.get("PATH", "/usr/bin:/bin"))
SERVER = {"name": "pixelglass", "version": "1.0.0"}


def sh(cmd, timeout=10):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env=ENV)
        return r.returncode, (r.stdout or "").strip(), (r.stderr or "").strip()
    except FileNotFoundError:
        return 127, "", f"commande introuvable : {cmd[0]}"
    except subprocess.TimeoutExpired:
        return 124, "", "délai dépassé"


def hypr_json(what):
    code, out, _ = sh(["hyprctl", what, "-j"])
    if code != 0:
        return None
    try:
        return json.loads(out)
    except json.JSONDecodeError:
        return None


def dispatch(lua):
    return sh(["hyprctl", "dispatch", lua])


# ------------------------------------------------------------------ outils
def t_status(_):
    info = {}
    rt = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
    try:
        info["ciel"] = open(os.path.join(rt, "pixelglass-sky", "phase")).read().strip()
    except OSError:
        info["ciel"] = "?"
    w = hypr_json("activewindow") or {}
    info["fenetre_active"] = {"classe": w.get("class"), "titre": w.get("title")} if w else None
    ws = hypr_json("activeworkspace") or {}
    info["bureau_actif"] = ws.get("id")
    code, out, _ = sh(["playerctl", "metadata", "--format", "{{status}}|{{artist}}|{{title}}|{{playerName}}"])
    if code == 0 and out:
        st, ar, ti, pl = (out.split("|") + ["", "", "", ""])[:4]
        info["musique"] = {"etat": st, "artiste": ar, "titre": ti, "lecteur": pl}
    code, out, _ = sh(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"])
    if code == 0:
        m = re.search(r"([\d.]+)", out)
        info["volume"] = {"pourcent": int(float(m.group(1)) * 100) if m else None, "muet": "MUTED" in out}
    for b in sorted(os.listdir("/sys/class/power_supply")) if os.path.isdir("/sys/class/power_supply") else []:
        if b.startswith("BAT"):
            try:
                info["batterie"] = {
                    "pourcent": int(open(f"/sys/class/power_supply/{b}/capacity").read()),
                    "etat": open(f"/sys/class/power_supply/{b}/status").read().strip(),
                }
            except OSError:
                pass
            break
    info["heure"] = time.strftime("%A %d %B %Y, %H:%M")
    return json.dumps(info, ensure_ascii=False, indent=2)


def t_notify(a):
    code, _, err = sh(["notify-send", "-a", "Claude", "-i", "pixelglass-claude",
                       str(a.get("titre", "Claude")), str(a.get("message", ""))])
    return "Notification envoyée." if code == 0 else f"Échec : {err}"


def t_sky(a):
    phase = a.get("ambiance", "auto")
    if phase not in ("dawn", "day", "dusk", "night", "auto"):
        raise ValueError("ambiance : dawn, day, dusk, night ou auto")
    code, _, err = sh(["pixelglass-sky", "--auto"] if phase == "auto" else ["pixelglass-sky", "--set", phase])
    return f"Ciel : {phase}." if code == 0 else f"Échec : {err}"


def t_media(a):
    act = a.get("action", "status")
    m = {"play_pause": "play-pause", "next": "next", "previous": "previous", "play": "play", "pause": "pause"}
    if act == "status":
        code, out, err = sh(["playerctl", "metadata", "--format",
                             "{{status}} — {{artist}} : {{title}} ({{album}}) [{{playerName}}]"])
        return out if code == 0 and out else "Rien ne joue."
    if act not in m:
        raise ValueError("action : play_pause, play, pause, next, previous, status")
    code, _, err = sh(["playerctl", m[act]])
    return "OK." if code == 0 else f"Échec : {err or 'aucun lecteur'}"


def t_volume(a):
    p = max(0, min(100, int(a["pourcent"])))
    sh(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"])
    code, _, err = sh(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", f"{p}%"])
    return f"Volume à {p} %." if code == 0 else f"Échec : {err}"


def t_brightness(a):
    p = max(1, min(100, int(a["pourcent"])))
    code, _, err = sh(["brightnessctl", "-q", "set", f"{p}%"])
    return f"Luminosité à {p} %." if code == 0 else f"Échec : {err}"


def t_screenshot(a):
    if not shutil.which("grim"):
        raise RuntimeError("grim n'est pas installé")
    path = os.path.join(tempfile.gettempdir(), f"pixelglass-claude-{int(time.time())}.png")
    cmd = ["grim", "-s", "0.5"]
    if a.get("zone") == "window":
        w = hypr_json("activewindow") or {}
        if w.get("at"):
            cmd += ["-g", f"{w['at'][0]},{w['at'][1]} {w['size'][0]}x{w['size'][1]}"]
    code, _, err = sh(cmd + [path], timeout=15)
    if code != 0:
        raise RuntimeError(err or "capture impossible")
    data = base64.b64encode(open(path, "rb").read()).decode()
    return [{"type": "image", "data": data, "mimeType": "image/png"},
            {"type": "text", "text": f"Capture (demi-résolution) : {path}"}]


def t_windows(_):
    cl = hypr_json("clients") or []
    rows = [{"classe": c.get("class"), "titre": c.get("title"), "bureau": (c.get("workspace") or {}).get("id"),
             "flottante": c.get("floating"), "adresse": c.get("address")} for c in cl if c.get("mapped", True)]
    return json.dumps(rows, ensure_ascii=False, indent=2)


def t_workspace(a):
    n = int(a["numero"])
    if not 1 <= n <= 10:
        raise ValueError("numéro entre 1 et 10")
    code, out, err = dispatch(f"hl.dsp.focus({{ workspace = {n} }})")
    return f"Bureau {n}." if code == 0 else f"Échec : {err or out}"


def t_focus(a):
    addr = str(a["adresse"])
    if not re.fullmatch(r"0x[0-9a-fA-F]+", addr):
        raise ValueError("adresse invalide (voir list_windows)")
    code, out, err = dispatch(f"hl.dsp.focus({{ window = 'address:{addr}' }})")
    return "OK." if code == 0 else f"Échec : {err or out}"


def desktop_ids():
    ids = {}
    dirs = [os.path.join(HOME, ".local/share/applications"), "/usr/share/applications",
            "/usr/local/share/applications", "/var/lib/flatpak/exports/share/applications"]
    for d in dirs:
        if os.path.isdir(d):
            for f in os.listdir(d):
                if f.endswith(".desktop"):
                    name = f[:-8]
                    try:
                        txt = open(os.path.join(d, f), errors="ignore").read()
                        if re.search(r"^NoDisplay=true", txt, re.M):
                            continue
                        m = re.search(r"^Name=(.+)$", txt, re.M)
                        ids.setdefault(name, m.group(1).strip() if m else name)
                    except OSError:
                        pass
    return ids


def t_apps(_):
    return json.dumps(dict(sorted(desktop_ids().items())), ensure_ascii=False, indent=1)


def t_open_app(a):
    want = str(a["appli"]).strip()
    ids = desktop_ids()
    target = None
    for k, v in ids.items():
        if want.lower() in (k.lower(), v.lower()):
            target = k
            break
    if not target:
        cands = [k for k, v in ids.items() if want.lower() in k.lower() or want.lower() in v.lower()]
        if len(cands) == 1:
            target = cands[0]
        elif cands:
            return "Plusieurs applis correspondent : " + ", ".join(f"{c} ({ids[c]})" for c in cands[:12])
    if not target:
        return "Appli introuvable. Utilise list_apps pour voir les noms."
    subprocess.Popen(["gtk-launch", target], env=ENV, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                     start_new_session=True)
    return f"Lancement de {ids[target]}."


def t_open_url(a):
    url = str(a["url"])
    if not re.match(r"^https?://", url):
        raise ValueError("seulement des liens http(s)")
    subprocess.Popen(["xdg-open", url], env=ENV, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                     start_new_session=True)
    return f"Ouverture de {url}."


def obj(props, req=()):
    return {"type": "object", "properties": props, "required": list(req), "additionalProperties": False}


TOOLS = {
    "desktop_status": (t_status, "État du bureau PixelGlass : ciel, fenêtre active, bureau, musique, volume, batterie, heure.", obj({})),
    "notify": (t_notify, "Affiche une notification sur le bureau.",
               obj({"titre": {"type": "string"}, "message": {"type": "string"}}, ["message"])),
    "set_sky": (t_sky, "Change l'ambiance du fond d'écran pixel (dawn, day, dusk, night) ou revient à auto (suit l'heure).",
                obj({"ambiance": {"type": "string", "enum": ["dawn", "day", "dusk", "night", "auto"]}}, ["ambiance"])),
    "media": (t_media, "Contrôle la musique (Spotify, PRISM…) ou donne ce qui joue.",
              obj({"action": {"type": "string", "enum": ["status", "play_pause", "play", "pause", "next", "previous"]}}, ["action"])),
    "set_volume": (t_volume, "Règle le volume (0-100).", obj({"pourcent": {"type": "integer", "minimum": 0, "maximum": 100}}, ["pourcent"])),
    "set_brightness": (t_brightness, "Règle la luminosité de l'écran (1-100).",
                       obj({"pourcent": {"type": "integer", "minimum": 1, "maximum": 100}}, ["pourcent"])),
    "screenshot": (t_screenshot, "Capture l'écran entier ou la fenêtre active et renvoie l'image.",
                   obj({"zone": {"type": "string", "enum": ["screen", "window"]}})),
    "list_windows": (t_windows, "Liste les fenêtres ouvertes (classe, titre, bureau, adresse).", obj({})),
    "focus_window": (t_focus, "Met une fenêtre au premier plan (adresse donnée par list_windows).",
                     obj({"adresse": {"type": "string"}}, ["adresse"])),
    "focus_workspace": (t_workspace, "Va sur le bureau 1 à 10.", obj({"numero": {"type": "integer", "minimum": 1, "maximum": 10}}, ["numero"])),
    "list_apps": (t_apps, "Liste les applis installées (identifiant → nom).", obj({})),
    "open_app": (t_open_app, "Ouvre une appli installée par son nom ou identifiant (ex. « Spotify », « kitty », « PRISM »).",
                 obj({"appli": {"type": "string"}}, ["appli"])),
    "open_url": (t_open_url, "Ouvre un lien http(s) dans le navigateur par défaut (VOID).", obj({"url": {"type": "string"}}, ["url"])),
}


# ------------------------------------------------------------------ JSON-RPC
def send(msg):
    sys.stdout.write(json.dumps(msg, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def handle(req):
    mid = req.get("id")
    method = req.get("method", "")
    params = req.get("params") or {}
    if mid is None:  # notification
        return
    if method == "initialize":
        send({"jsonrpc": "2.0", "id": mid, "result": {
            "protocolVersion": params.get("protocolVersion", "2025-06-18"),
            "capabilities": {"tools": {"listChanged": False}},
            "serverInfo": SERVER,
            "instructions": "Outils du bureau PixelGlass (Arch Linux + Hyprland) de l'utilisateur. "
                            "Réponds en français. Demande avant de changer volume ou luminosité de façon brusque.",
        }})
    elif method == "ping":
        send({"jsonrpc": "2.0", "id": mid, "result": {}})
    elif method == "tools/list":
        send({"jsonrpc": "2.0", "id": mid, "result": {"tools": [
            {"name": n, "description": d, "inputSchema": s} for n, (_, d, s) in TOOLS.items()]}})
    elif method == "tools/call":
        name = params.get("name")
        args = params.get("arguments") or {}
        if name not in TOOLS:
            send({"jsonrpc": "2.0", "id": mid, "error": {"code": -32602, "message": f"outil inconnu : {name}"}})
            return
        try:
            res = TOOLS[name][0](args)
            content = res if isinstance(res, list) else [{"type": "text", "text": str(res)}]
            send({"jsonrpc": "2.0", "id": mid, "result": {"content": content, "isError": False}})
        except Exception as e:  # l'erreur est rendue à Claude, pas plantée
            send({"jsonrpc": "2.0", "id": mid, "result": {
                "content": [{"type": "text", "text": f"Erreur : {e}"}], "isError": True}})
    else:
        send({"jsonrpc": "2.0", "id": mid, "error": {"code": -32601, "message": f"méthode inconnue : {method}"}})


def main():
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except json.JSONDecodeError:
            send({"jsonrpc": "2.0", "id": None, "error": {"code": -32700, "message": "JSON invalide"}})
            continue
        for r in (req if isinstance(req, list) else [req]):
            handle(r)


if __name__ == "__main__":
    main()
