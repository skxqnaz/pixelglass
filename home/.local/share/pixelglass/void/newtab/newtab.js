// VOID · édition PixelGlass — nouvel onglet : ciel pixel animé qui suit l'heure, horloge, recherche, raccourcis.
"use strict";

const ENGINE = "https://www.google.com/search?q=";
const TILES = [
  { n: "YouTube", u: "https://www.youtube.com", g: "", c: "#ff7b9c" },
  { n: "Twitch", u: "https://www.twitch.tv", g: "", c: "#a98bff" },
  { n: "GitHub", u: "https://github.com", g: "", c: "#fff6ea" },
  { n: "Claude", u: "https://claude.ai/new", g: "", c: "#f2a07b" },
  { n: "Spotify", u: "https://open.spotify.com", g: "", c: "#9df2c5" },
  { n: "Gmail", u: "https://mail.google.com", g: "", c: "#ffd479" },
];

// ---------------------------------------------------------------- recherche
const q = document.getElementById("q");
document.getElementById("search").addEventListener("submit", (e) => {
  e.preventDefault();
  const v = q.value.trim();
  if (!v) return;
  const looksUrl = /^[\w-]+(\.[\w-]+)+(\/\S*)?$/.test(v) || /^https?:\/\//.test(v);
  location.href = looksUrl ? (v.startsWith("http") ? v : "https://" + v) : ENGINE + encodeURIComponent(v);
});
document.addEventListener("keydown", (e) => {
  if (document.activeElement !== q && e.key.length === 1 && !e.ctrlKey && !e.metaKey && !e.altKey) q.focus();
});

const tiles = document.getElementById("tiles");
for (const t of TILES) {
  const a = document.createElement("a");
  a.className = "tile"; a.href = t.u; a.style.setProperty("--c", t.c);
  a.innerHTML = `<span class="ico">${t.g}</span><span>${t.n}</span>`;
  tiles.appendChild(a);
}

// ---------------------------------------------------------------- heure
const PH = {
  dawn:  { name: "aube", hello: "Bonjour", sky: ["#2b2350", "#5b3f7a", "#a35a86", "#e98a8c", "#f7b99a", "#fde2b8"], far: "#8e6a9c", mid: "#5c4377", stars: .35, orb: "#fff1c9", ox: .7, oy: .62 },
  day:   { name: "jour", hello: "Bonne journée", sky: ["#3d7fd6", "#5c9be6", "#80b6ef", "#a6cff5", "#cbe6fa", "#eaf6ff"], far: "#8fb0d6", mid: "#5f9a7a", stars: 0, orb: "#fffbe8", ox: .78, oy: .2 },
  dusk:  { name: "crépuscule", hello: "Bonsoir", sky: ["#1f1840", "#45306e", "#8a3f7c", "#d65a6f", "#f28a5b", "#ffc46b"], far: "#7a4a82", mid: "#4f2f66", stars: .25, orb: "#ffe08a", ox: .32, oy: .7 },
  night: { name: "nuit", hello: "Bonne nuit", sky: ["#07071a", "#0e1030", "#191a48", "#2a2560", "#3c2f72", "#523d84"], far: "#2f2c62", mid: "#1f1d48", stars: 1, orb: "#f3f0ff", ox: .24, oy: .22 },
};
function phaseOf(h) { return h >= 6 && h < 9 ? "dawn" : h >= 9 && h < 18 ? "day" : h >= 18 && h < 21 ? "dusk" : "night"; }

function tick() {
  const d = new Date();
  document.getElementById("clock").textContent =
    String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0");
  const p = PH[phaseOf(d.getHours())];
  document.getElementById("hello").textContent = p.hello + " ✦";
  document.getElementById("phase").textContent = p.name;
  document.getElementById("date").textContent = d.toLocaleDateString("fr-FR", { weekday: "long", day: "numeric", month: "long" });
  if (p !== cur) { cur = p; buildScene(); }
}

// ---------------------------------------------------------------- ciel pixel (canvas 320x180, agrandi sans lissage)
const cv = document.getElementById("sky");
const ctx = cv.getContext("2d");
const W = 320, H = 180, HZ = 118;
const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
let cur = null, base = null, stars = [], flies = [];
let seed = 7;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);

function hex(h) { return [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16)); }
function ridge(baseY, amp, f, s) {
  seed = s; const k = Array.from({ length: 40 }, () => rnd() * 2 - 1); const out = [];
  for (let x = 0; x < W; x++) {
    let v = 0, a = 1, n = 0, fr = f;
    for (let o = 0; o < 4; o++) {
      const u = (x / W) * 6 * fr + o * 3.1, i = Math.floor(u), t = u - i, s2 = t * t * (3 - 2 * t);
      v += a * (k[i % 40] * (1 - s2) + k[(i + 1) % 40] * s2); n += a; a *= .5; fr *= 2;
    }
    out.push(baseY - amp * (v / n));
  }
  return out;
}

function buildScene() {
  const img = ctx.createImageData(W, H), px = img.data, p = cur, st = p.sky.map(hex);
  const set = (x, y, c) => { if (x < 0 || y < 0 || x >= W || y >= H) return; const i = (y * W + x) * 4; px[i] = c[0]; px[i + 1] = c[1]; px[i + 2] = c[2]; px[i + 3] = 255; };
  const get = (x, y) => { const i = (y * W + x) * 4; return [px[i], px[i + 1], px[i + 2]]; };
  for (let y = 0; y < HZ; y++) {
    const t = (y / (HZ - 1)) * 5, i = Math.min(4, Math.floor(t)); let f = t - i; f = Math.max(0, (f - .55) / .45);
    for (let x = 0; x < W; x++) set(x, y, f * 16 > BAYER[y % 4][x % 4] + .5 ? st[i + 1] : st[i]);
  }
  // astre
  const cx = Math.round(W * p.ox), cy = Math.round(HZ * p.oy), r = 9, oc = hex(p.orb);
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r && cy + y < HZ) set(cx + x, cy + y, oc);
  // montagnes
  const far = hex(p.far), mid = hex(p.mid), snow = [255, 246, 234], r1 = ridge(HZ * .7, HZ * .34, 1, 11), r2 = ridge(HZ * .92, HZ * .1, 1.6, 29);
  for (let x = 0; x < W; x++) {
    for (let y = Math.floor(r1[x]); y < HZ; y++) set(x, y, y - r1[x] < 3 && r1[x] < HZ * .55 ? snow.map((v, k) => (v + far[k]) >> 1) : far);
    for (let y = Math.floor(r2[x]); y < HZ; y++) set(x, y, mid);
  }
  // lac (reflet)
  for (let y = HZ; y < H; y++) for (let x = 0; x < W; x++) {
    const sy = HZ - 1 - Math.floor((y - HZ) * 1.15), c = sy >= 0 ? get(Math.min(W - 1, x + (y % 3 === 0 ? 1 : 0)), sy) : mid;
    const dk = .55 + (y - HZ) / (H - HZ) * .3; set(x, y, c.map((v, k) => Math.round(v * (1 - dk) + [20, 15, 38][k] * dk)));
  }
  base = img;
  seed = 3; stars = [];
  for (let i = 0; i < 260 * p.stars; i++) stars.push({ x: Math.floor(rnd() * W), y: Math.floor(rnd() * HZ * .8), ph: rnd() * 6.28, sp: .5 + rnd() * 2 });
  flies = p === PH.night ? Array.from({ length: 14 }, () => ({ x: rnd() * W, y: HZ + 4 + rnd() * 50, ph: rnd() * 6.28 })) : [];
}

function frame(t) {
  if (base) {
    ctx.putImageData(base, 0, 0);
    for (const s of stars) {
      const a = .35 + .65 * (0.5 + 0.5 * Math.sin(s.ph + t / 1000 * s.sp));
      ctx.fillStyle = `rgba(255,248,236,${a.toFixed(2)})`; ctx.fillRect(s.x, s.y, 1, 1);
    }
    for (const f of flies) {
      const a = .5 + .5 * Math.sin(f.ph + t / 600);
      ctx.fillStyle = `rgba(216,255,138,${a.toFixed(2)})`;
      ctx.fillRect(Math.round(f.x + Math.sin(t / 1800 + f.ph) * 4), Math.round(f.y + Math.cos(t / 2100 + f.ph) * 2), 1, 1);
    }
    // scintillement sur l'eau
    ctx.fillStyle = "rgba(255,246,234,.18)";
    for (let i = 0; i < 18; i++) {
      const y = HZ + 2 + ((i * 7 + Math.floor(t / 400)) % (H - HZ - 4));
      ctx.fillRect((i * 53 + Math.floor(t / 90)) % W, y, 3 + (i % 3), 1);
    }
  }
  requestAnimationFrame(frame);
}

tick();
setInterval(tick, 1000 * 15);
requestAnimationFrame(frame);
