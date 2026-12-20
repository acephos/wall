// Firs under snow, bare birches in frost, and dry grass, each one unit tall.
import bpy from 'bpy';
import { dice, noise, step, Pile, material, swaying } from './kit.js';

export function materials() {
  const by = (k, when, h, dark, light) => { // no two trees quite the same green
    const hsv = k.node('ShaderNodeHueSaturation'), v = k.node('ShaderNodeMapRange'); hsv.inputs.get('Color').default_value = h; k.link(when, v.inputs[0]); v.inputs[3].default_value = dark; v.inputs[4].default_value = light; k.link(v.outputs[0], hsv.inputs.get('Value')); return hsv.outputs[0];
  };
  return {
    needles: material('needles', k => { const w = swaying(k); k.link(by(k, w, [0.024, 0.052, 0.036, 1], 0.65, 1.5), k.b.inputs.get('Base Color')); k.set('Roughness', 0.62); k.set('Specular IOR Level', 0.35); }),
    bark: material('bark', k => {
      swaying(k); const t = k.node('ShaderNodeTexNoise'), c = k.node('ShaderNodeTexCoord'), m = k.node('ShaderNodeMapping'), r = k.node('ShaderNodeValToRGB');
      m.inputs.get('Scale').default_value = [60, 60, 9]; k.link(c.outputs.get('Object'), m.inputs[0]); k.link(m.outputs[0], t.inputs.get('Vector'));
      r.color_ramp.elements[0].position = 0.35; r.color_ramp.elements[0].color = [0.030, 0.023, 0.019, 1]; r.color_ramp.elements[1].position = 0.7; r.color_ramp.elements[1].color = [0.115, 0.092, 0.076, 1];
      k.link(t.outputs[0], r.inputs[0]); k.link(r.outputs[0], k.b.inputs.get('Base Color')); k.set('Roughness', 0.9);
    }),
    snow: material('snow', k => { swaying(k); k.set('Base Color', [0.74, 0.79, 0.86, 1]); k.set('Roughness', 0.55); k.set('Specular IOR Level', 0.3); }),
    white: material('birch', k => {
      swaying(k); const t = k.node('ShaderNodeTexNoise'), c = k.node('ShaderNodeTexCoord'), m = k.node('ShaderNodeMapping'), r = k.node('ShaderNodeValToRGB');
      m.inputs.get('Scale').default_value = [14, 14, 70]; k.link(c.outputs.get('Object'), m.inputs[0]); k.link(m.outputs[0], t.inputs.get('Vector'));
      r.color_ramp.elements[0].position = 0.36; r.color_ramp.elements[0].color = [0.05, 0.045, 0.04, 1]; r.color_ramp.elements[1].position = 0.46; r.color_ramp.elements[1].color = [0.50, 0.48, 0.45, 1];
      k.link(t.outputs[0], r.inputs[0]); k.link(r.outputs[0], k.b.inputs.get('Base Color')); k.set('Roughness', 0.7);
    }),
    frost: material('frost', k => { swaying(k); k.set('Base Color', [0.42, 0.44, 0.49, 1]); k.set('Roughness', 0.6); }),
    straw: material('straw', k => { const w = swaying(k); k.link(by(k, w, [0.26, 0.19, 0.105, 1], 0.6, 1.4), k.b.inputs.get('Base Color')); k.set('Roughness', 0.7); }),
  };
}

// A tube through points [x, y, z, radius]
function tube(P, pts, sides, m) {
  let last = null;
  for (let i = 0; i < pts.length; i++) {
    const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)], c = pts[i];
    let dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2]; const l = Math.hypot(dx, dy, dz) || 1; dx /= l; dy /= l; dz /= l;
    let ux, uy, uz; if (Math.abs(dz) > 0.9) { ux = 1; uy = 0; uz = -dx / (dz || 1); } else { ux = -dy; uy = dx; uz = 0; } const ul = Math.hypot(ux, uy, uz); ux /= ul; uy /= ul; uz /= ul;
    const vx = dy * uz - dz * uy, vy = dz * ux - dx * uz, vz = dx * uy - dy * ux, ring = [];
    for (let k = 0; k < sides; k++) { const t = k * 2 * Math.PI / sides, s = Math.sin(t) * c[3], q = Math.cos(t) * c[3]; ring.push(P.v(c[0] + ux * q + vx * s, c[1] + uy * q + vy * s, c[2] + uz * q + vz * s)); }
    if (last) for (let k = 0; k < sides; k++) P.quad(last[k], last[(k + 1) % sides], ring[(k + 1) % sides], ring[k], m);
    last = ring;
  }
}

// One fir. Whorls of boughs; on each bough flat sprays of twigs, and on those more;
// snow lies on top in pads as wide as what carries it, broken where it has slid off.
// fine: 1 for the trees in front, less for the woods behind.
export async function fir(name, seed, fine, load, mats) {
  const r = dice(seed), P = new Pile(Math.round(260000 * fine + 60000)), bx = (r() - 0.5) * 0.03, by = (r() - 0.5) * 0.03;
  const at = z => [bx * Math.sin(z * 2.4), by * Math.sin(z * 2.1 + 0.4)], trunk = [];
  for (let i = 0; i <= 14; i++) { const z = i / 14, [x, y] = at(z); trunk.push([x, y, z - 0.01, 0.0135 * Math.pow(1 - z, 0.8) + 0.0012]); }
  tube(P, trunk, 8, 1);
  const wide = 0.165 + 0.045 * r(), lop = r() * 6.28, bare = 0.03 + 0.05 * r();
  // a twig: needles all round it, so a strip that lies and one that stands
  const twig = (x, y, z, dx, dy, dz, w) => {
    const l = Math.hypot(dx, dy) || 1e-6, sx = -dy / l * w, sy = dx / l * w, ex = x + dx, ey = y + dy, ez = z + dz, mx = x + dx * 0.45, my = y + dy * 0.45, mz = z + dz * 0.40;
    const a = P.v(x - sx * 0.5, y - sy * 0.5, z), b = P.v(x + sx * 0.5, y + sy * 0.5, z), c = P.v(mx + sx, my + sy, mz - w * 0.3), d = P.v(mx - sx, my - sy, mz - w * 0.3), e = P.v(ex, ey, ez);
    P.quad(a, b, c, d, 0); P.tri(d, c, e, 0);
    const u = P.v(mx, my, mz + w * 0.55), v = P.v(mx, my, mz - w * 1.15), s = P.v(x, y, z); P.tri(s, v, e, 0); P.tri(s, e, u, 0);
  };
  let z = bare;
  while (z < 0.988) {
    const full = Math.pow(1 - z, 0.92) * wide * 1.12 + 0.0045, n = 4 + Math.floor(r() * 3.2), turn = r() * 6.28;
    for (let b = 0; b < n; b++) {
      if (r() < 0.06) continue;
      const a = turn + (b + 0.5 * (r() - 0.5)) * 2 * Math.PI / n, ca = Math.cos(a), sa = Math.sin(a), [ox, oy] = at(z);
      let L = full * (0.62 + 0.48 * r()) * (1 + 0.14 * Math.cos(a - lop)); if (z < 0.16) L *= 0.45 + 3.4 * z;
      const z0 = z + (r() - 0.5) * 0.012, rise = 0.75 * step(0.62, 1, z) - 0.10, sag = (0.62 - 0.42 * z) * (0.8 + 0.5 * r()) * (0.75 + 0.45 * load), tip = 0.22 + 0.12 * r(), curl = (r() - 0.5) * 0.35;
      const k = Math.max(4, Math.round(L / (0.0068 / Math.sqrt(fine)))), bough = [];
      const where = s => { const q = L * s, side = curl * s * s * L; return [ox + ca * q - sa * side, oy + sa * q + ca * side, z0 + L * (rise * s - sag * s * s * 1.15 + tip * s * s * s)]; };
      for (let i = 0; i <= k; i++) { const s = i / k, p = where(s); bough.push([p[0], p[1], p[2], 0.0026 * (L / 0.18) * (1 - s * 0.9) + 0.0004]); }
      if (fine > 0.3) tube(P, bough, 3, 1);
      const out = [], phase = r() * 50;
      for (let i = 1; i <= k; i++) {
        const s = i / k, [x, y, zz] = bough[i], spread = L * (0.50 * Math.pow(1 - s, 0.75) + 0.07) * step(0, 0.16, s); out.push(spread);
        for (const side of [-1, 1]) {
          const l = spread * (0.72 + 0.5 * r()), lean = 0.62 + 0.25 * r(), dx = ca * lean - sa * side * (1 - 0.25 * lean), dy = sa * lean + ca * side * (1 - 0.25 * lean), dl = Math.hypot(dx, dy), hang = -(0.20 + 0.32 * r() + 0.25 * load), w = 0.0030 + 0.0012 * r();
          const ux = dx / dl * l, uy = dy / dl * l, uz = hang * l; twig(x, y, zz, ux, uy, uz, w);
          if (l > 0.018 && fine > 0.3) for (let q = 0.28; q < 0.95; q += 0.0072 / l / Math.sqrt(fine)) for (const o of [-1, 1]) {
            const m = l * 0.46 * (1 - q * 0.75) * (0.7 + 0.6 * r()), vx = dx / dl * 0.72 - dy / dl * o * 0.7, vy = dy / dl * 0.72 + dx / dl * o * 0.7;
            twig(x + ux * q, y + uy * q, zz + uz * q * (0.7 + 0.3 * q), vx * m, vy * m, -m * (0.35 + 0.35 * r()), 0.0027);
          }
        }
        if (i === k) twig(x, y, zz, ca * 0.014, sa * 0.014, 0.002, 0.0030);
      }
      // the snow on it
      if (r() < 0.25 + 0.75 * load) {
        const m = Math.max(6, Math.round(k * 1.3)), rows = fine > 0.3 ? 9 : 5; let last = null;
        for (let i = 0; i <= m; i++) {
          const s = 0.14 + 0.86 * i / m, p = where(s), gone = noise(s * 8 + phase, phase, seed) < 0.60 - 0.34 * load;
          const sp = L * (0.50 * Math.pow(1 - s, 0.75) + 0.07) * 0.66 * (0.35 + 1.1 * noise(s * 13 + phase, 3.3, seed)) * Math.sqrt(Math.max(0, Math.min(1, (1.02 - s) * 7))), h = (0.0050 + 0.0075 * load) * (0.5 + 0.9 * noise(s * 7 + phase, 9.1, seed)) * Math.min(1, (1.03 - s) * 6);
          if (gone) { last = null; continue; }
          const ring = [];
          for (let j = 0; j < rows; j++) {
            const t = j / (rows - 1) * 2 - 1, edge = t * sp * (0.6 + 0.8 * noise(s * 24 + phase, t * 3 + 5, seed + 1)), dome = Math.sqrt(Math.max(0, 1 - t * t * 0.98));
            ring.push(P.v(p[0] - sa * edge + ca * Math.abs(edge) * 0.55, p[1] + ca * edge + sa * Math.abs(edge) * 0.55, p[2] - Math.abs(edge) * (0.30 + 0.22 * load) + h * dome * (0.8 + 0.5 * noise(s * 22 + phase, t * 3, seed + 2)) - 0.0010));
          }
          if (last) for (let j = 0; j < rows - 1; j++) P.quad(last[j], last[j + 1], ring[j + 1], ring[j], 2);
          last = ring;
        }
      }
    }
    z += (0.021 + 0.011 * r()) * (1.05 - 0.45 * z) / (0.6 + 0.4 * Math.sqrt(fine));
  }
  const ob = await P.into(name, [mats.needles, mats.bark, mats.snow], true); return ob;
}

// A birch without its leaves, rime on the ends of it
export async function birch(name, seed, mats) {
  const r = dice(seed), P = new Pile(90000);
  const grow = (x, y, z, ax, ay, az, len, rad, deep) => {
    const n = deep === 0 ? 14 : deep === 1 ? 8 : 5, pts = []; let dx = ax, dy = ay, dz = az;
    for (let i = 0; i <= n; i++) {
      const s = i / n; pts.push([x, y, z, rad * (1 - 0.85 * s) + 0.0005]);
      if (deep < 4 && s > (deep ? 0.18 : 0.26) && i < n) for (let b = deep === 0 ? 2 : 1 + (r() < 0.5 ? 1 : 0); b > 0; b--) {
        const a = r() * 6.28, o = 0.55 + 0.35 * r(); let ux = dx * (1 - o * 0.5) + Math.cos(a) * o, uy = dy * (1 - o * 0.5) + Math.sin(a) * o, uz = dz * (1 - o * 0.3) + 0.12; const l = Math.hypot(ux, uy, uz);
        grow(x, y, z, ux / l, uy / l, uz / l, len * (deep === 0 ? 0.40 - 0.20 * s : 0.52) * (0.7 + 0.5 * r()), rad * (1 - 0.8 * s) * 0.5, deep + 1);
      }
      const q = len / n; x += dx * q; y += dy * q; z += dz * q;
      dx += (r() - 0.5) * (deep ? 0.35 : 0.12); dy += (r() - 0.5) * (deep ? 0.35 : 0.12); dz -= deep > 1 ? 0.10 * s : 0; const l = Math.hypot(dx, dy, dz); dx /= l; dy /= l; dz /= l;
    }
    tube(P, pts, deep === 0 ? 8 : deep < 3 ? 4 : 3, deep < 2 ? 0 : 1);
  };
  grow(0, 0, -0.01, 0.06 * (r() - 0.5), 0.06 * (r() - 0.5), 1, 0.98, 0.0115, 0);
  return await P.into(name, [mats.white, mats.frost], true);
}

export async function grass(name, seed, mats) { // a tuft bent by the snow
  const r = dice(seed), P = new Pile(3000);
  for (let i = 0; i < 70; i++) {
    const a = r() * 6.28, q = r() * 0.22, l = 0.55 + 0.45 * r(), out = 0.15 + 0.55 * r(), w = 0.012; let last = null;
    for (let k = 0; k <= 5; k++) { const s = k / 5, d = q + out * l * s * s, x = Math.cos(a) * d, y = Math.sin(a) * d, z = l * (s - 0.35 * out * s * s * s), u = w * (1 - s * 0.9), v = [P.v(x - u, y, z), P.v(x + u, y, z)]; if (last) P.quad(last[0], last[1], v[1], v[0], k > 4 ? 1 : 0); last = v; }
  }
  return await P.into(name, [mats.straw, mats.snow], false);
}
