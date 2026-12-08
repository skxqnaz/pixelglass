#!/usr/bin/env python3
"""PixelGlass — générateur de fond d'écran pixel art.

Dessine une scène de lac de montagne en basse résolution (pixel ~6 px),
puis l'agrandit en plus-proche-voisin à la résolution exacte de l'écran.
Quatre ambiances : dawn, day, dusk, night.

    wallgen.py --width 1920 --height 1080 --out ~/.local/share/pixelglass/walls
"""
import argparse
import math
import os
import random

from PIL import Image

BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def dither_pick(c1, c2, t, x, y):
    """Choisit c1 ou c2 selon t avec une trame de Bayer 4x4."""
    return c2 if t * 16 > BAYER4[y % 4][x % 4] + 0.5 else c1


PALETTES = {
    "dawn": {
        "sky": ["#2b2350", "#5b3f7a", "#a35a86", "#e98a8c", "#f7b99a", "#fde2b8"],
        "orb": "#fff1c9", "orb_glow": "#ffd6a0", "orb_y": 0.58, "orb_x": 0.70, "moon": False,
        "far": "#8e6a9c", "far_snow": "#f2c6c9", "mid": "#5c4377", "near": "#3a2a55",
        "tree": "#2a1e42", "ground": "#241a39", "ground_top": "#4b3466",
        "cloud": "#f6b9b4", "cloud_shade": "#c98aa3", "stars": 0.35, "window": "#ffd27a",
        "water_dark": 0.72, "fireflies": False, "smoke": True,
    },
    "day": {
        "sky": ["#3d7fd6", "#5c9be6", "#80b6ef", "#a6cff5", "#cbe6fa", "#eaf6ff"],
        "orb": "#fffbe8", "orb_glow": "#fff0b8", "orb_y": 0.18, "orb_x": 0.78, "moon": False,
        "far": "#8fb0d6", "far_snow": "#f4f8ff", "mid": "#5f9a7a", "near": "#3f7a5e",
        "tree": "#2b5a48", "ground": "#2a4a3c", "ground_top": "#6fae6a",
        "cloud": "#ffffff", "cloud_shade": "#cfe2f5", "stars": 0.0, "window": "#a9d2ff",
        "water_dark": 0.82, "fireflies": False, "smoke": False,
    },
    "dusk": {
        "sky": ["#1f1840", "#45306e", "#8a3f7c", "#d65a6f", "#f28a5b", "#ffc46b"],
        "orb": "#ffe08a", "orb_glow": "#ff9e5e", "orb_y": 0.66, "orb_x": 0.32, "moon": False,
        "far": "#7a4a82", "far_snow": "#ffb08a", "mid": "#4f2f66", "near": "#33204d",
        "tree": "#22163a", "ground": "#1c1330", "ground_top": "#4a2b5a",
        "cloud": "#ff9f7a", "cloud_shade": "#b9567a", "stars": 0.25, "window": "#ffcc66",
        "water_dark": 0.7, "fireflies": False, "smoke": True,
    },
    "night": {
        "sky": ["#07071a", "#0e1030", "#191a48", "#2a2560", "#3c2f72", "#523d84"],
        "orb": "#f3f0ff", "orb_glow": "#9a8fe0", "orb_y": 0.2, "orb_x": 0.24, "moon": True,
        "far": "#2f2c62", "far_snow": "#8f8ccc", "mid": "#1f1d48", "near": "#161437",
        "tree": "#0e0d27", "ground": "#0b0a1f", "ground_top": "#1f1b45",
        "cloud": "#3a3772", "cloud_shade": "#26245a", "stars": 1.0, "window": "#ffc65a",
        "water_dark": 0.62, "fireflies": True, "smoke": True,
    },
}


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[(0, 0, 0)] * w for _ in range(h)]

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def get(self, x, y):
        return self.px[y][x]

    def blend(self, x, y, c, a):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = lerp(self.px[y][x], c, a)

    def to_image(self):
        img = Image.new("RGB", (self.w, self.h))
        img.putdata([p for row in self.px for p in row])
        return img


def ridge(w, rng, base, amp, octaves=4, rough=0.5, freq=1.0):
    """Ligne de crête 1D (bruit de valeur fractal)."""
    pts = [0.0] * w
    a, f = 1.0, freq
    norm = 0.0
    for _ in range(octaves):
        n = max(2, int(w / 64 * f) + 2)
        knots = [rng.uniform(-1, 1) for _ in range(n + 2)]
        for x in range(w):
            u = x / w * n
            i = int(u)
            t = u - i
            t = t * t * (3 - 2 * t)
            pts[x] += a * (knots[i] * (1 - t) + knots[i + 1] * t)
        norm += a
        a *= rough
        f *= 2.1
    return [base - amp * (p / norm) for p in pts]


def draw_sky(cv, pal, horizon):
    stops = [hexc(c) for c in pal["sky"]]
    n = len(stops) - 1
    for y in range(horizon):
        t = y / max(1, horizon - 1) * n
        i = min(int(t), n - 1)
        f = t - i
        # bandes franches + trame seulement dans la zone de transition
        f = max(0.0, (f - 0.55) / 0.45)
        for x in range(cv.w):
            cv.set(x, y, dither_pick(stops[i], stops[i + 1], f, x, y))


def draw_stars(cv, pal, horizon, rng):
    if pal["stars"] <= 0:
        return
    count = int(cv.w * horizon / 90 * pal["stars"])
    for _ in range(count):
        x = rng.randrange(cv.w)
        y = rng.randrange(int(horizon * 0.85))
        fade = 1 - y / horizon
        if rng.random() > fade + 0.15:
            continue
        b = rng.random()
        col = (255, 250, 235) if b > 0.4 else (190, 200, 255)
        cv.blend(x, y, col, 0.55 + 0.45 * fade)
        if b > 0.965 and pal["stars"] > 0.5:  # étoile en croix
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                cv.blend(x + dx, y + dy, col, 0.45)


def draw_orb(cv, pal, horizon, unit):
    cx = int(cv.w * pal["orb_x"])
    cy = int(horizon * pal["orb_y"])
    r = max(5, int(unit * 9))
    glow = hexc(pal["orb_glow"])
    orb = hexc(pal["orb"])
    # halo tramé en anneaux
    rings = ((r * 2.0, 0.05), (r * 1.5, 0.12)) if pal["moon"] else ((r * 2.8, 0.06), (r * 2.1, 0.12), (r * 1.5, 0.22))
    for ring, alpha in rings:
        R = int(ring)
        for y in range(cy - R, cy + R + 1):
            for x in range(cx - R, cx + R + 1):
                d = math.hypot(x - cx, y - cy)
                if d <= R and BAYER4[y % 4][x % 4] < alpha * 40:
                    if 0 <= y < horizon:
                        cv.blend(x, y, glow, 0.55)
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx + 0.5, y - cy + 0.5)
            if d <= r and 0 <= y < horizon:
                c = orb
                if d > r - 1.2:
                    c = lerp(orb, glow, 0.35)
                cv.set(x, y, c)
    if pal["moon"]:
        # ombre douce côté droit + 3 petits cratères
        shade = lerp(orb, hexc(pal["orb_glow"]), 0.5)
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if math.hypot(x - cx, y - cy) <= r and (x - cx) > r * 0.35 and (x + y) % 2 == 0:
                    cv.set(x, y, shade)
        for dx, dy, mr in ((-r // 3, -r // 4, 1), (r // 5, r // 3, 1), (-r // 6, r // 2, 0)):
            for y in range(cy + dy - mr, cy + dy + mr + 1):
                for x in range(cx + dx - mr, cx + dx + mr + 1):
                    cv.set(x, y, shade)
    return cx, cy, r


def draw_cloud(cv, x0, y0, size, pal, rng, horizon):
    """Cumulus pixel : base plate, bosses arrondies, 3 tons + liseré."""
    body = hexc(pal["cloud"])
    shade = hexc(pal["cloud_shade"])
    light = lerp(body, (255, 255, 255), 0.45)
    n = rng.randint(4, 7)
    width = size * n * 1.25
    puffs = []
    for i in range(n):
        u = (i + 0.5) / n
        px = x0 - width / 2 + u * width + rng.uniform(-1, 1)
        hump = math.sin(u * math.pi)  # plus haut au centre
        pr = size * (0.75 + 0.9 * hump) * rng.uniform(0.85, 1.1)
        puffs.append((px, y0 - pr * 0.35, pr))
    base = y0 + size * 0.45
    minx = int(x0 - width / 2 - size * 2)
    maxx = int(x0 + width / 2 + size * 2)
    miny = int(min(p[1] - p[2] for p in puffs)) - 1
    mask = {}
    for y in range(miny, int(base) + 1):
        for x in range(minx, maxx + 1):
            for px, py, pr in puffs:
                d = math.hypot(x - px, (y - py) * 1.15)
                if d <= pr:
                    # normale approx. : éclairage depuis le haut-gauche
                    nx, ny = (x - px) / pr, (y - py) / pr
                    mask[(x, y)] = min(mask.get((x, y), 9), -nx * 0.5 - ny)
                    break
    for (x, y), lum in mask.items():
        if not (0 <= y < horizon):
            continue
        if y > base - size * 0.5:
            c = shade
        elif lum > 0.55:
            c = light
        elif lum < -0.35:
            c = lerp(body, shade, 0.5) if BAYER4[y % 4][x % 4] < 8 else body
        else:
            c = body
        cv.set(x, y, c)
    # voile effiloché sous le nuage
    for k in range(2):
        yy = int(base) + 2 + k * 2
        x1 = int(x0 - width * (0.7 - k * 0.15))
        x2 = int(x0 + width * (0.45 - k * 0.1))
        for x in range(x1, x2):
            if 0 <= yy < horizon and rng.random() < 0.85:
                cv.blend(x, yy, shade, 0.45 - k * 0.15)


def draw_mountains(cv, pal, horizon, rng, unit):
    far = hexc(pal["far"])
    snow = hexc(pal["far_snow"])
    sky_low = hexc(pal["sky"][-1])
    r1 = ridge(cv.w, rng, horizon * 0.70, horizon * 0.36, octaves=5, rough=0.52, freq=1.1)
    peak = min(r1)
    dark = lerp(far, hexc(pal["mid"]), 0.45)
    snow_dark = lerp(snow, far, 0.45)
    # pente lissée : versant éclairé (gauche) / à l'ombre (droite)
    sm = [sum(r1[max(0, x - 2):x + 3]) / len(r1[max(0, x - 2):x + 3]) for x in range(cv.w)]
    for x in range(cv.w):
        top = int(r1[x])
        slope = sm[min(cv.w - 1, x + 1)] - sm[max(0, x - 1)]
        for y in range(max(0, top), horizon):
            depth = (y - top) / max(1, horizon - top)
            # l'ombre « coule » en diagonale vers le bas
            k = min(cv.w - 1, max(0, x - int((y - top) * 0.8)))
            sl = sm[min(cv.w - 1, k + 1)] - sm[max(0, k - 1)] if y - top < 14 else slope
            shadow = sl > 0.15
            c = dark if shadow else far
            c = lerp(c, sky_low, 0.22 * (1 - depth))
            cap = 2 + int((horizon - top) * 0.10)
            if (y - top) < cap and top < peak + (horizon - peak) * 0.5:
                c = snow_dark if shadow else snow
            elif (y - top) == cap and top < peak + (horizon - peak) * 0.5 and (x + y) % 2 == 0:
                c = snow_dark if shadow else snow
            cv.set(x, y, c)
    mid = hexc(pal["mid"])
    r2 = ridge(cv.w, rng, horizon * 0.90, horizon * 0.12, octaves=4, rough=0.5, freq=1.6)
    for x in range(cv.w):
        top = int(r2[x])
        for y in range(max(0, top), horizon):
            cv.set(x, y, mid)
        if 0 <= top < horizon:
            cv.set(x, top, lerp(mid, snow, 0.18))
    return r2


def draw_pine(cv, x, base, h, col, light=None, trunk=True):
    for i in range(h):
        y = base - i
        if trunk:
            half = max(0, int((h - i) * 0.42 + (1 if (h - i) % 3 == 0 else 0)))
            if i < 2:
                half = 0
        else:
            half = int((h - i) * 0.45)
        for dx in range(-half, half + 1):
            cv.set(x + dx, y, col)
        if light and half > 0:
            cv.set(x + half, y, light)
    cv.set(x, base - h, col)


def draw_treeline(cv, pal, ridge_line, horizon, rng, unit):
    tree = hexc(pal["tree"])
    x = 0
    while x < cv.w:
        top = int(ridge_line[min(x, cv.w - 1)])
        if top < horizon - 1:
            h = rng.randint(4, 8)
            draw_pine(cv, x, min(horizon - 1, top + 4), h, tree, trunk=False)
        x += rng.randint(2, 4)


def draw_water(cv, pal, horizon, rng, orb):
    """Reflet du ciel et des montagnes, assombri, avec scintillements."""
    dark = pal["water_dark"]
    deep = hexc(pal["ground"])
    h = cv.h - horizon
    for y in range(horizon, cv.h):
        dy = y - horizon
        src_y = horizon - 1 - int(dy * 1.15)
        t = dy / max(1, h)
        for x in range(cv.w):
            if src_y >= 0:
                wob = int(math.sin((y * 0.9) + x * 0.05) * (1 + t * 2))
                sx = min(cv.w - 1, max(0, x + wob))
                c = cv.get(sx, src_y)
            else:
                c = deep
            c = lerp(c, deep, (1 - dark) + t * 0.35)
            cv.set(x, y, c)
    # lignes de scintillement
    sparkle = lerp(hexc(pal["orb"]), (255, 255, 255), 0.3)
    cx, cy, r = orb
    for y in range(horizon + 1, cv.h, 2):
        for _ in range(max(2, cv.w // 40)):
            x = rng.randrange(cv.w)
            ln = rng.randint(2, 6)
            for k in range(ln):
                cv.blend(x + k, y, sparkle, 0.18)
    # traînée de l'astre
    if cy < horizon:
        for y in range(horizon + 1, cv.h):
            dy = y - horizon
            if (dy % 3) == 2:
                continue
            half = int(r * (1.1 - dy / (cv.h - horizon) * 0.5)) + rng.randint(-2, 2)
            for x in range(cx - half, cx + half):
                if rng.random() < 0.55:
                    cv.blend(x, y, sparkle, 0.6 if not pal["moon"] else 0.42)
    # ligne d'horizon nette
    for x in range(cv.w):
        cv.blend(x, horizon, sparkle, 0.12)


def draw_shore(cv, pal, rng, unit):
    """Rive au premier plan : herbe, cabane, sapins, lucioles."""
    W, H = cv.w, cv.h
    ground = hexc(pal["ground"])
    top = hexc(pal["ground_top"])
    tree = hexc(pal["tree"])
    shore = ridge(W, rng, H - int(H * 0.10), H * 0.06, octaves=3, rough=0.5, freq=0.9)
    # la rive monte à gauche (là où est la cabane)
    for x in range(W):
        lift = max(0.0, (0.34 - x / W)) * H * 0.42
        shore[x] -= lift
    for x in range(W):
        s = int(shore[x])
        for y in range(max(0, s), H):
            cv.set(x, y, ground)
        cv.set(x, s, top)
        if rng.random() < 0.35:
            cv.set(x, s - 1, top)
        if rng.random() < 0.08:
            cv.set(x, s - 2, top)
    # cabane
    cab_x = int(W * 0.13)
    base = int(shore[cab_x]) + 1
    cw, ch = max(12, int(unit * 16)), max(8, int(unit * 10))
    wall = lerp(ground, top, 0.55)
    wall_dark = lerp(ground, top, 0.3)
    roof = lerp(tree, (0, 0, 0), 0.25)
    for y in range(base - ch, base):
        for x in range(cab_x, cab_x + cw):
            cv.set(x, y, wall if (y - base) % 2 else wall_dark)
    for i in range(cw // 2 + 3):
        y = base - ch - i
        for x in range(cab_x - 2 + i, cab_x + cw + 2 - i):
            cv.set(x, y, roof)
        cv.set(cab_x - 2 + i, y, lerp(roof, top, 0.6))
    # cheminée
    chx = cab_x + cw - 4
    for y in range(base - ch - cw // 2 + 1, base - ch - 2):
        cv.set(chx, y, roof)
        cv.set(chx + 1, y, roof)
    # fenêtre lumineuse + halo
    win = hexc(pal["window"])
    wx, wy = cab_x + 3, base - ch + 3
    for y in range(wy, wy + 3):
        for x in range(wx, wx + 4):
            cv.set(x, y, win)
    cv.set(wx + 2, wy, lerp(win, wall, 0.6))
    cv.set(wx + 2, wy + 1, lerp(win, wall, 0.6))
    cv.set(wx + 2, wy + 2, lerp(win, wall, 0.6))
    if pal["stars"] > 0.2:
        for y in range(wy - 4, wy + 8):
            for x in range(wx - 5, wx + 10):
                d = math.hypot(x - wx - 1.5, y - wy - 1)
                if 3 < d < 7 and BAYER4[y % 4][x % 4] < 4:
                    cv.blend(x, y, win, 0.35)
        # reflet sur l'eau
    # porte
    for y in range(base - 5, base):
        for x in range(cab_x + cw - 8, cab_x + cw - 5):
            cv.set(x, y, roof)
    # fumée
    if pal["smoke"]:
        sm = lerp(hexc(pal["sky"][3]), (255, 255, 255), 0.25)
        sx, sy = chx, base - ch - cw // 2 - 1
        for i in range(9):
            ox = int(math.sin(i * 0.9) * 1.6) + i // 3
            for k in range(1 + i // 3):
                cv.blend(sx + ox + k, sy - i * 2, sm, 0.55 - i * 0.05)
    # sapins de premier plan
    for tx, th in ((0.03, 26), (0.07, 18), (0.29, 21), (0.33, 14), (0.93, 30), (0.975, 22), (0.885, 16)):
        x = int(W * tx)
        draw_pine(cv, x, int(shore[min(x, W - 1)]) + 2, int(th * unit), tree, lerp(tree, top, 0.35))
    # ponton
    px0 = int(W * 0.20)
    py = int(shore[px0]) + 1
    plank = lerp(wall, (0, 0, 0), 0.2)
    for x in range(px0, px0 + int(W * 0.09)):
        cv.set(x, py, plank)
        if (x - px0) % 6 == 0:
            for y in range(py + 1, py + 4):
                cv.set(x, y, roof)
    # lucioles
    if pal["fireflies"]:
        ff = hexc("#d8ff8a")
        for _ in range(int(W / 18)):
            x = rng.randrange(W)
            y = int(shore[x]) - rng.randint(2, int(H * 0.16))
            cv.set(x, y, ff)
            cv.blend(x + 1, y, ff, 0.35)
            cv.blend(x - 1, y, ff, 0.35)
            cv.blend(x, y + 1, ff, 0.35)
            cv.blend(x, y - 1, ff, 0.35)
    return shore


def render(phase, W, H, seed=42):
    pal = PALETTES[phase]
    scale = max(3, round(H / 180))
    bw, bh = math.ceil(W / scale), math.ceil(H / scale)
    unit = bh / 180
    rng = random.Random(seed)
    cv = Canvas(bw, bh)
    horizon = int(bh * 0.64)
    draw_sky(cv, pal, horizon)
    draw_stars(cv, pal, horizon, random.Random(seed + 1))
    orb = draw_orb(cv, pal, horizon, unit)
    crng = random.Random(seed + 2)
    for i in range(max(3, bw // 70)):
        x = int((i + crng.uniform(0.1, 0.8)) * bw / max(3, bw // 70))
        y = int(horizon * crng.uniform(0.16, 0.5))
        ocx, ocy, orr = orb
        if abs(x - ocx) < orr * 5 and abs(y - ocy) < orr * 3:   # pas de nuage devant l'astre
            x = (x + orr * 9) % bw
        draw_cloud(cv, x, y, max(3, int(unit * crng.uniform(3.5, 6))), pal, crng, horizon)
    mrng = random.Random(seed + 3)
    r2 = draw_mountains(cv, pal, horizon, mrng, unit)
    draw_treeline(cv, pal, r2, horizon, mrng, unit)
    draw_water(cv, pal, horizon, random.Random(seed + 4), orb)
    draw_shore(cv, pal, random.Random(seed + 5), unit)
    img = cv.to_image().resize((bw * scale, bh * scale), Image.NEAREST)
    return img.crop((0, 0, W, H))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--width", type=int, default=1920)
    ap.add_argument("--height", type=int, default=1080)
    ap.add_argument("--out", default=os.path.expanduser("~/.local/share/pixelglass/walls"))
    ap.add_argument("--phase", choices=list(PALETTES) + ["all"], default="all")
    ap.add_argument("--seed", type=int, default=42)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    phases = list(PALETTES) if a.phase == "all" else [a.phase]
    for p in phases:
        path = os.path.join(a.out, f"{p}.png")
        render(p, a.width, a.height, a.seed).save(path, optimize=True)
        print(path)


if __name__ == "__main__":
    main()
