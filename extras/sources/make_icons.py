"""Icônes d'applis pixel art 24x24 (tuiles façon macOS) + indicateurs du dock."""
import math
import os
import sys

from PIL import Image

OUT = sys.argv[1]  # racine home/ du paquet
S = 24


def hexc(h, a=255):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(4))


def squircle_mask():
    m = [[False] * S for _ in range(S)]
    for y in range(S):
        for x in range(S):
            u = (x + 0.5 - S / 2) / (S / 2 - 0.5)
            v = (y + 0.5 - S / 2) / (S / 2 - 0.5)
            m[y][x] = abs(u) ** 4.2 + abs(v) ** 4.2 <= 1.0
    return m


MASK = squircle_mask()


def tile(top, bottom, outline="#140f26"):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    t, b, o = hexc(top), hexc(bottom), hexc(outline)
    for y in range(S):
        for x in range(S):
            if not MASK[y][x]:
                continue
            edge = any(
                not (0 <= x + dx < S and 0 <= y + dy < S and MASK[y + dy][x + dx])
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            )
            if edge:
                px[x, y] = o
            else:
                c = lerp(t, b, y / (S - 1))
                # bandes (look pixel) : on quantifie le dégradé
                k = int(y / (S - 1) * 5) / 5
                c = lerp(t, b, k)
                px[x, y] = c
    # reflet en haut
    hl = lerp(t, (255, 255, 255, 255), 0.45)
    for x in range(4, S - 4):
        if MASK[2][x]:
            px[x, 2] = hl
    for x in range(3, 6):
        px[x, 3] = lerp(t, (255, 255, 255, 255), 0.25)
    # ombre interne en bas
    sh = lerp(b, (0, 0, 0, 255), 0.25)
    for x in range(4, S - 4):
        px[x, S - 3] = sh
    return im


def stamp(im, art, colors, ox, oy):
    px = im.load()
    for y, row in enumerate(art.strip("\n").split("\n")):
        for x, ch in enumerate(row):
            if ch in colors:
                px[ox + x, oy + y] = hexc(colors[ch])


def save(im, name):
    for mult in (1, 2, 3, 4, 8):
        size = S * mult
        d = os.path.join(OUT, f".local/share/icons/PixelGlass/{size}x{size}/apps")
        os.makedirs(d, exist_ok=True)
        im.resize((size, size), Image.NEAREST).save(os.path.join(d, f"{name}.png"))


def save_as(im, *names):
    for n in names:
        save(im, n)


# ---------- Terminal ----------
im = tile("#2e2a5a", "#161334")
stamp(im, """
#.......
##......
.##.....
..##....
.##.....
##..####
#...####
""", {"#": "#9df2c5"}, 6, 8)
save_as(im, "kitty", "utilities-terminal", "pixelglass-terminal")

# ---------- Fichiers ----------
im = tile("#8fd3ff", "#4a8fe0")
stamp(im, """
oooooo..........
oyyyyyo.........
oyyyyyyoooooooo.
oyyyyyyyyyyyyyo.
oLLLLLLLLLLLLLLo
oyyyyyyyyyyyyyyo
oyyyyyyyyyyyyyyo
oyyyyyyyyyyyyyyo
oyyyyyyyyyyyyyyo
oddddddddddddddo
.oooooooooooooo.
""", {"o": "#6b3c1f", "y": "#ffc96b", "L": "#ffe6a8", "d": "#e89a45"}, 4, 6)
save_as(im, "org.xfce.thunar", "system-file-manager", "folder", "thunar")

# ---------- VOID ----------
im = tile("#2a2a2e", "#050506", outline="#000000")
c = (11.5, 11.5)
px = im.load()
for y in range(S):
    for x in range(S):
        if not MASK[y][x] or px[x, y] == hexc("#000000"):
            continue
        d = math.hypot(x - c[0], y - c[1])
        ang = math.atan2(y - c[1], x - c[0])
        lit = 0.5 + 0.5 * math.cos(ang + 2.3)  # éclat en haut à gauche
        if d < 5.4:
            px[x, y] = hexc("#000000")
        elif d < 6.6:
            px[x, y] = hexc("#ffffff") if lit > 0.35 else hexc("#b8b8c4")
        elif d < 8.0 and (x + y) % 2 == 0 and lit > 0.2:
            px[x, y] = hexc("#6e6e7c")
        elif d < 9.4 and (x % 2 == 0 and y % 2 == 0) and lit > 0.55:
            px[x, y] = hexc("#44444e")
save_as(im, "void", "pixelglass-void")

# ---------- PRISM ----------
im = tile("#4b2f86", "#1c1240")
stamp(im, """
.....W.....
....WwW....
...WwwwW...
...WwwwW...
..WwwwwwW..
..WwwwwwW..
.WwwwwwwwW.
.WWWWWWWWW.
""", {"W": "#fff6ea", "w": "#b9a8ff"}, 6, 7)
# faisceaux
beam_in = [(1, 13), (2, 13), (3, 13), (4, 12), (5, 12), (6, 12), (7, 12)]
for x, y in beam_in:
    px = im.load()
    px[x + 1, y] = hexc("#ffffff")
rain = ["#ff6b8b", "#ffb36b", "#ffe66b", "#7bf29a", "#6bc8ff", "#a98bff"]
px = im.load()
for i, col in enumerate(rain):
    for x in range(15, 22):
        y = 11 + i + (x - 15) // 3
        if 0 <= y < S and MASK[y][x]:
            px[x, y] = hexc(col)
save_as(im, "prism", "pixelglass-prism", "video-player", "multimedia-video-player")

# ---------- Réglages ----------
im = tile("#c9c4d8", "#7d7796")
stamp(im, """
.....oo.oo.....
...o.oGGGo.o...
..oGooGGGooGo..
..oGGGGGGGGGo..
...oGGoooGGo...
.ooGGo...oGGoo.
.oGGGo...oGGGo.
.ooGGo...oGGoo.
...oGGoooGGo...
..oGGGGGGGGGo..
..oGooGGGooGo..
...o.oGGGo.o...
.....oo.oo.....
""", {"o": "#2a2540", "G": "#efeaf8"}, 5, 5)
save_as(im, "pixelglass-settings", "preferences-system")

# ---------- Lanceur ----------
im = tile("#fff6ea", "#f2a07b")
for gy in range(3):
    for gx in range(3):
        x0, y0 = 6 + gx * 5, 6 + gy * 5
        colors = ["#ff7b9c", "#6bc8ff", "#7bf29a", "#ffd479", "#a98bff", "#ff9e5e", "#6bc8ff", "#ff7b9c", "#ffd479"]
        for yy in range(y0, y0 + 3):
            for xx in range(x0, x0 + 3):
                im.load()[xx, yy] = hexc(colors[gy * 3 + gx])
save_as(im, "pixelglass-launcher")

# ---------- Éditeur ----------
im = tile("#fff6ea", "#e3d4bf")
stamp(im, """
...............oo
..............oPPo
.............oPPo.
LLLLLLLL....oPPo..
...........oPPo...
LLLLLLLL..oPPo....
.........oPPo.....
LLLLLL..oPPo......
........oyo.......
LLLL....oo........
""", {"L": "#8a7a9a", "o": "#2a2540", "P": "#ff7b9c", "y": "#ffd479"}, 4, 6)
save_as(im, "org.xfce.mousepad", "accessories-text-editor", "mousepad")

# ---------- Moniteur (btop) ----------
im = tile("#1f3b3a", "#0d1a1f")
pts = [(4, 15), (6, 15), (8, 11), (10, 13), (12, 7), (14, 14), (16, 10), (18, 12), (19, 12)]
px = im.load()
for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
    n = max(abs(x2 - x1), abs(y2 - y1))
    for k in range(n + 1):
        x = round(x1 + (x2 - x1) * k / n)
        y = round(y1 + (y2 - y1) * k / n)
        px[x, y] = hexc("#7bf29a")
        if y + 1 < S - 3:
            for yy in range(y + 1, 18):
                if (x + yy) % 2 == 0:
                    px[x, yy] = hexc("#2f6b52")
save_as(im, "btop", "utilities-system-monitor")


# ---------- Musique (Spotify complet) : disque vinyle + note ----------
im = tile("#2b2350", "#120d24")
px = im.load()
c = (11.5, 12.0)
for y in range(S):
    for x in range(S):
        if not MASK[y][x]:
            continue
        d = math.hypot(x - c[0], y - c[1])
        if d <= 8.4 and px[x, y][3] and px[x, y] != hexc("#140f26"):
            if d < 1.6:
                px[x, y] = hexc("#140f26")
            elif d < 3.6:
                px[x, y] = hexc("#ff7b9c") if d < 3.0 else hexc("#ffd479")
            elif d > 7.6:
                px[x, y] = hexc("#3a2f60")
            else:
                ring = int(d) % 2 == 0
                px[x, y] = hexc("#0b0817") if ring else hexc("#1c1535")
for (x, y) in ((7, 7), (8, 6), (9, 6), (6, 8)):
    px[x, y] = hexc("#8a7ab0")
stamp(im, """
...##
...#o#
...#.o
...#..
.###..
####..
.##...
""", {"#": "#9df2c5", "o": "#9df2c5"}, 15, 2)
save_as(im, "pixelglass-music", "spotify", "spotify-client")

# ---------- Musique Lite : cassette ----------
im = tile("#ff9e7a", "#e0603f")
stamp(im, """
oooooooooooooooo
oCCCCCCCCCCCCCCo
oCLLLLLLLLLLLLCo
oCLwwwwwwwwwwLCo
oCLwKKwwwwKKwLCo
oCLwKKwwwwKKwLCo
oCLwwwwwwwwwwLCo
oCLLLLLLLLLLLLCo
oCCCCddddddCCCCo
oCCCdCCCCCCdCCCo
oooooooooooooooo
""", {"o": "#2a1830", "C": "#2b2350", "L": "#fff6ea", "w": "#ffd479", "K": "#2a1830", "d": "#5b4a86"}, 4, 7)
save_as(im, "pixelglass-music-lite")


# ---------- Assistant (Claude) : bulle de dialogue + étincelle ----------
im = tile("#a98bff", "#5b3fa8")
stamp(im, """
..oooooooooooo..
.oWWWWWWWWWWWWo.
oWWWWWWWWWWWWWWo
oWWWWWWWWsWWWWWo
oWWWWWWWsssWWWWo
oWWWWWsssssssWWo
oWWWWWWWsssWWWWo
oWWWWWWWWsWWWWWo
.oWWWWWWWWWWWWo.
..oooWWoooooooo.
....oWo.........
....oo..........
""", {"o": "#2a1850", "W": "#fff6ea", "s": "#ff7b9c"}, 4, 5)
save_as(im, "pixelglass-claude", "pixelglass-assistant")

# ---------- PixelGlass Code : chevrons </> ----------
im = tile("#2a3d6b", "#121a33")
stamp(im, """
...b.........b...
..bb....p....bb..
.bb....pp.....bb.
bb.....p.......bb
.bb...pp......bb.
..bb..p......bb..
...b.pp......b...
.....p...........
""", {"b": "#6bc8ff", "p": "#ff7b9c"}, 3, 8)
save_as(im, "pixelglass-code", "code-oss", "com.visualstudio.code.oss", "visual-studio-code", "code")

# ---------- Navigateur de secours (chromium = VOID lite) ----------
# (on garde l'icône chromium d'origine, VOID a la sienne)

# ---------- index.theme ----------
sizes = [S * m for m in (1, 2, 3, 4, 8)]
theme = ["[Icon Theme]", "Name=PixelGlass", "Comment=Icônes pixel art PixelGlass",
         "Inherits=Papirus-Dark,Adwaita,hicolor",
         "Directories=" + ",".join(f"{s}x{s}/apps" for s in sizes), ""]
for s in sizes:
    theme += [f"[{s}x{s}/apps]", f"Size={s}", "Context=Applications", "Type=Fixed", ""]
with open(os.path.join(OUT, ".local/share/icons/PixelGlass/index.theme"), "w") as f:
    f.write("\n".join(theme))

# ---------- Images du dock (indicateurs pixel) ----------
dd = os.path.join(OUT, ".local/share/nwg-dock-hyprland/images")
os.makedirs(dd, exist_ok=True)


def svg(w, h, rects, fill="#fff6ea"):
    body = "".join(f'<rect x="{x}" y="{y}" width="{rw}" height="{rh}" fill="{c or fill}"/>' for x, y, rw, rh, c in rects)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" shape-rendering="crispEdges">{body}</svg>\n'


files = {
    "task-empty.svg": svg(24, 6, []),
    "task-single.svg": svg(24, 6, [(10, 1, 4, 4, None)]),
    "task-multiple.svg": svg(24, 6, [(6, 1, 4, 4, None), (14, 1, 4, 4, None)]),
    "task-empty-vertical.svg": svg(6, 24, []),
    "task-single-vertical.svg": svg(6, 24, [(1, 10, 4, 4, None)]),
    "task-multiple-vertical.svg": svg(6, 24, [(1, 6, 4, 4, None), (1, 14, 4, 4, None)]),
}
for n, c in files.items():
    with open(os.path.join(dd, n), "w") as f:
        f.write(c)
# grid.svg / icon-missing.svg : versions pixel
cells = []
for gy in range(3):
    for gx in range(3):
        cells.append((3 + gx * 7, 3 + gy * 7, 4, 4, None))
with open(os.path.join(dd, "grid.svg"), "w") as f:
    f.write(svg(24, 24, cells))
miss = [(6, 4, 12, 2, None), (16, 6, 2, 5, None), (11, 11, 6, 2, None), (11, 13, 2, 3, None), (11, 18, 2, 2, None)]
with open(os.path.join(dd, "icon-missing.svg"), "w") as f:
    f.write(svg(24, 24, miss))
print("ok")
