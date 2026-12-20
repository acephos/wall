# A quick picture of a render, lit about as the wall lights it:  blender -b -P look.py -- OUT region...
import sys, os, numpy as np, OpenImageIO as oiio
args = sys.argv[sys.argv.index("--") + 1:]
def load(path):
    f = oiio.ImageInput.open(path); found, part = {}, 0
    while f.seek_subimage(part, 0):  # one for each pass
        spec = f.spec(); a = f.read_image(part, 0, 0, spec.nchannels, "float"); part += 1
        for i, x in enumerate(spec.channelnames): found[(x if "." in x[:-2] else spec.getattribute("name") + "." + x).lower()] = a[..., i]
    f.close(); n = list(found)
    def get(key): return found[[k for k in n if k.endswith(key.lower())][0]]
    return get, n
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
