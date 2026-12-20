# The land behind the water wall: a mountain, a lake and what stands around it,
# in meters. The camera is at (0, 0, EYE) and looks along +Y; the lake is z = 0.
# Places are often given as they are seen: (sx, sy) in the wall's world units and Y.
import numpy as np

EYE, F, CX, HY = 6.0, 2146.0, 1647.0, 880.0  # eye height, focal length, middle and horizon in world units

def seen(sx, sy, y):
    return np.stack([(sx - CX) / F * y, y, EYE + (HY - sy) / F * y], -1)

def project(p):
    return CX + F * p[..., 0] / p[..., 1], HY - F * (p[..., 2] - EYE) / p[..., 1]

# ---- noise
def _hash(ix, iy, seed):
    h = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + seed * 1274126177) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
    return (h ^ (h >> 16)) & 0xffffffff

def noise(x, y, seed=0):  # gradient noise, about -1..1
    ix, iy = np.floor(x), np.floor(y)
    fx, fy = x - ix, y - iy
    u, v = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    def g(dx, dy):
        a = _hash(ix + dx, iy + dy, seed) * (2 * np.pi / 4294967296.0)
        return np.cos(a) * (fx - dx) + np.sin(a) * (fy - dy)
    a, b, c, d = g(0, 0), g(1, 0), g(0, 1), g(1, 1)
    return 1.5 * ((a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v)

def fbm(x, y, octaves=5, seed=0, gain=0.5, ridged=False):
    total, amp, s = 0.0, 1.0, 0.0
    for i in range(octaves):
        n = noise(x, y, seed + i * 17)
        if ridged: n = 1 - 2 * np.abs(n)
        total = total + amp * n; s += amp; amp *= gain
        x, y = 1.62 * x + 1.18 * y + 3.1, 1.62 * y - 1.18 * x + 7.7
    return total / s

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

# ---- where the water comes down, as it is seen
PATH = np.array([
    (286, 236, 486), (302, 276, 440), (318, 306, 402), (330, 330, 368),
    (338, 590, 355), (346, 606, 347), (356, 620, 341), (364, 634, 336),
    (374, 812, 323), (370, 830, 309), (362, 852, 293), (364, 884, 277),
    (372, 912, 265), (384, 936, 250), (398, 956, 230)], float)
PATH3 = seen(PATH[:, 0], PATH[:, 1], PATH[:, 2])
PATH3[-2, 2] = -0.25; PATH3[-1, 2] = -1.6
WIDE = np.array([7, 11, 17, 25, 31, 33, 33, 34, 42, 42, 41, 42, 44, 47, 52], float)

_t = np.linspace(0.3, len(PATH) - 1, 320); _i = np.minimum(_t.astype(int), len(PATH) - 2); _f = _t - _i
_S = PATH[_i] + _f[:, None] * (PATH[_i + 1] - PATH[_i]); _W = (WIDE[_i] + _f * (WIDE[_i + 1] - WIDE[_i])) * 0.5 * F / _S[:, 2]
_P = seen(_S[:, 0], _S[:, 1], _S[:, 2])[:, :2]; _D = (PATH3[_i + 1] - PATH3[_i])[:, :2]; _D = _D / np.linalg.norm(_D, axis=1, keepdims=True)

def view(x, y):
    """The highest the land may stand here without hiding the water behind it."""
    cap = np.full(x.shape, 1e9); sx = CX + F * x / np.maximum(y, 1)
    for (px, py, pd), w, (ax, ay), (dx, dy) in zip(_S, _W, _P, _D):
        out = np.clip(np.abs(sx - px) - w - 5, 0, None)
        c = EYE + (HY - (py + 2 - 1.9 * out - 0.02 * out * out)) * y / F
        cap = np.where((y < pd - 1.2) & ((x - ax) * dx + (y - ay) * dy > 3 + 0.12 * np.abs(sx - px) * pd / F), np.minimum(cap, c), cap) # only what lies downstream
    return cap

def hides(x, y, z, tall):
    """Would a tree here stand before the water?"""
    sx, foot = project(np.stack([x, y, z], -1)); top = foot - tall * F / y; out = np.zeros(x.shape, bool)
    for (px, py, pd), w in zip(_S, _W): out |= (np.abs(sx - px) < w + 4 + 0.15 * tall * F / y) & (top < py + 6) & (foot > py - 4) & (y < pd + 2)
    return out

def along(x, y):
    """Nearest place on the path in plan: its height, how far off it is (signed), and half the stream's width."""
    best = np.full(x.shape, 1e9); z = np.zeros(x.shape); off = np.zeros(x.shape); w = np.zeros(x.shape)
    for i in range(len(PATH3) - 1):
        a, b = PATH3[i], PATH3[i + 1]
        d = b[:2] - a[:2]; l2 = d @ d
        t = ((x - a[0]) * d[0] + (y - a[1]) * d[1]) / l2
        t = np.maximum(t, 0)
        if i < len(PATH3) - 2: t = np.minimum(t, 1)
        t = np.clip(t, -8, 3)
        dx, dy = x - a[0] - t * d[0], y - a[1] - t * d[1]
        r = np.hypot(dx, dy); m = r < best
        best = np.where(m, r, best)
        off = np.where(m, np.sign(dx * d[1] - dy * d[0]) * r, off)
        z = np.where(m, a[2] + t * (b[2] - a[2]), z)
        w = np.where(m, 0.5 * (WIDE[i] + np.clip(t, 0, 1) * (WIDE[i + 1] - WIDE[i])), w)
    return z, off, w

# ---- the mountain, worn down by rain
GX0, GY0, STEP, GW, GH = -760.0, 120.0, 1.6, 640, 560

def erode(h, rounds, rain=0.012, seed=3):
    """Water runs over the land, takes earth where it is fast and leaves it where it slows."""
    rng = np.random.default_rng(seed)
    h = h.astype(np.float32); w = np.zeros_like(h); s = np.zeros_like(h)
    fl = [np.zeros_like(h) for _ in range(4)]
    axes = [(0, 1), (0, -1), (1, 1), (1, -1)]
    dt, g = 0.11, 9.8 / STEP
    for k in range(rounds):
        w += rain * dt * (0.5 + rng.random(h.shape, dtype=np.float32))
        top = h + w
        for i, (ax, d) in enumerate(axes):
            drop = top - np.roll(top, d, ax)
            fl[i] = np.maximum(0, 0.995 * fl[i] + dt * g * drop)
        out = (fl[0] + fl[1] + fl[2] + fl[3]) * dt
        scale = np.minimum(1, w / np.maximum(out, 1e-6))
        for i in range(4): fl[i] *= scale
        inn = sum(np.roll(fl[i], -d, ax) for i, (ax, d) in enumerate(axes))
        w2 = np.maximum(0, w + dt * (inn - fl[0] - fl[1] - fl[2] - fl[3]))
        vy = 0.5 * (np.roll(fl[1], 1, 0) - fl[0] + fl[1] - np.roll(fl[0], -1, 0))
        vx = 0.5 * (np.roll(fl[3], 1, 1) - fl[2] + fl[3] - np.roll(fl[2], -1, 1))
        speed = np.minimum(np.hypot(vx, vy) / np.maximum(0.5 * (w + w2), 0.02), 12)
        w = w2 * (1 - 0.06 * dt)
        gy, gx = np.gradient(h, STEP)
        steep = np.sqrt(gx * gx + gy * gy); steep = steep / np.sqrt(1 + steep * steep)
        room = 0.09 * np.maximum(steep, 0.06) * speed * np.minimum(1, w * 8)
        more = room > s
        take = np.where(more, 0.28 * (room - s), 0.22 * (room - s)) * dt * 4
        take = np.clip(take, -0.25, 0.25)
        h -= take; s = np.maximum(0, s + take)
        # the earth it carries goes with it
        share = s / np.maximum(w, 0.004) * dt
        go = [np.minimum(fl[i] * share, s * 0.24) for i in range(4)]
        s = s - sum(go) + sum(np.roll(go[i], -d, ax) for i, (ax, d) in enumerate(axes))
        if k % 5 == 0:  # what is too steep slides
            for ax, d in axes:
                dh = h - np.roll(h, d, ax)
                over = np.clip(dh - STEP * 1.75, 0, None) * 0.10
                h = h - over + np.roll(over, -d, ax)
    return h

def mountain(rounds=420):
    x, y = np.meshgrid(GX0 + STEP * np.arange(GW), GY0 + STEP * np.arange(GH))
    def ridge(x0, y0, x1, y1, z0, z1, fall):  # a crest from one place to another
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        return z0 + (z1 - z0) * t - fall * np.hypot(x - x0 - t * dx, y - y0 - t * dy)
    wx, wy = x + 26 * fbm(x / 130, y / 130, 4, 5), y + 26 * fbm(x / 130, y / 130, 4, 9)
    x, y = wx, wy
    peak = seen(188, 128, 640.0)
    px, py, pz = peak
    parts = [ridge(px, py, px - 190, py - 60, pz, 170, 1.25),     # the crest on to the left
             ridge(px, py, -262, 470, pz, 112, 1.15),             # down toward the fall, behind it
             ridge(-262, 470, -120, 520, 118, 40, 0.62),          # and out to the right
             ridge(-120, 520, 40, 590, 40, -6, 0.42),
             ridge(px, py, -330, 380, pz, 92, 1.05),              # the shoulder left of the fall
             ridge(-330, 380, -272, 262, 92, 26, 0.60),
             ridge(-320, 420, -214, 398, 138, 112, 1.00),         # what the great fall comes down from
             ridge(-214, 398, -128, 418, 112, 66, 0.95)]
    k = 14.0
    m = k * np.log(sum(np.exp(np.clip(p, -260, 400) / k) for p in parts))
    x, y = np.meshgrid(GX0 + STEP * np.arange(GW), GY0 + STEP * np.arange(GH))
    rough = fbm(x / 95, y / 95, 6, 21, 0.52, True)
    m = m + smooth(-10, 70, m) * 44 * (rough - 0.22) + 4 * fbm(x / 22, y / 22, 4, 31)
    m = np.maximum(m, -14)
    return erode(m, rounds) if rounds else m

def crag(p, n, seed=0):
    """How far rock stands out of its face: broken blocks, whatever way the face looks."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    a = np.abs(n[..., 0]) / (np.abs(n[..., 0]) + np.abs(n[..., 1]) + 1e-6)
    def on(s, o, k, ridged):  # the same noise on faces that look along x and along y
        zz = z / s * 0.62
        return fbm(y / s + 0.35 * z / s, zz, o, seed + k, 0.5, ridged) * a + fbm(x / s - 0.3 * z / s, zz + 9.1, o, seed + k + 3, 0.5, ridged) * (1 - a)
    big = on(15.0, 3, 500, True); mid = on(4.6, 4, 520, True); small = on(1.3, 3, 540, False)
    blocks = np.floor(big * 3 + 0.8 * mid) / 3
    # Beds that stand out over one another, and joints that run down through them
    lay = z + 5.0 * noise(x / 46, y / 46, seed + 560) + 0.9 * noise(x / 7, y / 7, seed + 561)
    def saw(k): f = k - np.floor(k); return np.where(f < 0.82, f / 0.82, (1 - f) / 0.18) - 0.5
    hard = 0.35 + 0.65 * smooth(-0.3, 0.5, noise(x / 30, lay / 9, seed + 562))
    beds = 1.15 * saw(lay / 6.2) + 0.42 * saw(lay / 1.9 + 0.3)
    u = (x * (1 - a) + y * a)
    joint = 1.7 * smooth(0.10, 0.0, np.abs(noise(u / 6.5 + 0.10 * lay / 6, lay / 34, seed + 563))) + 0.6 * smooth(0.12, 0.0, np.abs(noise(u / 2.1, lay / 11, seed + 564)))
    return 1.7 * big + 1.7 * (blocks - big) + 0.55 * mid + 0.16 * small + hard * beds - joint

class Land:
    def __init__(self, rounds=420):
        self.h = mountain(rounds)

    def grid(self, x, y):
        u = np.clip((x - GX0) / STEP, 0, GW - 1.001); v = np.clip((y - GY0) / STEP, 0, GH - 1.001)
        i, j = u.astype(int), v.astype(int); fu, fv = u - i, v - j
        fu, fv = fu, fv
        h = self.h
        return (h[j, i] * (1 - fu) + h[j, i + 1] * fu) * (1 - fv) + (h[j + 1, i] * (1 - fu) + h[j + 1, i + 1] * fu) * fv

    def base(self, x, y):
        """Everything but the stream's own bed and the smallest shapes."""
        m = self.grid(x, y)
        edge = smooth(GX0, GX0 + 60, x) * smooth(GX0 + STEP * (GW - 1), GX0 + STEP * (GW - 1) - 60, x) * smooth(GY0 + STEP * (GH - 1), GY0 + STEP * (GH - 1) - 80, y)
        m = -14 + (m + 14) * edge
        # Far shores and their peaks, all around the lake
        r = np.hypot(x, y); ang = x / np.maximum(y, 1)
        shore = 1250 + 260 * noise(ang * 3.1, ang * 0 + 2.2, 4) + 90 * noise(ang * 11, ang * 0 + 5, 6)
        hills = np.clip((r - shore) / 900, 0, 1.6)
        tall = 0.62 + 0.5 * noise(ang * 2.3 + 4.1, ang * 0 + 1.7, 8) + 0.35 * smooth(0.1, 0.75, ang)
        far = hills ** 0.9 * 330 * tall * (0.62 + 0.55 * fbm(x / 620, y / 620, 7, 41, 0.5, True)) - 4
        far = np.where(r < shore, -14 + 10 * smooth(shore - 60, shore, r), far)
        # A low point of land on the right, near, for the trees
        cx, cy = 88.0, 106.0
        d = np.sqrt(((x - cx - 24) / 60) ** 2 + ((y - cy) / 26) ** 2) + 0.16 * fbm(x / 16, y / 16, 4, 61)
        point = 5.2 * smooth(1.05, 0.25, d) - 1.2 * smooth(0.8, 1.2, d) - 12 * smooth(1.1, 1.5, d)
        # and the near left shore below the mountain
        d2 = np.sqrt(((x + 208) / 58) ** 2 + ((y - 205) / 46) ** 2) + 0.2 * fbm(x / 24, y / 24, 4, 71)
        left = 9 * smooth(1.1, 0.2, d2) - 1.0 * smooth(0.8, 1.2, d2) - 12 * smooth(1.1, 1.5, d2)
        # A rock in the lake where the two monitors meet
        d3 = np.sqrt(((x + 23.6) / 8.6) ** 2 + ((y - 95) / 4.6) ** 2) + 0.22 * fbm(x / 3.4, y / 3.4, 4, 75)
        islet = 1.9 * smooth(1.05, 0.15, d3) - 0.5 * smooth(0.8, 1.1, d3) - 12 * smooth(1.1, 1.9, d3)
        return np.maximum(np.maximum(m, far), np.maximum(np.maximum(point, left), islet))

    def height(self, x, y, fine=True):
        h = self.base(x, y)
        jx, jy = x + 3.2 * fbm(x / 9, y / 9, 3, 81), y + 3.2 * fbm(x / 9, y / 9, 3, 85)
        # Hard and soft beds of rock: steps
        dist = np.hypot(x, y)
        step = 8.5; k = (h + 5 * noise(x / 70, y / 70, 91)) / step
        f = k - np.floor(k); stepped = (np.floor(k) + smooth(0.22, 0.78, f)) * step - 5 * noise(x / 70, y / 70, 91)
        how = 0.42 * smooth(3, 14, h) * smooth(900, 500, dist) * smooth(0.0, 0.6, noise(x / 38, y / 38, 95))
        h = h + (stepped - h) * how
        h = h + smooth(4, 16, h) * smooth(900, 600, dist) * 5.5 * (fbm(x / 26, y / 26, 4, 93, 0.5, True) - 0.25)
    # The stream cut its own way, and no edge it falls over is straight
        wx = x + 4.6 * noise(x / 15, y / 15, 141) + 2.0 * noise(x / 5.2, y / 5.2, 143) + 0.7 * noise(x / 1.9, y / 1.9, 145)
        wy = y + 5.2 * noise(x / 13 + 5, y / 13, 147) + 2.4 * noise(x / 4.6, y / 4.6 + 3, 149) + 0.8 * noise(x / 1.7, y / 1.7, 151)
        z, off, w = along(wx, wy)
        near = np.abs(off)
        zj, offj, wj = along(jx, jy)
        mix = smooth(9, 2, np.abs(off) - w)
        zb = z * mix + zj * (1 - mix)
        out = np.clip(near - w, 0, None)
        bank = zb + 0.9 * smooth(0, 2.5, out) + (0.34 + 0.75 * smooth(-0.2, 0.6, noise(x / 17, y / 17, 98))) * out + 1.8 * smooth(1, 6, out) * noise(x / 6, y / 6, 99)
        keep = smooth(40 + 16 * fbm(x / 30, y / 30, 3, 97), 5, near - w) * smooth(-9, 1, z + 5) * smooth(214, 232, y)
        h = h + (bank - h) * keep
        bed = z - 0.9 * smooth(1.15, 0.2, near / np.maximum(w, 0.1))
        # Rocks stand in it, so it comes down in many falls, not one sheet
        rock = fbm(x / 7.5 + 0.35 * y / 7.5, (y - 0.35 * x) / 11, 4, 131, 0.55, True)
        bed = bed + smooth(0.12, 0.60, rock) * (0.9 * smooth(0, 3, z) + 3.3 * smooth(13, 24, z) * (1 - 0.7 * smooth(96, 99, z))) + 0.45 * noise(x / 2.1, y / 2.1, 137) * smooth(0, 2, z)
        inside = smooth(1.25, 0.85, near / np.maximum(w, 0.1)) * smooth(212, 228, y)
        h = h + (bed - h) * inside
        if fine:
            calm = 1 - 0.75 * inside
            s = smooth(-3, 1.5, h) * calm * smooth(1500, 500, dist)
            h = h + s * (1.5 * fbm(x / 7, y / 7, 5, 101, 0.55, True) - 0.5 + 0.35 * fbm(x / 1.4, y / 1.4, 4, 111))
        if x.size and (y.min() < 400):
            m = (y > 120) & (y < 420) & (x / y > -0.95) & (x / y < -0.42)
            if m.any():
                c = view(x[m], y[m]); hm = h[m]
                h = h.copy(); h[m] = np.minimum(hm, np.maximum(c, np.where(y[m] > 264, 0.15, -2)))
        return self.ice(x, y, h, near - w) if fine else h

    def ice(self, x, y, h, near):
        """Along the shores the lake has begun to freeze: a shelf, its edge broken. None where the fall stirs it."""
        out = 0.55 + 1.1 * noise(x / 7.0, y / 7.0, 161) + 0.7 * noise(x / 2.3, y / 2.3, 163) + 0.3 * noise(x / 0.8, y / 0.8, 165)
        on = (h < 0.16) & (h > -1.15 * out) & (out > 0.1) & (near > 16) & (np.hypot(x, y) < 1500)
        return np.where(on, 0.16 + 0.03 * noise(x / 1.1, y / 1.1, 167), h)
