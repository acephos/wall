# Builds the land in Blender and renders it as one camera sees it over both
# monitors: what each light alone does to it, its colors, how far off it is, and
# how its trees may sway. The wall's shader puts the lights back together live.
#   blender -b -P scene.py -- OUT SCALE SAMPLES tall,wide main,mirror
import bpy, sys, os, time, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from land import *
import land as L

args = sys.argv[sys.argv.index("--") + 1:]
OUT, SCALE, SAMPLES = args[0], float(args[1]), int(args[2])
REGIONS, VIEWS = args[3].split(","), args[4].split(",")
ROUNDS = int(args[5]) if len(args) > 5 else 420
os.makedirs(OUT, exist_ok=True)
BOX = {"tall": (0, 0, 1080, 1060, 1.0), "wide": (1134, 299, 2160, 901, 2560 / 2160)}  # x, y, width, height, pixels to a unit
t0 = time.time()
def say(*a): print("[%5.0f s]" % (time.time() - t0), *a, flush=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
cy = scene.cycles
prefs = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA"):
    try:
        prefs.compute_device_type = kind; prefs.get_devices()
        if any(d.type == kind for d in prefs.devices):
            for d in prefs.devices: d.use = d.type == kind
            cy.device = "GPU"; say("rendering on", kind); break
    except Exception as e: pass
cy.samples = SAMPLES; cy.use_adaptive_sampling = True; cy.adaptive_threshold = 0.01
cy.max_bounces = 4; cy.diffuse_bounces = 2; cy.glossy_bounces = 1
cy.use_denoising = True; cy.denoiser = "OPENIMAGEDENOISE"
scene.render.film_transparent = True
scene.view_settings.view_transform = "Raw"

land_path = os.path.join(OUT, "land_%d.npy" % ROUNDS)
the = Land(0)
if os.path.exists(land_path): the.h = np.load(land_path)
else:
    the.h = mountain(ROUNDS); np.save(land_path, the.h)
say("mountain")

# ---- materials
def nodes(mat):
    mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    return nt
def put(nt, kind, **kw):
    n = nt.nodes.new(kind)
    for k, v in kw.items():
        if k.startswith("_"): n.inputs[int(k[1:])].default_value = v
        else: setattr(n, k, v)
    return n

for name in ("sway", "phase"):
    a = bpy.context.view_layer.aovs.add(); a.name = name; a.type = "VALUE"

ground = bpy.data.materials.new("ground"); nt = nodes(ground); li = nt.links.new
out = put(nt, "ShaderNodeOutputMaterial"); b = put(nt, "ShaderNodeBsdfPrincipled")
col = put(nt, "ShaderNodeAttribute", attribute_name="tone"); mask = put(nt, "ShaderNodeAttribute", attribute_name="kind")
geo = put(nt, "ShaderNodeNewGeometry"); sep = put(nt, "ShaderNodeSeparateColor"); li(mask.outputs["Color"], sep.inputs[0])
# fine grain of the rock, finer than the mesh; none of it on snow
coarse = put(nt, "ShaderNodeTexNoise"); coarse.inputs["Scale"].default_value = 0.9; coarse.inputs["Detail"].default_value = 9; coarse.inputs["Roughness"].default_value = 0.68
crack = put(nt, "ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE"); crack.inputs["Scale"].default_value = 0.55
squash = put(nt, "ShaderNodeMapping"); squash.inputs["Scale"].default_value = (1, 1, 0.38)
wob = put(nt, "ShaderNodeTexNoise"); wob.inputs["Scale"].default_value = 0.35; wob.inputs["Detail"].default_value = 4
add = put(nt, "ShaderNodeVectorMath", operation="MULTIPLY_ADD"); add.inputs[1].default_value = (3, 3, 3)
li(wob.outputs["Color"], add.inputs[0]); li(geo.outputs["Position"], add.inputs[2]); li(geo.outputs["Position"], wob.inputs["Vector"]); li(geo.outputs["Position"], coarse.inputs["Vector"])
li(add.outputs[0], squash.inputs[0]); li(squash.outputs[0], crack.inputs["Vector"])
ramp = put(nt, "ShaderNodeMapRange", clamp=True); ramp.inputs[2].default_value = 0.10; li(crack.outputs["Distance"], ramp.inputs[0])
tall = put(nt, "ShaderNodeMath", operation="MULTIPLY_ADD"); tall.inputs[1].default_value = 0.30; li(ramp.outputs[0], tall.inputs[0]); li(coarse.outputs[0], tall.inputs[2])
bump = put(nt, "ShaderNodeBump"); bump.inputs["Distance"].default_value = 0.8
soft = put(nt, "ShaderNodeMapRange"); soft.inputs[3].default_value = 0.85; soft.inputs[4].default_value = 0.10; li(sep.outputs[0], soft.inputs[0])
li(soft.outputs[0], bump.inputs["Strength"]); li(tall.outputs[0], bump.inputs["Height"]); li(bump.outputs[0], b.inputs["Normal"])
dark = put(nt, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY"); dark.inputs[0].default_value = 1.0
shade = put(nt, "ShaderNodeMapRange"); shade.inputs[1].default_value = 0.25; shade.inputs[2].default_value = 0.75; shade.inputs[3].default_value = 0.55; shade.inputs[4].default_value = 1.25
li(coarse.outputs[0], shade.inputs[0])
plain = put(nt, "ShaderNodeMix", data_type="FLOAT"); li(sep.outputs[0], plain.inputs[0]); li(shade.outputs[0], plain.inputs[2]); plain.inputs[3].default_value = 1.0
grey = put(nt, "ShaderNodeCombineColor")
for i in range(3): li(plain.outputs[0], grey.inputs[i])
li(col.outputs["Color"], dark.inputs[6]); li(grey.outputs[0], dark.inputs[7]); li(dark.outputs[2], b.inputs["Base Color"])
rough = put(nt, "ShaderNodeMapRange"); rough.inputs[3].default_value = 0.88; rough.inputs[4].default_value = 0.22; li(sep.outputs[1], rough.inputs[0]); li(rough.outputs[0], b.inputs["Roughness"])
b.inputs["Specular IOR Level"].default_value = 0.35
li(b.outputs[0], out.inputs[0])

def tree_material(name, color, up):
    m = bpy.data.materials.new(name); nt = nodes(m); li = nt.links.new
    out = put(nt, "ShaderNodeOutputMaterial"); b = put(nt, "ShaderNodeBsdfPrincipled")
    info = put(nt, "ShaderNodeObjectInfo"); s = put(nt, "ShaderNodeSeparateColor"); li(info.outputs["Color"], s.inputs[0])
    hsv = put(nt, "ShaderNodeHueSaturation"); hsv.inputs["Color"].default_value = (*color, 1)
    v = put(nt, "ShaderNodeMapRange"); v.inputs[3].default_value = 0.6; v.inputs[4].default_value = 1.45; li(info.outputs["Random"], v.inputs[0]); li(v.outputs[0], hsv.inputs["Value"])
    # a little snow lies on what looks up
    if up:
        g = put(nt, "ShaderNodeNewGeometry"); n = put(nt, "ShaderNodeSeparateXYZ"); li(g.outputs["True Normal"], n.inputs[0])
        ab = put(nt, "ShaderNodeMath", operation="ABSOLUTE"); li(n.outputs[2], ab.inputs[0])
        r = put(nt, "ShaderNodeMapRange"); r.inputs[1].default_value = 0.80; r.inputs[2].default_value = 1.0; r.inputs[4].default_value = 0.30; li(ab.outputs[0], r.inputs[0])
        mx = put(nt, "ShaderNodeMix", data_type="RGBA"); li(r.outputs[0], mx.inputs[0]); li(hsv.outputs[0], mx.inputs[6]); mx.inputs[7].default_value = (0.55, 0.60, 0.66, 1)
        li(mx.outputs[2], b.inputs["Base Color"])
    else: li(hsv.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.7
    at = put(nt, "ShaderNodeAttribute", attribute_name="up")
    w = put(nt, "ShaderNodeMath", operation="MULTIPLY"); li(at.outputs["Fac"], w.inputs[0]); li(s.outputs[0], w.inputs[1])
    for nm, src in (("sway", w.outputs[0]), ("phase", s.outputs[1])):
        o = put(nt, "ShaderNodeOutputAOV"); o.aov_name = nm; li(src, o.inputs[1])
    li(b.outputs[0], out.inputs[0])
    return m
needles, bark = tree_material("needles", (0.020, 0.036, 0.022), True), tree_material("bark", (0.055, 0.042, 0.034), False)

def mesh(name, verts, faces, mats, which=None):
    me = bpy.data.meshes.new(name)
    n = faces.shape[1]
    me.vertices.add(len(verts)); me.vertices.foreach_set("co", verts.astype(np.float32).ravel())
    me.loops.add(faces.size); me.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
    me.polygons.add(len(faces)); me.polygons.foreach_set("loop_start", np.arange(0, faces.size, n, dtype=np.int32))
    me.polygons.foreach_set("use_smooth", np.ones(len(faces), bool) if which is None else np.zeros(len(faces), bool))
    for m in mats: me.materials.append(m)
    if which is not None: me.polygons.foreach_set("material_index", which.astype(np.int32))
    me.update(calc_edges=True)
    return me
def attr(me, name, data):
    if data.ndim == 1: me.attributes.new(name, "FLOAT", "POINT").data.foreach_set("value", data.astype(np.float32))
    else: me.attributes.new(name, "FLOAT_COLOR", "POINT").data.foreach_set("color", np.concatenate([data, np.ones((len(data), 1))], 1).astype(np.float32).ravel())

# ---- firs: a trunk, whorls of hanging branches, and twigs on them
def fir(seed, dense):
    r = np.random.default_rng(seed); V, T, M, n = [], [], [], 0
    def tri(a, b, c, m):
        nonlocal n
        k = len(a); V.append(np.stack([a, b, c], 1).reshape(-1, 3)); T.append(n + np.arange(3 * k).reshape(-1, 3)); M.append(np.full(k, m)); n += 3 * k
    for i in range(7):
        a0, a1 = i * 2 * np.pi / 7, (i + 1) * 2 * np.pi / 7
        z = np.linspace(0, 0.97, 9); rr = 0.013 * (1 - z) + 0.0012
        p = np.stack([rr * np.cos(a0), rr * np.sin(a0), z], 1); q = np.stack([rr * np.cos(a1), rr * np.sin(a1), z], 1)
        tri(p[:-1], q[:-1], q[1:], 1); tri(p[:-1], q[1:], p[1:], 1)
    z = 0.05 + 0.04 * r.random()
    lop = r.random(6) * 2 * np.pi
    while z < 0.985:
        reach = 0.205 * (1 - z) ** 0.80 + 0.008
        if z < 0.2: reach *= 0.55 + 2.2 * z
        for _ in range(r.integers(5, 8)):
            if r.random() < 0.10: continue
            a = r.random() * 2 * np.pi; ln = reach * (0.62 + 0.5 * r.random()) * (1 + 0.16 * np.cos(a - lop[0]))
            k = max(4, int(dense * 22 * ln / 0.2)); s = np.linspace(0.10, 1, k)
            droop = (0.34 - 0.55 * z) + 0.10 * r.random()
            px = ln * s; pz = z - ln * (droop * s - 0.26 * s * s * (1 - 0.4 * z))
            c = np.stack([px * np.cos(a), px * np.sin(a), pz], 1)
            out = np.array([np.cos(a), np.sin(a), 0]); sd = np.array([-np.sin(a), np.cos(a), 0])
            tw = ln * (0.46 * (1 - s) + 0.10) * (0.7 + 0.5 * r.random(k))
            th = 0.0042 + 0.012 * tw
            for side in (-1, 1):
                for rep in range(2):
                    hang = 0.30 + 0.5 * r.random(k) + 0.35 * rep
                    d = sd * side + out * 0.75; d = d / np.linalg.norm(d)
                    tip = c + (tw * (0.75 + 0.4 * r.random(k)))[:, None] * d + np.array([0, 0, -1]) * (tw * hang)[:, None]
                    base = c + out * th[:, None] * 1.5
                    tri(c - out * th[:, None], base, tip, 0)
                    mid = (c + tip) / 2
                    tri(mid, mid + np.array([0, 0, 1]) * th[:, None], mid + (tip - c) * 0.35 + np.array([0, 0, -1]) * (tw * 0.45)[:, None], 0)
            up = np.array([0, 0, 1.0])
            tri(c[:-1] + up * 0.003, c[:-1] - up * 0.003, c[1:], 0)
        z += (0.020 + 0.012 * r.random()) / (0.75 + 0.25 * dense)
    V, T, M = np.concatenate(V), np.concatenate(T), np.concatenate(M)
    me = mesh("fir%d" % seed, V, T, [needles, bark], M); attr(me, "up", np.clip(V[:, 2], 0, 1) ** 1.7 + 0.15 * np.hypot(V[:, 0], V[:, 1]))
    return me
quality = 1.0 if SCALE < 0.7 else 1.8
firs = [fir(100 + i, quality) for i in range(6)]
say("firs of", [len(f.polygons) for f in firs], "faces")

# ---- stones
def stone(seed):
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1.0)
    me = bpy.data.meshes.new("stone%d" % seed); bm.to_mesh(me); bm.free()
    v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
    r = np.random.default_rng(seed)
    for _ in range(15):  # planes cut off it
        d = r.normal(size=3); d /= np.linalg.norm(d); cut = 0.58 + 0.34 * r.random()
        over = np.maximum(0, v @ d - cut); v = v - 0.92 * over[:, None] * d
    k = 1 + 0.07 * fbm(v[:, 0] * 2.1 + v[:, 2] * 1.3 + seed, v[:, 1] * 2.1 - v[:, 2], 5, seed)
    v = v * k[:, None]
    me.vertices.foreach_set("co", v.astype(np.float32).ravel()); me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    n = len(v); up = v[:, 2]
    tone = np.array([0.052, 0.050, 0.050]) * (1 + 0.3 * fbm(v[:, 0] * 3, v[:, 1] * 3 + v[:, 2], 3, seed))[:, None]
    attr(me, "tone", tone); attr(me, "kind", np.stack([0 * up, 0.75 + 0 * up, 0 * up], 1)); me.materials.append(ground); me.update()
    return me
stones = [stone(200 + i) for i in range(7)]

rng = np.random.default_rng(5)
things = bpy.data.collections.new("things"); scene.collection.children.link(things)
def place(me, at, size, turn, color=(0, 0, 0, 1), lean=0.0, flat=1.0):
    o = bpy.data.objects.new(me.name, me); o.location = at; o.scale = (size, size, size * flat)
    o.rotation_euler = (lean * math.cos(turn * 7), lean * math.sin(turn * 5), turn); o.color = color
    things.objects.link(o)

boulders = []
for i in range(len(PATH3) - 1):  # beside the stream, and some in it
    a, b2 = PATH3[i], PATH3[i + 1]; l = np.linalg.norm(b2[:2] - a[:2]); d = (b2 - a)[:2] / max(l, 1e-3)
    if i < 3: continue
    for _ in range(int(l * (2.6 if i > 12 else 1.5))):
        t = rng.random(); w = 0.5 * (WIDE[i] + t * (WIDE[i + 1] - WIDE[i])); s = rng.choice([-1, 1])
        off = s * w * (0.9 + 0.9 * rng.random() ** 1.5) if rng.random() < 0.86 else (rng.random() * 2 - 1) * w * 0.8
        p = a[:2] + t * (b2 - a)[:2] + np.array([d[1], -d[0]]) * off
        boulders.append((p[0], p[1], 0.35 + 1.15 * rng.random() ** 2.4))
for _ in range(1500):  # along the shores
    y = 70 + 260 * rng.random(); x = (rng.uniform(-100, 3400) - CX) / F * y
    h = the.height(np.array([x]), np.array([y]))[0]
    if -0.5 < h < 1.0: boulders.append((x, y, 0.2 + 1.0 * rng.random() ** 3))
B = np.array(boulders); hz = the.height(B[:, 0], B[:, 1])
for (x, y, s), z in zip(boulders, hz): place(stones[rng.integers(7)], (x, y, z + 0.12 * s), s, rng.random() * 6.28, lean=0.3, flat=0.75)
np.save(os.path.join(OUT, "boulders.npy"), np.concatenate([B, hz[:, None]], 1))
say(len(boulders), "stones")

# ---- where firs grow
def grow(count, sx, y, tall, seed, where=None):
    r = np.random.default_rng(seed); yy = np.exp(r.uniform(np.log(y[0]), np.log(y[1]), count)); xx = (r.uniform(*sx, count) - CX) / F * yy
    e = 1.5
    z = the.height(xx, yy); gx = (the.height(xx + e, yy, False) - the.height(xx - e, yy, False)) / (2 * e); gy = (the.height(xx, yy + e, False) - the.height(xx, yy - e, False)) / (2 * e)
    slope = np.hypot(gx, gy); _, off, w = along(xx, yy)
    wood = fbm(xx / 46, yy / 46, 3, 300 + seed)
    ok = (z > 0.9) & (slope < 0.95) & (np.abs(off) > w + 3.2) & (z < 78 + 22 * wood) & (r.random(count) < smooth(-0.30, 0.35, wood + 0.15))
    if where is not None: ok &= where(xx, yy, z)
    ok &= ~hides(xx, yy, z, tall[1])
    n = 0
    for x0, y0, z0 in zip(xx[ok], yy[ok], z[ok]):
        H = r.uniform(*tall) * (1 - 0.45 * np.clip((z0 - 30) / 60, 0, 1))
        place(firs[r.integers(6)], (x0, y0, z0 - 0.25), H, r.random() * 6.28, (H * F / y0 / 1000, r.random(), 0, 1), 0.035); n += 1
    return n
n = grow(5200, (-150, 1700), (262, 640), (7, 15), 1, lambda x, y, z: np.abs(along(x, y)[1]) > 9)
# not before the water
open_ = lambda x, y, z: ~((CX + F * x / y > 330) & (CX + F * x / y < 640) & (HY - F * (z + 14 - EYE) / y < 925))
n += grow(520, (-150, 900), (150, 262), (8, 15), 2, open_)
n += grow(330, (2350, 3500), (72, 150), (10, 19), 3)
n += grow(16000, (-150, 3450), (1150, 2600), (12, 24), 4, lambda x, y, z: z < 130)
say(n, "firs")

def surface(sx0, sx1, step, rows):
    sx = np.arange(sx0, sx1 + step, step); X = (sx[None, :] - CX) / F * rows[:, None]; Y = np.repeat(rows[:, None], len(sx), 1)
    H = np.concatenate([the.height(X[i:i + 64], Y[i:i + 64]) for i in range(0, len(rows), 64)])
    P = np.stack([X, Y, H], -1)
    du = np.gradient(P, axis=1); dv = np.gradient(P, axis=0); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    _, off, w = along(X, Y); near = np.abs(off) - w; dist = np.hypot(X, Y)
    steep = smooth(0.90, 0.60, np.abs(N[..., 2])) * smooth(0.3, 4, H) * (0.22 + 0.78 * smooth(0, 4, near)) * smooth(10, 60, Y)
    far = smooth(700, 1200, dist)
    size = 1 + 6.5 * far
    up0 = np.abs(N[..., 2])
    out = crag(P / size[..., None], N) * size * steep
    P = P + (N * np.sign(N[..., 2:]) * np.array([1, 1, 0.5])) * (out * (1 - 0.66 * far))[..., None]
    X, Y, H = P[..., 0], P[..., 1], P[..., 2]
    du = np.gradient(P, axis=1); dv = np.gradient(P, axis=0); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    up = np.abs(N[..., 2])
    n1 = fbm(X / 14, Y / 14, 5, 401); n2 = fbm(X / 3, Y / 3 + H / 2, 4, 402); n3 = fbm(X / 60, Y / 60, 4, 403)
    line = 70 - 22 * n3 + far * 40
    lies = 0.62 * up0 + 0.38 * up
    snow = smooth(0.57, 0.71, lies + 0.10 * n1 + 0.03 * n2 + 0.10 * far) * smooth(line - 28, line + 22, H + 12 * n1)
    snow = np.maximum(snow, 0.8 * smooth(0.80, 0.93, lies + 0.10 * n1) * smooth(0.1, 0.6, n3 + 0.4 * n1) * smooth(2, 12, H))
    snow *= smooth(0.5, 4, near)
    moss = smooth(0.62, 0.86, up + 0.14 * n1) * smooth(0.6, 2.5, H) * (0.55 + 0.45 * smooth(-0.4, 0.4, n3 + 0.3 * n2)) * smooth(130, 60, H)
    wet = np.maximum(smooth(7, 0.5, near + 2.5 * n1) * smooth(200, 240, Y) * smooth(500, 440, Y), smooth(0.9, 0.1, H))
    bed = 0.5 + 0.5 * np.sin(H * 1.5 + 3 * n3 + 1.6 * n1)
    rock = np.array([0.072, 0.066, 0.062]) * (0.75 + 0.5 * bed + 0.35 * n2)[..., None] + np.array([0.030, 0.016, 0.006]) * smooth(0, 0.6, n1)[..., None]
    green = np.array([0.046, 0.056, 0.022]) * (1 + 0.5 * n2)[..., None] + np.array([0.030, 0.018, 0.004]) * smooth(-0.1, 0.5, n1)[..., None]
    T = rock + (green - rock) * moss[..., None]; T *= (1 - 0.48 * wet)[..., None]
    T += (np.array([0.66, 0.71, 0.78]) - T) * snow[..., None]
    R, C = X.shape; idx = np.arange(R * C).reshape(R, C)
    q = np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 4)
    top = np.maximum.reduce([H[:-1, :-1], H[:-1, 1:], H[1:, 1:], H[1:, :-1]]).ravel()
    low = np.minimum.reduce([H[:-1, :-1], H[:-1, 1:], H[1:, 1:], H[1:, :-1]]).ravel()
    q = q[(top > -0.05) & (low > -2.5)]
    used = np.zeros(R * C, bool); used[q.ravel()] = True; new = np.cumsum(used) - 1
    me = mesh("land", P.reshape(-1, 3)[used], new[q], [ground])
    attr(me, "tone", np.clip(T.reshape(-1, 3)[used], 0.004, 0.9)); attr(me, "kind", np.stack([snow, wet * (1 - snow), moss], -1).reshape(-1, 3)[used])
    o = bpy.data.objects.new("land", me); scene.collection.objects.link(o)
    say("land of", len(me.polygons), "faces")
    return o

def spaced(parts):  # rows: from, to, meters between them
    return np.concatenate([np.arange(a, b, d) for a, b, d in parts])

# ---- lights, each on its own
def sun(name, toward, strength, angle):
    d = bpy.data.lights.new(name, "SUN"); d.energy = strength; d.angle = math.radians(angle)
    o = bpy.data.objects.new(name, d); from mathutils import Vector
    o.rotation_euler = (-Vector(toward)).to_track_quat("-Z", "Y").to_euler(); scene.collection.objects.link(o); return o
def sheet(name, at, size, strength):
    d = bpy.data.lights.new(name, "AREA"); d.shape = "RECTANGLE"; d.size, d.size_y = size; d.energy = strength * size[0] * size[1]
    o = bpy.data.objects.new(name, d); o.location = at; scene.collection.objects.link(o); return o
moon = sun("moon", (0.74, -0.30, 0.42), 3.4, 1.0)
world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
air = world.node_tree.nodes["Background"]; air.inputs[0].default_value = (1, 1, 1, 1)
left = sheet("left", (-620, 900, 620), (900, 900), 12.0); right = sheet("right", (560, 1000, 620), (1300, 900), 12.0)
LIGHTS = {"moon": (moon, 0.10), "left": (left, 0.0), "right": (right, 0.0)}

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
cam.rotation_euler = (math.radians(90), 0, 0); cam.data.clip_end = 9000; cam.data.clip_start = 1; cam.data.sensor_fit = "HORIZONTAL"; cam.data.sensor_width = 36
vl = bpy.context.view_layer; vl.use_pass_z = True; vl.use_pass_diffuse_color = True

for region in REGIONS:
    x0, y0, w, h, k = BOX[region]
    s = SCALE
    if region == "tall":
        o = surface(-140, 1260, 1.0 / s, spaced([(140, 236, 0.5 / s), (236, 400, 0.11 / s), (400, 520, 0.35 / s), (520, 760, 0.8 / s), (760, 1150, 8), (1150, 3400, 5.0 / s)]))
    else:
        o = surface(1000, 3440, 1.15 / s, spaced([(60, 170, 0.16 / s), (170, 300, 1.2 / s), (300, 620, 1.0 / s), (620, 1150, 8), (1150, 3400, 2.4 / s)]))
    for view in VIEWS:
        yb = h if view == "main" else HY - y0 + 12
        cam.location = (0, 0, EYE if view == "main" else -EYE)
        cam.data.lens = F * 36 / w; cam.data.shift_x = (x0 + w / 2 - CX) / w; cam.data.shift_y = (HY - (y0 + yb / 2)) / w
        q = s * k * (1.0 if view == "main" else 0.5)
        scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = round(w * q), round(yb * q), 100
        for name, (o2, amb) in LIGHTS.items():
            for other, _ in LIGHTS.values(): other.hide_render = other is not o2
            air.inputs[1].default_value = amb
            st = scene.render.image_settings
            try: st.media_type = "MULTI_LAYER_IMAGE"
            except Exception: pass
            st.file_format = "OPEN_EXR_MULTILAYER"; st.color_depth = "32"
            scene.render.filepath = os.path.join(OUT, "%s_%s_%s.exr" % (region, view, name))
            bpy.ops.render.render(write_still=True)
            say(region, view, name)
    bpy.data.objects.remove(o)
say("done")
