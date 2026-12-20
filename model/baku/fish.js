// An arctic char in the red it wears to spawn, nose at x = 0.5, tail at -0.5.
// Every part is a net of the same width, so that the wall's shader can read the
// whole fish as one picture: see fish_maps below and shaders/fish.vert.
import bpy from 'bpy';
import { dice, noise, step, material } from './kit.js';
const D = bpy.data;
export const WIDE = 33;
const curve = (xs, ys) => x => { // smooth through the given points
  let i = 0; while (i < xs.length - 2 && x > xs[i + 1]) i++;
  const h = xs[i + 1] - xs[i], t = Math.min(1, Math.max(0, (x - xs[i]) / h)), m = k => k <= 0 || k >= xs.length - 1 ? (ys[Math.min(k + 1, xs.length - 1)] - ys[Math.max(0, k - 1)]) / (xs[Math.min(k + 1, xs.length - 1)] - xs[Math.max(0, k - 1)]) : (ys[k + 1] - ys[k - 1]) / (xs[k + 1] - xs[k - 1]);
  const a = t * t * (3 - 2 * t); return ys[i] * (1 - a) + ys[i + 1] * a + h * (t * (1 - t) * (1 - t) * m(i) - t * t * (1 - t) * m(i + 1));
};
const U = [0, 0.02, 0.06, 0.12, 0.20, 0.32, 0.44, 0.58, 0.70, 0.79, 0.85, 0.89];
const top = curve(U, [0.004, 0.021, 0.039, 0.058, 0.078, 0.098, 0.101, 0.083, 0.057, 0.039, 0.038, 0.044]);
const bot = curve(U, [0.004, 0.019, 0.034, 0.051, 0.070, 0.092, 0.097, 0.078, 0.052, 0.036, 0.035, 0.041]);
const wid = curve(U, [0.003, 0.017, 0.029, 0.041, 0.051, 0.059, 0.059, 0.047, 0.030, 0.017, 0.010, 0.004]);
const X = u => 0.5 - u;

// Parts: rows of WIDE points, and where in the skin each row finds its color
const body = { name: 'body', rows: 21, at: (i, j) => { // around from the belly, over one side, the back, and down the other
  const s = i / (WIDE - 1), u = 0.89 * (0.55 * s * s + 0.45 * s), a = (j / 20) * 2 * Math.PI, c = -Math.cos(a), y = Math.sin(a);
  return [X(u), Math.sign(y) * Math.pow(Math.abs(y), 0.92) * wid(u), (c > 0 ? top(u) : bot(u)) * Math.sign(c) * Math.pow(Math.abs(c), 0.94)];
} };
// A fin: from a foot line to an edge line, thin, in `rows` steps
const fin = (name, rows, foot, edge) => ({ name, rows, at: (i, j) => { const s = i / (WIDE - 1), k = j / (rows - 1), a = foot(s), b = edge(s); return [0, 1, 2].map(n => a[n] + (b[n] - a[n]) * k); } });
const bend = (s, p) => Math.pow(Math.sin(Math.PI * Math.min(1, Math.max(0, Math.pow(s, p)))), 0.8);
const tail = fin('tail', 5, s => [X(0.872), 0, 0.043 * (1 - 2 * s)], s => { const q = 1 - 2 * s, f = Math.abs(q); return [X(0.955 + 0.045 * Math.pow(f, 1.4)), 0, 0.118 * Math.sign(q) * Math.pow(f, 0.85)]; });
const dorsal = fin('dorsal', 4, s => [X(0.40 + 0.135 * s), 0, top(0.40 + 0.135 * s) * 0.95], s => [X(0.425 + 0.155 * s), 0, top(0.40 + 0.135 * s) * 0.95 + 0.078 * Math.pow(Math.max(0, 1 - s), 0.55) * step(0, 0.10, s + 0.02) + 0.012]);
const little = fin('little', 3, s => [X(0.725 + 0.022 * s), 0, top(0.73) * 0.93], s => [X(0.742 + 0.030 * s), 0, top(0.74) * 0.93 + 0.026 * bend(s, 0.7) + 0.004]);
const anal = fin('anal', 4, s => [X(0.635 + 0.095 * s), 0, -bot(0.635 + 0.095 * s) * 0.94], s => [X(0.672 + 0.085 * s), 0, -bot(0.635 + 0.095 * s) * 0.94 - 0.064 * Math.pow(Math.max(0, 1 - s), 0.6) - 0.008]);
const pair = (name, u, z, long, deep, out, sweep) => [1, -1].map(side => fin(name + (side > 0 ? 'L' : 'R'), 4,
  s => [X(u + 0.030 * s), side * wid(u) * 0.86, -bot(u) * z], s => [X(u + sweep + 0.055 * s), side * (wid(u) * 0.86 + long * out * (1 - 0.15 * s - 0.50 * s * s * s)), -bot(u) * z - long * deep * (1 - 0.10 * s - 0.45 * s * s * s)]));
const pect = pair('pect', 0.185, 0.62, 0.125, 0.42, 0.80, 0.075), pelv = pair('pelv', 0.505, 0.90, 0.085, 0.60, 0.62, 0.055);
// As they are drawn: what is seen through, or lies behind, first
export const PARTS = [pelv[1], pelv[0], pect[1], anal, tail, body, dorsal, little, pect[0]];
const SKIN = { w: 512, h: 512, body: [0, 320], tail: [320, 376], dorsal: [376, 412], anal: [412, 448], pair: [448, 496], little: [496, 512] };
const skinOf = n => n === 'body' ? SKIN.body : n === 'tail' ? SKIN.tail : n === 'dorsal' ? SKIN.dorsal : n === 'anal' ? SKIN.anal : n === 'little' ? SKIN.little : SKIN.pair;

// Its skin. Across: from nose to tail, or along a fin's foot; down: around it, or out to the fin's edge
export function skin() {
  const { w, h } = SKIN, px = new Float32Array(w * h * 4), r = dice(8), spots = [];
  const mix = (a, b, k) => [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k];
  for (let i = 0; i < 900 && spots.length < 120; i++) { const u = 0.18 + 0.68 * r(), k = 0.24 + 0.56 * r(), size = (0.0026 + 0.0032 * r()) * (1.25 - 0.8 * Math.max(0, u - 0.4)); if (spots.every(q => Math.hypot(q[0] - u, (q[1] - k) * 0.15) > 1.7 * (q[2] + size) + 0.004)) spots.push([u, k, size]); } // along, height on the side 0..1, size
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const s = (x + 0.5) / w; let c, o = (y * w + x) * 4;
    if (y < SKIN.body[1]) {
      const a = (y + 0.5) / SKIN.body[1], k = 1 - Math.abs(2 * a - 1), u = 0.89 * (0.55 * s * s + 0.45 * s); // k: 0 belly, 1 back
      const up = 0.5 - 0.5 * Math.cos(Math.PI * k), n = noise(u * 60, a * 40, 5), n2 = noise(u * 190, a * 130, 6);
      c = mix([0.80, 0.135, 0.018], [0.62, 0.20, 0.055], step(0.1, 0.34, up)); c = mix(c, [0.17, 0.155, 0.105], step(0.30, 0.56, up + 0.06 * (n - 0.5))); c = mix(c, [0.020, 0.042, 0.040], step(0.52, 0.90, up + 0.10 * (n - 0.5)));
      c = mix(c, [0.92, 0.80, 0.66], 0.35 * step(0.07, 0.0, up));
      const scale = 0.82 + 0.36 * n2; c = c.map(v => v * scale);
      for (const [su, sk, size] of spots) { const du = u - su, dk = (up - sk) * 0.15; if (Math.abs(du) < 0.012 && Math.abs(dk) < 0.012) { const d = Math.hypot(du, dk); c = mix(c, [0.86, 0.50, 0.38], 0.85 * step(size, size * 0.45, d) * step(0.95, 0.75, up)); } }
      // the head: smooth, its gill cover, the mouth, an eye
      const head = step(0.185, 0.150, u - 0.020 * Math.cos((up - 0.42) * 3)); c = mix(c, mix([0.46, 0.15, 0.05], [0.030, 0.050, 0.046], step(0.18, 0.55, up)), 0.75 * head);
      const gill = Math.abs(u - 0.172 - 0.020 * Math.cos((up - 0.42) * 3)); c = mix(c, [0.01, 0.01, 0.01], 0.75 * step(0.006, 0.001, gill) * step(0.06, 0.16, up) * step(0.80, 0.62, up));
      const jaw = Math.abs(up - (0.30 - 1.1 * (u - 0.0))); c = mix(c, [0.012, 0.008, 0.008], 0.85 * step(0.035, 0.008, jaw) * step(0.082, 0.072, u));
      const e = Math.hypot(u - 0.060, (up - 0.62) * 0.070); c = mix(c, [0.62, 0.42, 0.10], step(0.0120, 0.0104, e)); c = mix(c, [0.003, 0.003, 0.004], step(0.0076, 0.0064, e)); c = mix(c, [0.9, 0.95, 1], step(0.0024, 0.0014, Math.hypot(u - 0.0575, (up - 0.665) * 0.070)));
    } else {
      const name = Object.keys(SKIN).find(k => Array.isArray(SKIN[k]) && y >= SKIN[k][0] && y < SKIN[k][1]), [a, b] = SKIN[name], k = (y + 0.5 - a) / (b - a);
      const ray = 0.72 + 0.28 * Math.sin(s * (name === 'tail' ? 150 : 95) + 1.5 * k) * step(0, 0.3, k);
      const red = name === 'pair' || name === 'anal';
      c = red ? mix([0.62, 0.085, 0.015], [0.80, 0.16, 0.03], k) : name === 'tail' ? mix([0.10, 0.075, 0.05], [0.34, 0.07, 0.02], Math.abs(2 * s - 1)) : mix([0.05, 0.058, 0.048], [0.13, 0.10, 0.07], k);
      c = c.map(v => v * ray); if (red) c = mix(c, [0.95, 0.93, 0.90], step(0.085, 0.045, s)); if (name === 'tail') c = mix(c, [0.92, 0.88, 0.84], 0.8 * step(0.95, 0.975, Math.abs(2 * s - 1)));
    }
    for (let n = 0; n < 3; n++) px[o + n] = Math.max(0, Math.min(1, c[n])); px[o + 3] = 1;
  }
  return px;
}

export async function fish(name) {
  const P = [], F = [], T = []; let n = 0;
  for (const part of PARTS) {
    const [a, b] = skinOf(part.name);
    for (let j = 0; j < part.rows; j++) for (let i = 0; i < WIDE; i++) { P.push(...part.at(i, j)); T.push([i / (WIDE - 1), (a + (b - a) * (0.004 + 0.992 * j / (part.rows - 1))) / SKIN.h]); }
    for (let j = 0; j < part.rows - 1; j++) for (let i = 0; i < WIDE - 1; i++) { const q = n + j * WIDE + i; F.push(q, q + 1, q + WIDE + 1, q + WIDE); }
    n += part.rows * WIDE;
  }
  const me = D.meshes.new(name), ob = D.objects.new(name, me), uv = new Float32Array(F.length * 2); F.forEach((v, i) => { uv[i * 2] = T[v][0]; uv[i * 2 + 1] = T[v][1]; });
  await bulk.mesh_upload({ object: name, positions: new Float32Array(P), face_vertices: new Int32Array(F), face_sizes: new Int32Array(F.length / 4).fill(4), uvs: uv }); ob.data.shade_smooth();
  const im = D.images.new('skin', { width: SKIN.w, height: SKIN.h, float_buffer: true }), px = skin(); im.colorspace_settings.name = 'Linear Rec.709'; im.pixels.foreach_set(px); im.update(); im.pack(); // row 0 at the bottom, as v = 0 is
  ob.data.materials.append(material('char', k => { const t = k.node('ShaderNodeTexImage'); t.image = im; k.link(t.outputs.get('Color'), k.b.inputs.get('Base Color')); k.set('Roughness', 0.32); k.set('Coat Weight', 0.5); k.set('Coat Roughness', 0.15); }));
  return ob;
}

// The fish as numbers: each part's rows, closed by a row drawn to a point at
// either end, so one unbroken net draws all the parts. Four pictures one under
// another: position (high bytes), position (low), normal, and where in the skin.
export function fish_maps() {
  const rows = []; // [points, normals, v]
  for (const part of PARTS) {
    const [a, b] = skinOf(part.name), p = [], nn = [], R = part.rows;
    for (let j = 0; j < R; j++) p.push(Array.from({ length: WIDE }, (_, i) => part.at(i, j)));
    for (let j = 0; j < R; j++) nn.push(p[j].map((q, i) => {
      const wrap = part.name === 'body', e = p[j][Math.min(WIDE - 1, i + 1)], w = p[j][Math.max(0, i - 1)], s = p[j < R - 1 ? j + 1 : wrap ? 1 : j][i], t = p[j > 0 ? j - 1 : wrap ? R - 2 : j][i];
      const d = [0, 1, 2].map(k => e[k] - w[k]), f = [0, 1, 2].map(k => s[k] - t[k]), c = [d[1] * f[2] - d[2] * f[1], d[2] * f[0] - d[0] * f[2], d[0] * f[1] - d[1] * f[0]], l = Math.hypot(...c) || 1;
      let m = c.map(x => x / l); if (wrap && m[1] * q[1] + m[2] * q[2] < 0) m = m.map(x => -x); return m;
    }));
    const V = j => (a + (b - a) * (0.01 + 0.98 * j / (R - 1))) / SKIN.h, kind = part.name === 'body' ? 0 : 1;
    rows.push([p[0].map(() => p[0][0]), nn[0], V(0), kind]); for (let j = 0; j < R; j++) rows.push([p[j], nn[j], V(j), kind]); rows.push([p[R - 1].map(() => p[R - 1][0]), nn[R - 1], V(R - 1), kind]);
  }
  const R = rows.length, out = new Uint8Array(WIDE * R * 4 * 4).fill(255), put = (q, r, i, c) => { const o = ((q * R + r) * WIDE + i) * 4; out[o] = c[0]; out[o + 1] = c[1]; out[o + 2] = c[2]; };
  rows.forEach(([p, n, v, kind], r) => { for (let i = 0; i < WIDE; i++) {
    const c = p[i].map((x, k) => Math.round(Math.min(1, Math.max(0, k === 0 ? x + 0.5 : x * 2 + 0.5)) * 65535)); put(0, r, i, c.map(x => x >> 8)); put(1, r, i, c.map(x => x & 255)); put(2, r, i, n[i].map(x => Math.round((x * 0.5 + 0.5) * 255)));
    const w = Math.round(v * 65535); put(3, r, i, [w >> 8, w & 255, kind * 255]);
  } });
  return { wide: WIDE, rows: R, bytes: out };
}
