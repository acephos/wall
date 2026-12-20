# A quick picture of a render, lit about as the wall lights it:  blender -b -P look.py -- OUT region...
import sys, os, numpy as np, OpenImageIO as oiio
args = sys.argv[sys.argv.index("--") + 1:]
def read(path):
    f = oiio.ImageInput.open(path); a = f.read_image(0, 0, 0, f.spec().nchannels, "float"); n = list(f.spec().channelnames); f.close()
    return {k: a[..., i] for i, k in enumerate(n)}
def load(path):
    """One light's picture, and by the same names what was rendered beside it (baku/render.js)."""
    own = read(path); stem = path.rsplit("_", 1)[0]; more = {}
    def get(key):
        name, c = key.rsplit(".", 1)
        if name == "Combined": return own[c]
        f = "color" if name == "Diffuse Color" else "data"
        if f not in more: more[f] = read("%s_%s.exr" % (stem, f))
        return more[f][c if f == "color" else {"Depth": "R", "sway": "G", "phase": "B"}[name]]
    return get, list(own)
def lum(get): return 0.3 * get("Combined.R") + 0.59 * get("Combined.G") + 0.11 * get("Combined.B")
if __name__ == "__main__":
    for name in [a for a in args[1:] if a[0] != "-"]:
        g, n = load(os.path.join(args[0], name + "_moon.exr"))
        out = 0
        for light, c in (("moon", (0.30, 0.36, 0.46)), ("left", (0.10, 0.55, 0.36)), ("right", (0.28, 0.22, 0.62))):
            g, n = load(os.path.join(args[0], "%s_%s.exr" % (name, light)))
            out = out + np.stack([g("Combined." + k) for k in "RGB"], -1) * np.array(c)
        a = g("Combined.A")[..., None]
        sky = np.linspace(0.010, 0.05, a.shape[0])[:, None, None] * np.array([0.45, 0.8, 1.0]) * np.ones_like(a)
        v = out + sky * (1 - a); v = v * 1.6; v = v / (1 + v * 0.6); v = np.clip(v, 0, 1) ** (1 / 2.2)
        o = oiio.ImageOutput.create("x.jpg"); s = oiio.ImageSpec(v.shape[1], v.shape[0], 3, "uint8"); s.attribute("CompressionQuality", 92)
        p = os.path.join(args[0], name + ".jpg"); o.open(p, s); o.write_image(v.astype(np.float32)); o.close(); print(p, n if "-v" in args else "")
