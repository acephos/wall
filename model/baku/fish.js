// An arctic char (Salvelinus alpinus) in the red it wears to spawn, nose at x = 0.5, tail at -0.5.
// Every part is a net of the same width, so that the wall's shader can read the
// whole fish as one picture: see fish_maps below and blood/drawings/fish.vert.
// Lengths are fractions of the total length (nose to tail tip = 1), u = distance from the nose.
import bpy from 'bpy';
import { dice, noise, hash, step, material } from './kit.js';
const D = bpy.data;
export const WIDE = 33;
const PI = Math.PI, clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), lerp = (a, b, t) => a + (b - a) * t;
// a smooth curve through the points that never overshoots (monotone cubic)
const curve = (xs, ys) => {
  const n = xs.length, d = [], m = [];
  for (let i = 0; i < n - 1; i++) d.push((ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]));
  for (let i = 0; i < n; i++) m.push(i === 0 ? d[0] : i === n - 1 ? d[n - 2] : d[i - 1] * d[i] <= 0 ? 0 : 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]));
  return x => {
    let i = 0; while (i < n - 2 && x > xs[i + 1]) i++;
    const h = xs[i + 1] - xs[i], t = clamp((x - xs[i]) / h), t2 = t * t, t3 = t2 * t;
    return (2 * t3 - 3 * t2 + 1) * ys[i] + (t3 - 2 * t2 + t) * h * m[i] + (3 * t2 - 2 * t3) * ys[i + 1] + (t3 - t2) * h * m[i + 1];
  };
};
// Body: half-height above and below the axis, half-width, by u. Deepest just ahead of the dorsal fin,
// a deep head, a narrow caudal peduncle, flattened sideways a little (width / depth ~ 0.62).
const UMAX = 0.925, U = [0, 0.05, 0.10, 0.15, 0.20, 0.28, 0.36, 0.44, 0.52, 0.60, 0.68, 0.76, 0.82, 0.86, 0.89, UMAX];
const top = curve(U, [0.026, 0.038, 0.053, 0.065, 0.075, 0.088, 0.095, 0.094, 0.083, 0.068, 0.052, 0.039, 0.0325, 0.0295, 0.0266, 0.0232]);
const bot = curve(U, [0.026, 0.037, 0.050, 0.061, 0.069, 0.082, 0.090, 0.090, 0.082, 0.067, 0.051, 0.039, 0.0325, 0.0295, 0.0266, 0.0232]);
const wid0 = curve(U, [0.017, 0.028, 0.039, 0.047, 0.053, 0.057, 0.058, 0.055, 0.048, 0.039, 0.030, 0.0225, 0.0170, 0.0135, 0.0100, 0.0072]);
const wid = u => wid0(u) + 0.0035 * Math.exp(-Math.pow((u - 0.062) / 0.018, 2)); // the eyes just stand out of the head
const X = u => 0.5 - u;
const cap = (u, a) => { const t = Math.min(1, u / a); return Math.sqrt(1 - (1 - t) * (1 - t)); }; // a blunt, rounded snout
const uOf = s => { const w = s * s * s; return UMAX * (Math.pow(s, 1.6) * (1 - w) + (1 - Math.pow(1 - s, 1.6)) * w); }; // rings crowd at both ends, where the body closes
// a point on the skin at u, a: the angle around from the belly (0), over the +y flank (PI/2), the back (PI), and down the other side
const ring = (u, a) => {
  const y = Math.sin(a), c = -Math.cos(a);
  const e = cap(UMAX - u, 0.050); // the body ends rounded, over the root of the tail
  return [X(u), Math.sign(y) * Math.pow(Math.abs(y), 0.92) * wid(u) * cap(u, 0.055) * e, (c > 0 ? top(u) : bot(u)) * Math.sign(c) * Math.pow(Math.abs(c), 0.94) * cap(u, 0.05) * e];
};

// Parts: rows of WIDE points, and where in the skin each row finds its color
const body = { name: 'body', rows: 21, at: (i, j) => ring(uOf(clamp(i / (WIDE - 1))), PI * j / 10) };
// A fin: from a foot line to an edge line, thin, in `rows` steps
const fin = (name, rows, foot, edge, kz = k => k) => ({ name, rows, at: (i, j) => { const s = clamp(i / (WIDE - 1)), k = j / (rows - 1), a = foot(s), b = edge(s); return [0, 1, 2].map(n => a[n] + (b[n] - a[n]) * (n === 2 ? kz(k) : k)); } });
const unit = v => { const l = Math.hypot(...v); return v.map(x => x / l); };
// Tail: a shallow fork with rounded lobes, ~0.2 tip to tip
const tail = fin('tail', 5, s => [X(0.862), 0, 0.029 * (1 - 2 * s)], s => {
  const q = 1 - 2 * s, f = Math.abs(q), t = step(0.84, 1, f);
  return [X(0.968 + 0.032 * Math.pow(Math.sin(PI / 2 * f), 1.4) - 0.012 * t * t), 0, 0.100 * Math.sign(q) * (Math.pow(f, 0.9) - 0.05 * t * t)];
}, k => Math.pow(k, 1.45)); // the rays leave the peduncle nearly level, then fan out: a concave margin
// Dorsal: in the middle of the back, tallest at the front, raked back, a concave tail edge
const DU = 0.43, DL = 0.110, DH = 0.078, dh = s => DH * (1 - 0.70 * Math.pow(s, 1.25)) * (0.80 + 0.20 * step(0, 0.12, s));
const dorsal = fin('dorsal', 4, s => [X(DU + DL * s), 0, top(DU + DL * s) * 0.96], s => [X(DU + DL * s + 0.040 * dh(s) / DH), 0, top(DU + DL * s) * 0.96 + dh(s)]);
// Adipose: a small fleshy flap over the end of the anal fin
const little = fin('little', 3, s => [X(0.774 + 0.030 * s), 0, top(0.78) * 0.96], s => [X(0.774 + 0.030 * s + 0.012), 0, top(0.78) * 0.96 + 0.003 + 0.020 * Math.sqrt(Math.sin(PI * s))]);
// Anal: under the rear body, long front ray, concave edge
const AU = 0.655, AL = 0.080, AH = 0.070, ah = s => AH * (0.34 + 0.66 * Math.pow(1 - s, 1.4)) * (0.82 + 0.18 * step(0, 0.1, s));
const anal = fin('anal', 4, s => [X(AU + AL * s), 0, -bot(AU + AL * s) * 0.96], s => [X(AU + AL * s + 0.026 * ah(s) / AH), 0, -bot(AU + AL * s) * 0.96 - ah(s)]);
// Paired fins: the foot is a short line drawn on the flank (from u0,a0 to u1,a1), the rays fan out from it
// towards d0 (the leading ray) .. d1 (the last), as [back, out, down]; shape: length of each ray from 0 .. 1 of the foot
const pair = (name, u0, u1, a0, a1, L, shape, d0, d1) => [1, -1].map(side => {
  const foot = s => { const p = ring(lerp(u0, u1, s), lerp(a0, a1, s)); return [p[0], side * p[1] * 0.95, p[2] * 0.95]; };
  return fin(name + (side > 0 ? 'L' : 'R'), 4, foot, s => { const f = foot(s), d = unit([0, 1, 2].map(n => lerp(d0[n], d1[n], s))), l = L * shape(s); return [f[0] - d[0] * l, f[1] + side * d[1] * l, f[2] - d[2] * l]; });
});
const pect = pair('pect', 0.198, 0.224, 1.36, 0.86, 0.122, s => Math.max(0.35, Math.sqrt(Math.max(0, 1 - Math.pow((s - 0.2) / (s < 0.2 ? 0.3 : 0.85), 2)))), [0.92, 0.34, 0.06], [0.66, 0.10, 0.72]);
const pelv = pair('pelv', 0.500, 0.523, 0.62, 0.42, 0.092, s => Math.max(0.35, Math.sqrt(Math.max(0, 1 - Math.pow((s - 0.15) / (s < 0.15 ? 0.25 : 0.9), 2)))), [0.74, 0.28, 0.55], [0.92, 0.10, 0.38]);
// As they are drawn: what is seen through, or lies behind, first
export const PARTS = [pelv[1], pelv[0], pect[1], anal, tail, body, dorsal, little, pect[0]];
// The skin picture: the body (both flanks, belly to back to belly) above, then a band for each kind of fin
const SKIN = { w: 1024, h: 1024, body: [0, 640], tail: [640, 736], dorsal: [736, 800], anal: [800, 864], pair: [864, 960], little: [960, 1024] };
const skinOf = n => n === 'body' ? SKIN.body : n === 'tail' ? SKIN.tail : n === 'dorsal' ? SKIN.dorsal : n === 'anal' ? SKIN.anal : n === 'little' ? SKIN.little : SKIN.pair;
const V = (part, j) => { const [a, b] = skinOf(part.name); return (a + (b - a) * (0.01 + 0.98 * j / (part.rows - 1))) / SKIN.h; }; // the picture row row j reads

// Colors are linear light.
const gradient = (stops, t) => { // smooth between [t, [r,g,b]] stops
  if (t <= stops[0][0]) return stops[0][1]; const n = stops.length; if (t >= stops[n - 1][0]) return stops[n - 1][1];
  let i = 0; while (t > stops[i + 1][0]) i++; const a = stops[i], b = stops[i + 1], k = step(a[0], b[0], t);
  return [lerp(a[1][0], b[1][0], k), lerp(a[1][1], b[1][1], k), lerp(a[1][2], b[1][2], k)];
};
const FLANK = [[0, [0.80, 0.30, 0.09]], [0.06, [0.80, 0.19, 0.035]], [0.30, [0.72, 0.15, 0.028]], [0.40, [0.50, 0.20, 0.06]], [0.47, [0.34, 0.27, 0.15]], [0.56, [0.22, 0.225, 0.14]], [0.67, [0.085, 0.115, 0.078]], [0.79, [0.038, 0.062, 0.054]], [0.90, [0.021, 0.038, 0.042]], [1, [0.014, 0.029, 0.035]]];
const HEAD = [[0, [0.80, 0.42, 0.22]], [0.16, [0.74, 0.26, 0.09]], [0.34, [0.38, 0.25, 0.11]], [0.48, [0.20, 0.205, 0.115]], [0.62, [0.075, 0.100, 0.060]], [0.80, [0.030, 0.050, 0.042]], [1, [0.016, 0.030, 0.034]]];

// Its skin. Across: from nose to tail, or along a fin's foot; down: around it, or out to the fin's edge.
// The body is painted in true lengths (u along, and the way round the cross section), so spots are round and scales are the same size everywhere.
export function skin() {
  const { w, h } = SKIN, BH = SKIN.body[1], half = BH / 2, px = new Float32Array(w * h * 4);
  const Ux = new Float32Array(w), P = new Float32Array(w), Wa = new Float32Array(w * half); // Wa: the way round from the belly to this row, along the flank
  for (let x = 0; x < w; x++) {
    const u = uOf((x + 0.5) / w); Ux[x] = u; let prev = null, acc = 0;
    for (let y = 0; y < half; y++) { const p = ring(u, PI * clamp(((y + 0.5) / BH - 0.01) / 0.98) * 2); if (prev) acc += Math.hypot(p[1] - prev[1], p[2] - prev[2]); Wa[y * w + x] = acc; prev = p; }
    const pb = ring(u, PI); P[x] = acc + Math.hypot(pb[1] - prev[1], pb[2] - prev[2]);
  }
  const colOf = u => { let a = 0, b = w - 1; while (a < b) { const m = (a + b) >> 1; if (Ux[m] < u) a = m + 1; else b = m; } return a; };
  const mix = (c, t, r, g, b) => { c[0] += (r - c[0]) * t; c[1] += (g - c[1]) * t; c[2] += (b - c[2]) * t; };
  const put = (x, y, c) => { const o = (y * w + x) * 4; px[o] = Math.max(0, Math.min(1, c[0])); px[o + 1] = Math.max(0, Math.min(1, c[1])); px[o + 2] = Math.max(0, Math.min(1, c[2])); px[o + 3] = 1; };
  const body = new Float32Array(w * BH * 3); // linear colors before the spots
  for (let y = 0; y < BH; y++) {
    const side = y < half ? 0 : 1, ya = side ? BH - 1 - y : y;
    for (let x = 0; x < w; x++) {
      const u = Ux[x], W = Wa[ya * w + x], Pw = P[x], f = W / Pw, n1 = noise(u * 45, W * 45, 5 + side) - 0.5, n2 = noise(u * 260, W * 260, 6) - 0.5, n3 = noise(u * 14, W * 14, 7 + side) - 0.5;
      const ff = clamp(f + 0.05 * n1 + 0.02 * n3), hd = 1 - step(0.150, 0.205, u);
      let c = gradient(FLANK, ff).slice();
      // a silver sheen along the middle of the flank, a dark saddle down the spine, some mottling on the back
      const sheen = Math.exp(-Math.pow((f - 0.50) / 0.085, 2)) * step(0.14, 0.30, u); mix(c, 0.38 * sheen, 0.50, 0.41, 0.28);
      mix(c, 0.55 * step(0.90, 0.99, f), 0.010, 0.022, 0.028);
      const mot = (1 + 0.9 * n3 + 0.5 * n1) * 1; for (let q = 0; q < 3; q++) c[q] *= lerp(1, Math.max(0.55, mot), step(0.55, 0.9, f));
      // the scales: rows along the body, each scale overlapping the next, the free edge an arc
      { const cw = W / 0.0072, row = Math.floor(cw), cu = u / 0.0090 + (row & 1) * 0.5, fx = cu - Math.floor(cu), fy = cw - row, id = hash(Math.floor(cu), row, 3), edge = 0.95 - 0.55 * (2 * fy - 1) * (2 * fy - 1);
        const line = Math.exp(-Math.pow((fx - edge) / 0.07, 2)), lit = fx < edge ? 0.05 * step(0, edge, fx) : -0.06 * step(edge, edge + 0.12, fx);
        const sc = (1 + 0.10 * (id - 0.5) * (0.4 + 0.6 * sheen) * 2 + lit - 0.13 * line) * (1 + 0.09 * n2); for (let q = 0; q < 3; q++) c[q] *= lerp(1, sc, 0.30 + 0.30 * sheen); }
      // the lateral line: a faint pale thread with pores, just above the middle of the flank
      { const fl = 0.575 - 0.045 * step(0.55, 0.88, u), d = (f - fl) * Pw, along = step(0.19, 0.21, u) * step(0.885, 0.87, u);
        mix(c, 0.30 * along * Math.exp(-Math.pow(d / 0.0016, 2)), 0.30, 0.29, 0.22);
        const pu = (u / 0.0075) % 1, pore = Math.exp(-Math.pow((pu - 0.5) / 0.14, 2)) * Math.exp(-Math.pow(d / 0.0013, 2)); mix(c, 0.45 * along * pore, 0.52, 0.50, 0.40); }
      // the head: no scales, a gill cover with a dark edge, a mouth, nostril, an eye
      if (hd > 0) {
        const hc = gradient(HEAD, clamp(f + 0.03 * n1)).slice(); for (let q = 0; q < 3; q++) hc[q] *= 1 + 0.18 * n2;
        const cheek = Math.exp(-Math.pow((f - 0.46) / 0.14, 2)) * step(0.075, 0.115, u); mix(hc, 0.40 * cheek, 0.36, 0.31, 0.17);
        mix(c, 0.60 * step(0.0, 0.5, hd) * hd, hc[0], hc[1], hc[2]);
      }
      { const ug = 0.188 + 0.020 * Math.sin(PI * clamp((f - 0.10) / 0.80)), d = u - ug, vis = step(0.14, 0.28, f) * step(0.90, 0.78, f);
        for (let q = 0; q < 3; q++) c[q] *= 1 - vis * (0.50 * Math.exp(-Math.pow(d / 0.0013, 2)) + 0.22 * step(0.0, 0.005, d) * step(0.014, 0.006, d)) + vis * 0.10 * step(0.0, -0.014, d) * step(-0.0, -0.002, d); }
      { // mouth: a line from the tip back to under the eye, a paler lip, the lower jaw a little redder
        const lineF = 0.485 - 0.050 * step(0, 0.088, u), d = (f - lineF) * Pw, span = step(0.0, 0.003, u) * step(0.092, 0.080, u);
        mix(c, 0.90 * span * Math.exp(-Math.pow(d / 0.0016, 2)), 0.006, 0.004, 0.004);
        mix(c, 0.35 * span * Math.exp(-Math.pow((d + 0.0022) / 0.0014, 2)), 0.62, 0.40, 0.28);
        const nose = Math.hypot(u - 0.034, (f - 0.80) * Pw); mix(c, 0.85 * step(0.0021, 0.0012, nose), 0.004, 0.004, 0.004);
        const eye = Math.hypot(u - 0.062, (f - 0.60) * Pw); // iris, pupil, glint
        mix(c, 0.55 * step(0.0195, 0.0145, eye), 0.012, 0.012, 0.010); mix(c, step(0.0138, 0.0124, eye), 0.60, 0.40, 0.07); mix(c, 0.45 * step(0.0138, 0.0060, eye), 0.90, 0.70, 0.25);
        mix(c, step(0.0086, 0.0077, eye), 0.002, 0.002, 0.003); mix(c, step(0.0017, 0.0010, Math.hypot(u - 0.0585, (f - 0.60) * Pw - 0.0036)), 0.85, 0.92, 1.0); }
      const o = (y * w + x) * 3; body[o] = c[0]; body[o + 1] = c[1]; body[o + 2] = c[2];
    }
  }
  // spots: pale cream-pink, round, bigger on the flanks, finer and sparser toward the back and the tail
  const Pat = u => P[colOf(u)];
  for (let side = 0; side < 2; side++) {
    const r = dice(8 + side * 11), spots = [], want = [[140, 0.0028, 0.0034], [90, 0.0013, 0.0010]];
    want.forEach(([count, r0, rv], kind) => { for (let i = 0; i < 6000 && spots.filter(q => q[3] === kind).length < count; i++) {
      const u = (kind ? 0.16 : 0.21) + (0.88 - (kind ? 0.16 : 0.21)) * r(), f = kind ? 0.58 + 0.39 * r() : 0.30 + 0.62 * r();
      if (!kind && r() > 0.45 + 0.55 * step(0.3, 0.66, f)) continue;
      const size = (r0 + rv * Math.pow(r(), 1.4)) * (0.80 + 0.35 * step(0.15, 0.40, u)) * (1 - 0.45 * step(0.55, 0.88, u)) * (1 - 0.30 * step(0.72, 0.95, f)) * (0.75 + 0.25 * step(0.32, 0.5, f)), Pu = Pat(u);
      if (spots.every(q => Math.hypot(q[0] - u, (q[1] - f) * Pu) > 1.5 * (q[2] + size) + 0.0035)) spots.push([u, f, size, kind, r() * 6.28, r() * 6.28]);
    } });
    for (const [su, sf, size, , p1, p2] of spots) {
      const x0 = colOf(Math.max(0, su - size - 0.004)), x1 = colOf(su + size + 0.004);
      for (let x = x0; x <= x1; x++) for (let yy = 0; yy < half; yy++) {
        const W = Wa[yy * w + x], du = Ux[x] - su, dw = W - sf * P[x], ang = Math.atan2(dw, du), d = Math.hypot(du, dw) / (1 + 0.07 * Math.sin(2 * ang + p1) + 0.04 * Math.sin(3 * ang + p2)); if (d > size + 0.0012) continue;
        const y = side ? BH - 1 - yy : yy, o = (y * w + x) * 3, a = step(size + 0.0006, size - 0.0006, d), glow = 1 - 0.30 * step(0, size, d);
        body[o] += (0.68 * glow - body[o]) * a * 0.90; body[o + 1] += (0.47 * glow - body[o + 1]) * a * 0.90; body[o + 2] += (0.35 * glow - body[o + 2]) * a * 0.90;
      }
    }
  }
  for (let y = 0; y < BH; y++) for (let x = 0; x < w; x++) { const o = (y * w + x) * 3; put(x, y, [body[o], body[o + 1], body[o + 2]]); }
  // the fins: s along the foot (leading edge at 0), k out from the foot to the edge
  const kOf = (y, a, b) => clamp(((y + 0.5 - a) / (b - a) - 0.01) / 0.98);
  for (const name of ['tail', 'dorsal', 'anal', 'pair', 'little']) {
    const [a, b] = SKIN[name];
    for (let y = a; y < b; y++) for (let x = 0; x < w; x++) {
      const s = (x + 0.5) / w, k = kOf(y, a, b), nz = noise(s * 30, k * 6, 11) - 0.5; let c;
      if (name === 'tail') {
        const f = Math.abs(2 * s - 1), idx = Math.floor(s * 36), cs = (s * 36) % 1, ray = Math.pow(0.5 + 0.5 * Math.cos(2 * PI * cs), 1.5), ray2 = Math.pow(0.5 + 0.5 * Math.cos(4 * PI * cs + 1), 1.5), rr = lerp(ray, ray2, step(0.4, 0.8, k)), hr = hash(idx, 1, 2);
        c = mix2(gradient([[0, [0.060, 0.058, 0.040]], [0.18, [0.100, 0.075, 0.042]], [0.5, [0.28, 0.090, 0.035]], [1, [0.46, 0.13, 0.045]]], clamp(k * 0.95 + 0.35 * f * k)), [0.60, 0.17, 0.06], 0.25 * f * step(0.2, 0.9, k));
        for (let q = 0; q < 3; q++) c[q] *= (0.70 + 0.30 * rr) * (0.93 + 0.14 * hr) * (1 + 0.25 * nz * step(0.3, 0.8, k));
        c = mix2(c, [0.75, 0.62, 0.50], 0.85 * step(0.945, 0.975, f) * step(0.05, 0.25, k)); // pale rim on the outer lobes
        c = mix2(c, [0.50, 0.22, 0.16], 0.45 * step(0.90, 0.99, k)); // thin, see-through trailing edge
      } else if (name === 'dorsal') {
        const idx = Math.floor(s * 12), cs = (s * 12) % 1, ray = Math.pow(0.5 + 0.5 * Math.cos(2 * PI * cs), 1.5), ray2 = Math.pow(0.5 + 0.5 * Math.cos(4 * PI * cs), 1.5), rr = lerp(ray, ray2, step(0.5, 0.9, k));
        c = gradient([[0, [0.035, 0.045, 0.038]], [0.6, [0.075, 0.075, 0.050]], [1, [0.16, 0.085, 0.050]]], k);
        for (let q = 0; q < 3; q++) c[q] *= (0.68 + 0.32 * rr) * (0.94 + 0.12 * hash(idx, 2, 2)) * (1 + 0.55 * nz * step(0.1, 0.5, k));
        c = mix2(c, [0.60, 0.55, 0.42], 0.75 * step(0.07, 0.035, s) * step(0.05, 0.2, k)); c = mix2(c, [0.40, 0.20, 0.12], 0.35 * step(0.92, 0.99, k));
      } else if (name === 'little') {
        const e = Math.max(step(0.5, 0.98, k), step(0.12, 0.0, Math.min(s, 1 - s)) * 0.8);
        c = mix2([0.035, 0.050, 0.040], [0.55, 0.12, 0.03], 0.9 * e);
      } else { // anal and paired fins: red-orange, a white leading edge with a black line behind it
        const n = name === 'anal' ? 11 : 14, wl = name === 'anal' ? 0.045 : 0.07, idx = Math.floor(s * n), cs = (s * n) % 1, ray = Math.pow(0.5 + 0.5 * Math.cos(2 * PI * cs), 1.4), ray2 = Math.pow(0.5 + 0.5 * Math.cos(4 * PI * cs), 1.4), rr = lerp(ray, ray2, step(0.45, 0.85, k));
        c = gradient([[0, [0.52, 0.11, 0.025]], [0.5, [0.78, 0.16, 0.03]], [1, [0.86, 0.26, 0.10]]], k);
        for (let q = 0; q < 3; q++) c[q] *= (0.74 + 0.26 * rr) * (0.94 + 0.12 * hash(idx, 3, 2)) * (1 + 0.2 * nz);
        c = mix2(c, [0.38, 0.14, 0.09], 0.45 * step(0.88, 0.99, k)); // membrane thins out at the edge
        c = mix2(c, [0.015, 0.008, 0.008], 0.85 * step(wl, wl * 1.25, s) * step(wl * 1.9, wl * 1.55, s)); // the black line
        c = mix2(c, [0.84, 0.82, 0.78], step(wl * 1.05, wl * 0.9, s) * step(0.0, 0.10, k + 0.1)); // the white edge
      }
      put(x, y, c);
    }
  }
  return px;
}
const mix2 = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];

export async function fish(name) {
  const P = [], F = [], T = []; let n = 0;
  for (const part of PARTS) {
    for (let j = 0; j < part.rows; j++) for (let i = 0; i < WIDE; i++) { P.push(...part.at(i, j)); T.push([i / (WIDE - 1), V(part, j)]); }
    for (let j = 0; j < part.rows - 1; j++) for (let i = 0; i < WIDE - 1; i++) { const q = n + j * WIDE + i; F.push(q, q + 1, q + WIDE + 1, q + WIDE); }
    n += part.rows * WIDE;
  }
  const me = D.meshes.new(name), ob = D.objects.new(name, me), uv = new Float32Array(F.length * 2); F.forEach((v, i) => { uv[i * 2] = T[v][0]; uv[i * 2 + 1] = T[v][1]; });
  await bulk.mesh_upload({ object: name, positions: new Float32Array(P), face_vertices: new Int32Array(F), face_sizes: new Int32Array(F.length / 4).fill(4), uvs: uv }); ob.data.shade_smooth();
  const im = D.images.new('skin', { width: SKIN.w, height: SKIN.h, float_buffer: true }), px = skin(); im.colorspace_settings.name = 'Linear Rec.709'; im.pixels.foreach_set(px); im.update(); im.pack(); // row 0 at the bottom, as v = 0 is
  ob.data.materials.append(material('char', k => { const t = k.node('ShaderNodeTexImage'); t.image = im; k.link(t.outputs.get('Color'), k.b.inputs.get('Base Color')); k.set('Roughness', 0.30); k.set('Coat Weight', 0.5); k.set('Coat Roughness', 0.15); }));
  return ob;
}

// The normal of a part at (i, j) from its own formula, not its neighbours in the net: smooth, and right at the nose too.
const normalAt = (part, i, j) => {
  const h = 0.02, R = part.rows, wrap = part.name === 'body', e = part.at(Math.min(WIDE - 1, i + h), j), w = part.at(Math.max(0, i - h), j),
    s = part.at(i, wrap ? j + h : Math.min(R - 1, j + h)), t = part.at(i, wrap ? j - h : Math.max(0, j - h)), q = part.at(i, j);
  const d = [0, 1, 2].map(k => e[k] - w[k]), f = [0, 1, 2].map(k => s[k] - t[k]), c = [d[1] * f[2] - d[2] * f[1], d[2] * f[0] - d[0] * f[2], d[0] * f[1] - d[1] * f[0]], l = Math.hypot(...c);
  if (!(l > 1e-12)) return [1, 0, 0]; // the very tip of the nose
  let m = c.map(x => x / l);
  if (wrap) { const ref = [q[0] + 0.02, 0, 0]; if (m[0] * (q[0] - ref[0]) + m[1] * q[1] + m[2] * q[2] < 0) m = m.map(x => -x); } // outward
  return m;
};

// The fish as numbers: each part's rows, closed by a row drawn to a point at
// either end, so one unbroken net draws all the parts. Four pictures one under
// another: position (high bytes), position (low), normal, and where in the skin.
export function fish_maps() {
  const rows = []; // [points, normals, v]
  for (const part of PARTS) {
    const p = [], nn = [], R = part.rows;
    for (let j = 0; j < R; j++) { p.push(Array.from({ length: WIDE }, (_, i) => part.at(i, j))); nn.push(Array.from({ length: WIDE }, (_, i) => normalAt(part, i, j))); }
    const kind = part.name === 'body' ? 0 : 1;
    rows.push([p[0].map(() => p[0][0]), nn[0], V(part, 0), kind]); for (let j = 0; j < R; j++) rows.push([p[j], nn[j], V(part, j), kind]); rows.push([p[R - 1].map(() => p[R - 1][0]), nn[R - 1], V(part, R - 1), kind]);
  }
  const R = rows.length, out = new Uint8Array(WIDE * R * 4 * 4).fill(255), put = (q, r, i, c) => { const o = ((q * R + r) * WIDE + i) * 4; out[o] = c[0]; out[o + 1] = c[1]; out[o + 2] = c[2]; };
  rows.forEach(([p, n, v, kind], r) => { for (let i = 0; i < WIDE; i++) {
    const c = p[i].map((x, k) => Math.round(Math.min(1, Math.max(0, k === 0 ? x + 0.5 : x * 2 + 0.5)) * 65535)); put(0, r, i, c.map(x => x >> 8)); put(1, r, i, c.map(x => x & 255)); put(2, r, i, n[i].map(x => Math.round((x * 0.5 + 0.5) * 255)));
    const w = Math.round(v * 65535); put(3, r, i, [w >> 8, w & 255, kind * 255]);
  } });
  return { wide: WIDE, rows: R, bytes: out };
}
