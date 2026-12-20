# Lets water run down the modelled rock and notes, for every place on the screen,
# how long it has been on its way there. The wall's shader then moves the water
# by that time, so it speeds up where it falls and slows where it lands, as it did here.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from land import *

AREA = (110, 220, 520, 750)  # on the tall wall: x, y, width, height in world units
FINE = 2                     # map pixels to a unit

def fill(H, least=0.004):
    """Hollows fill up until the water finds its way over their lowest edge."""
    import heapq
    h, w = H.shape; out = H.copy(); done = np.zeros(H.shape, bool); q = []
    for j in range(h):
        for i in range(w):
            if j in (0, h - 1) or i in (0, w - 1) or H[j, i] < 0: done[j, i] = True; q.append((H[j, i], j, i))
    heapq.heapify(q); o = out.tolist(); dn = done.tolist()
    while q:
        z, j, i = heapq.heappop(q)
        for a, b in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if 0 <= a < h and 0 <= b < w and not dn[a][b]:
                dn[a][b] = True; o[a][b] = max(o[a][b], z + least); heapq.heappush(q, (o[a][b], a, b))
    return np.array(o)

def ahead(x, y):
    """Which way the stream goes here."""
    best = np.full(x.shape, 1e9); dx, dy = np.zeros(x.shape), np.zeros(x.shape)
    for i in range(len(PATH3) - 1):
        a, b = PATH3[i], PATH3[i + 1]; d = (b - a)[:2]; l2 = d @ d
        t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / l2, 0, 1)
        r = np.hypot(x - a[0] - t * d[0], y - a[1] - t * d[1]); m = r < best; best = np.where(m, r, best); l = l2 ** 0.5
        dx, dy = np.where(m, d[0] / l, dx), np.where(m, d[1] / l, dy)
    return dx, dy

def run(the, boulders, depth, ds, drops=150000, seconds=38.0, seed=1):
    """depth: how far off the land is, ds pixels of it to a unit."""
    r = np.random.default_rng(seed)
    x0, x1 = PATH3[:, 0].min() - 34, PATH3[:, 0].max() + 34; y0, y1 = PATH3[:, 1].min() - 18, PATH3[:, 1].max() + 12
    st = 0.2; gx = np.arange(x0, x1, st); gy = np.arange(y0, y1, st); X, Y = np.meshgrid(gx, gy)
    H = the.height(X, Y).astype(np.float64)
    for bx, by, s, bz in boulders:  # the stones stand in its way
        i0, i1 = int((bx - s - x0) / st), int((bx + s - x0) / st) + 2; j0, j1 = int((by - s - y0) / st), int((by + s - y0) / st) + 2
        if i0 < 0 or j0 < 0 or i1 > len(gx) or j1 > len(gy): continue
        d = ((X[j0:j1, i0:i1] - bx) ** 2 + (Y[j0:j1, i0:i1] - by) ** 2) / (s * 0.85) ** 2
        top = bz + 0.12 * s + 0.65 * s * np.sqrt(np.clip(1 - d, 0, 1))
        H[j0:j1, i0:i1] = np.where(d < 1, np.maximum(H[j0:j1, i0:i1], top), H[j0:j1, i0:i1])
    H = fill(H); H = 0.15 * H + 0.85 * blur(H, 4.5)  # it runs over its own depth, not over every bump
    Hy, Hx = np.gradient(H, st)
    def at(A, x, y):
        u = np.clip((x - x0) / st, 0, len(gx) - 1.001); v = np.clip((y - y0) / st, 0, len(gy) - 1.001)
        i, j = u.astype(int), v.astype(int); fu, fv = u - i, v - j
        return (A[j, i] * (1 - fu) + A[j, i + 1] * fu) * (1 - fv) + (A[j + 1, i] * (1 - fu) + A[j + 1, i + 1] * fu) * fv
    a, b = PATH3[0], PATH3[1]; d = (b - a)[:2]; d /= np.linalg.norm(d); side = np.array([d[1], -d[0]])
    s = r.uniform(-0.95, 0.95, drops) * WIDE[0] * 0.5
    p = np.zeros((drops, 3)); p[:, :2] = a[:2] + s[:, None] * side + r.random(drops)[:, None] * d * 2.0
    p[:, 2] = at(H, p[:, 0], p[:, 1]) + 0.05 + 0.25 * r.random(drops)
    v = np.zeros((drops, 3)); v[:, :2] = d * 3.0
    # Nearly half come over the lip itself, from all of the still water behind it
    k = np.flatnonzero(r.random(drops) < 0.45); a, b = PATH3[2], PATH3[3]; d = (b - a)[:2]; l = np.linalg.norm(d); d /= l; side = np.array([d[1], -d[0]]); u = 0.35 + 0.6 * r.random(len(k))
    p[k, :2] = a[:2] + (u * l)[:, None] * d + (r.uniform(-0.96, 0.96, len(k)) * 0.5 * (WIDE[2] + u * (WIDE[3] - WIDE[2])))[:, None] * side
    p[k, 2] = at(H, p[k, 0], p[k, 1]) + 0.05; v[k, :2] = d * 3.0
    heavy = 0.35 + 0.65 * r.random(drops)  # how little the air holds it back
    dt = 1 / 120.0; n = int(seconds / dt); W, Hh = AREA[2] * FINE, AREA[3] * FINE
    M = np.zeros((5, Hh * W)); hit = np.zeros(Hh * W); splash = []
    alive = np.ones(drops, bool); age = np.zeros(drops); age[k] = 10.5  # as old there as what has come all the way
    Ax, Ay = ahead(X, Y); Z_, O, Wd = along(X, Y)
    for k in range(n):
        i = np.flatnonzero(alive)
        if not len(i): break
        q, u = p[i], v[i]
        ground = at(H, q[:, 0], q[:, 1]); nx, ny = -at(Hx, q[:, 0], q[:, 1]), -at(Hy, q[:, 0], q[:, 1])
        N = np.stack([nx, ny, np.ones_like(nx)], 1); N /= np.linalg.norm(N, axis=1, keepdims=True)
        wet = q[:, 2] < ground + 0.12
        acc = np.zeros_like(u); acc[:, 2] = -9.81
        sp = np.linalg.norm(u, axis=1, keepdims=True)
        acc -= np.where(wet[:, None], 0.75 * u, 0.0065 / heavy[i][:, None] * sp * u)
        # pushed on by what comes behind, and kept to its bed
        off, w = at(O, q[:, 0], q[:, 1]), at(Wd, q[:, 0], q[:, 1])
        fx, fy = at(Ax, q[:, 0], q[:, 1]), at(Ay, q[:, 0], q[:, 1]); back = np.clip(np.abs(off) - 0.9 * w, 0, 3) * np.sign(off)
        acc[:, 0] += np.where(wet, 8.0 * fx - 4.0 * back * fy, 0); acc[:, 1] += np.where(wet, 8.0 * fy + 4.0 * back * fx, 0)
        acc += np.where(wet, 1.0, 0.0)[:, None] * 2.2 * r.normal(size=u.shape)
        u = u + dt * acc
        into = (u * N).sum(1); bang = wet & (into < 0)
        hard = -into
        give = np.where(hard > 3.5, 0.24 * r.random(len(i)) ** 1.6, 0.04)
        u = np.where(bang[:, None], u - (1 + give)[:, None] * into[:, None] * N, u)
        big = bang & (hard > 3.5)
        u += big[:, None] * r.normal(size=u.shape) * (0.11 * hard)[:, None] * np.array([1, 1, 0.55])
        u = np.where((big & (hard > 3.5))[:, None], u * 0.72, u)
        q = q + dt * u
        low = q[:, 2] < at(H, q[:, 0], q[:, 1]) + 0.02
        q[:, 2] = np.where(low, at(H, q[:, 0], q[:, 1]) + 0.02, q[:, 2])
        p[i], v[i] = q, u; age[i] += dt
        sx, sy = project(q)
        seen_ = depth[np.clip((sy * ds).astype(int), 0, depth.shape[0] - 1), np.clip((sx * ds).astype(int), 0, depth.shape[1] - 1)] > q[:, 1] - 1.6
        cx, cy = ((sx - AREA[0]) * FINE).astype(int), ((sy - AREA[1]) * FINE).astype(int)
        ok = seen_ & (cx >= 0) & (cy >= 0) & (cx < W) & (cy < Hh)
        idx = cy[ok] * W + cx[ok]
        for c, val in enumerate((1.0, age[i][ok], off[ok], sp[ok, 0], (~wet[ok]).astype(float))):
            M[c] += np.bincount(idx, np.broadcast_to(val, idx.shape), Hh * W)
        b2 = big & ok
        hit += np.bincount(cy[b2] * W + cx[b2], hard[b2], Hh * W)
        if k % 6 == 0 and b2.any():
            t = np.flatnonzero(b2); t = t[r.random(len(t)) < 0.5]
            splash.append(np.stack([q[t, 0], q[t, 1], q[t, 2], hard[t], age[i][t]], 1))
        gone = (q[:, 2] < 0.05) | (q[:, 0] < x0 + 1) | (q[:, 0] > x1 - 1) | (q[:, 1] < y0 + 1)
        end = gone & (q[:, 2] < 0.3)
        if end.any(): splash.append(np.stack([q[end, 0], q[end, 1], 0 * q[end, 2], np.abs(u[end, 2]) + 2, age[i][end]], 1))
        alive[i[gone]] = False
    M = M.reshape(5, Hh, W); hit = hit.reshape(Hh, W)
    return M, hit, np.concatenate(splash), alive.sum()

def blur(a, s):
    k = int(3 * s + 1); g = np.exp(-0.5 * (np.arange(-k, k + 1) / s) ** 2); g /= g.sum()
    a = np.apply_along_axis(lambda m: np.convolve(m, g, "same"), -1, a); return np.apply_along_axis(lambda m: np.convolve(m, g, "same"), -2, a)

def maps(M, hit):
    """Covering 0..1, seconds on the way, meters off the middle, speed, how hard it lands."""
    D = M[0]; s1 = blur(D, 1.1); s3 = blur(D, 4.0)
    use = blur(M, 1.4) + 0.06 * blur(M, 5.0) + 1e-9
    ref = np.percentile(s1[s1 > 0.02], 72)
    cover = 1 - np.exp(-1.5 * (0.6 * s1 + 0.4 * s3) / ref)
    h = blur(hit, 3.0); h = h / (np.percentile(h[h > 0], 97) + 1e-9)
    return cover, use[1] / use[0], use[2] / use[0], use[3] / use[0], np.clip(h, 0, 1), use[4] / use[0]

if __name__ == "__main__":
    import sys, os, time
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from look import load
    import OpenImageIO as oiio
    OUT = sys.argv[sys.argv.index("--") + 1]
    the = Land(0); the.h = np.load(os.path.join(OUT, [f for f in os.listdir(OUT) if f.startswith("land_")][0]))
    g, n = load(os.path.join(OUT, "tall_main_moon.exr")); z = g("Depth.Z"); ds = z.shape[1] / 1080
    t = time.time()
    M, hit, sp, left = run(the, np.load(os.path.join(OUT, "boulders.npy")), z, ds)
    print("water: %.0f s, %d still on the way, %d splashes, slowest %.1f s" % (time.time() - t, left, len(sp), (sp[:, 4].max())))
    c, tau, off, v, h, air = maps(M, hit)
    np.savez_compressed(os.path.join(OUT, "water.npz"), cover=c, tau=tau, off=off, speed=v, hit=h, air=air, splash=sp)
    bg = np.clip(g("Combined.R") * 0.8, 0, 1) ** 0.45
    yy, xx = np.mgrid[0:c.shape[0], 0:c.shape[1]]
    bgc = bg[np.clip(((yy / FINE + AREA[1]) * ds).astype(int), 0, bg.shape[0] - 1), np.clip(((xx / FINE + AREA[0]) * ds).astype(int), 0, bg.shape[1] - 1)]
    a = np.stack([bgc * (1 - c) + c] * 3, -1)
    hue = (tau * 1.0) % 1.0
    b = np.stack([c * (0.3 + 0.7 * hue), c * np.clip(v / 22, 0, 1), c * h], -1)
    img = np.concatenate([a, b], 1).astype(np.float32)
    o = oiio.ImageOutput.create("x.jpg"); s = oiio.ImageSpec(img.shape[1], img.shape[0], 3, "uint8"); o.open(os.path.join(OUT, "water.jpg"), s); o.write_image(img); o.close()
