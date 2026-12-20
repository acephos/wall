# Packs the renders and the water into the pictures the wall's shader reads:
#   blender -b -P bake.py -- OUT      ->  OUT/maps
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, OpenImageIO as oiio
from land import *
from look import load
from water import AREA, FINE, maps, blur
OUT = sys.argv[sys.argv.index("--") + 1]; TO = os.path.join(OUT, "maps"); os.makedirs(TO, exist_ok=True)

def save(name, a):
    a = np.clip(a, 0, 1); o = oiio.ImageOutput.create("x.png"); s = oiio.ImageSpec(a.shape[1], a.shape[0], a.shape[2], "uint8")
    if a.shape[2] == 4: s.attribute("oiio:UnassociatedAlpha", 1); s.alpha_channel = 3
    o.open(os.path.join(TO, name + ".png"), s); o.write_image((a * 255 + 0.5).astype(np.uint8)); o.close(); print(name, a.shape, flush=True)

def grow(a, w, r):
    """Where nothing is known (w = 0), what the nearest places say."""
    a = a * w[..., None]; w = w.copy()
    for _ in range(r):
        s, n = np.zeros_like(a), np.zeros_like(w)
        for d, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)): s += np.roll(a, d, ax); n += np.roll(w, d, ax)
        new = (w <= 0) & (n > 0); a[new] = s[new] / n[new][:, None]; w[new] = 1
    return a

lum = lambda g: 0.30 * g("Combined.R") + 0.59 * g("Combined.G") + 0.11 * g("Combined.B")
most = None
for region in ("wide", "tall"):
    for view in ("main", "mirror"):
        g = {}; L = []
        for light in ("moon", "left", "right"):
            get, _ = load(os.path.join(OUT, "%s_%s_%s.exr" % (region, view, light))); L.append(lum(get)); g = get
        A = np.clip(g("Combined.A"), 0, 1); solid = np.maximum(A, 1e-3)
        L = np.stack(L, -1) / solid[..., None]   # as if it covered all of the pixel
        if most is None: most = [float(np.percentile(L[..., i][A > 0.5], 99.7)) for i in range(3)]; print("brightest", most)
        albedo = np.stack([g("Diffuse Color." + c) for c in "RGB"], -1) / solid[..., None]
        al = albedo @ np.array([0.30, 0.59, 0.11]); tone = np.clip(albedo / np.maximum(al, 1e-4)[..., None], 0, 2.2)
        z = g("Depth.Z"); z = np.where(A > 0.02, np.minimum(z, 6000), 6000)
        H, W = A.shape; k = {"tall": 1080, "wide": 2160}[region]; y0 = {"tall": 0, "wide": 299}[region]
        sy = y0 + (np.arange(H)[:, None] + 0.5) * k / W; rise = (HY - sy) / F * z  # how high that is
        thick = 1 - np.exp(-z / 5200 * np.exp(-np.maximum(rise, 0) / 260) - z / 15000)
        if view == "mirror":  # between the far shore and the horizon there is only more shore
            for x in range(W):
                at = np.flatnonzero(A[:, x] > 0.6)
                if len(at) and at[-1] < H - 1 and at[-1] > H * 0.72:
                    e = at[-1]; A[e:, x] = 1; L[e:, x] = L[max(0, e - 2), x]; tone[e:, x] = tone[max(0, e - 2), x]; thick[e:, x] = thick[max(0, e - 2), x]
        w = (A > 0.02).astype(float); r = 14 if view == "main" else 6
        lit = np.sqrt(np.clip(L / most, 0, 1)); lit = grow(lit, w, r); tn = grow(np.concatenate([tone * 0.45, (1 - thick)[..., None]], -1), w, r)
        tn[..., 3] = np.where(tn[..., 3] <= 0, 1, np.clip(tn[..., 3], 0.06, 1))
        n = region + ("" if view == "main" else "-below")
        save(n + "-lit", np.concatenate([lit, A[..., None]], -1)); save(n + "-tone", tn)
        if view == "mirror": continue
        # How far each place leans, in parts of 34 units; a little beyond the trees' edges too
        sway = np.clip(g("sway.X") / solid * 1000 * 0.055 / 34, 0, 1); ph = np.clip(g("phase.X") / solid, 0, 1); tree = (sway > 0.002) & (A > 0.1)
        q = grow(np.stack([sway, ph], -1), tree.astype(float), 16 if region == "wide" else 9)
        edge = blur(q[..., 0], 1.6); q[..., 0] = np.where(tree, 0.5 * q[..., 0] + 0.5 * edge, edge)
        # Stars, the same sky on both
        r = np.random.default_rng(77); s = np.zeros((H, W)); N = 5200
        sx, yy, b = r.uniform(0, 3294, N), HY * r.random(N) ** 0.9, r.pareto(1.35, N) * 0.10
        band = np.exp(-((yy - 330 + 0.22 * (sx - 1500)) / 210) ** 2); keep = r.random(N) < 0.35 + 0.65 * band
        x0 = {"tall": 0, "wide": 1134}[region]; px, py = (sx - x0) * W / k, (yy - y0) * W / k
        for i in np.flatnonzero(keep & (px > 3) & (px < W - 4) & (py > 3) & (py < H - 4)):
            m = min(b[i], 1.6) * (0.55 if region == "tall" else 1); c = (0.42 + 0.28 * min(m, 1)) * (1 if region == "tall" else 1.25); ix, iy = int(px[i]), int(py[i]); jx, jy = np.meshgrid(np.arange(ix - 3, ix + 4), np.arange(iy - 3, iy + 4))
            s[iy - 3:iy + 4, ix - 3:ix + 4] += m * np.exp(-((jx - px[i]) ** 2 + (jy - py[i]) ** 2) / (2 * c * c))
        save(region + "-life", np.stack([q[..., 0], q[..., 1], np.sqrt(np.clip(s, 0, 1)) * (A < 0.5)], -1))

d = np.load(os.path.join(OUT, "water.npz"))
t16 = np.clip(d["tau"] / 64 * 65535, 0, 65535).astype(np.int64)
save("flow", np.stack([d["cover"], (t16 >> 8) / 255, (t16 & 255) / 255], -1))
save("bed", np.stack([np.clip(d["off"] / 64 + 0.5, 0, 1), d["hit"], np.clip(d["speed"] / 30, 0, 1)], -1))
sp = d["splash"]; r = np.random.default_rng(4); p = sp[r.choice(len(sp), 64, False, sp[:, 3] / sp[:, 3].sum())]; x, y = project(p[:, :3])
with open(os.path.join(TO, "splash.glsl"), "w") as f:
    f.write("// Where the fall strikes, how far off, and how hard. Written by model/bake.py.\nconst int SPLASHES = 64;\nconst vec4 SPLASH[64] = vec4[64](\n")
    f.write(",\n".join("    vec4(%.1f, %.1f, %.1f, %.2f)" % (a, b, c, min(1.6, e / 10)) for a, b, c, e in zip(x, y, p[:, 1], p[:, 3])) + ");\n")

# Noise that repeats without a seam: three different kinds
S = 512; f = np.fft.fftfreq(S) * S; fx, fy = np.meshgrid(f, f); R = np.hypot(fx, fy); r = np.random.default_rng(9); out = []
for fall, lo, hi in ((1.75, 2, 120), (1.75, 2, 120), (2.1, 2, 60)):
    n = np.real(np.fft.ifft2(np.fft.fft2(r.normal(size=(S, S))) * np.where((R >= lo) & (R <= hi), np.maximum(R, 1) ** -fall, 0)))
    o = np.argsort(np.argsort(n.ravel())).reshape(S, S) / (S * S - 1.0); n = (n - n.mean()) / n.std(); out.append(np.clip(0.5 + 0.20 * n, 0, 1) * 0.75 + 0.25 * o)
save("grain", np.stack(out, -1))
