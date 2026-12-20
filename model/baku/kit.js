// What every model here is made with: dice, a pile of triangles, materials.
import bpy from 'bpy';
const D = bpy.data;
export function dice(seed) { let s = seed >>> 0; return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
export function hash(i, j, k) { let h = (Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(k, 1274126177)) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; }
export function noise(x, y, k) { // 0..1
  const i = Math.floor(x), j = Math.floor(y); let f = x - i, g = y - j; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g);
  const a = hash(i, j, k), b = hash(i + 1, j, k), c = hash(i, j + 1, k), d = hash(i + 1, j + 1, k);
  return a + (b - a) * f + (c + (d - c) * f - a - (b - a) * f) * g;
}
export const step = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
// Triangles and quads, kept in flat arrays that grow
export class Pile {
  constructor(n) { this.p = new Float32Array(n * 3); this.n = 0; this.f = new Int32Array(n * 6); this.nf = 0; this.s = new Int32Array(n * 2); this.m = new Int32Array(n * 2); this.k = 0; }
  more(a) { const b = new a.constructor(a.length * 2); b.set(a); return b; }
  v(x, y, z) { const i = this.n * 3; if (i + 3 > this.p.length) this.p = this.more(this.p); const p = this.p; p[i] = x; p[i + 1] = y; p[i + 2] = z; return this.n++; }
  room() { if (this.nf + 4 > this.f.length) this.f = this.more(this.f); if (this.k + 1 > this.s.length) { this.s = this.more(this.s); this.m = this.more(this.m); } }
  tri(a, b, c, m) { this.room(); const f = this.f, i = this.nf; f[i] = a; f[i + 1] = b; f[i + 2] = c; this.nf = i + 3; this.s[this.k] = 3; this.m[this.k++] = m; }
  quad(a, b, c, d, m) { this.room(); const f = this.f, i = this.nf; f[i] = a; f[i + 1] = b; f[i + 2] = c; f[i + 3] = d; this.nf = i + 4; this.s[this.k] = 4; this.m[this.k++] = m; }
  async into(name, mats, smooth) {
    const me = D.meshes.new(name), ob = D.objects.new(name, me);
    for (const m of mats) me.materials.append(m);
    await bulk.mesh_upload({ object: name, positions: this.p.slice(0, this.n * 3), face_vertices: this.f.slice(0, this.nf), face_sizes: this.s.slice(0, this.k), material_indices: this.m.slice(0, this.k) });
    if (smooth) ob.data.shade_smooth();
    return ob;
  }
}
export function material(name, build) {
  const m = D.materials.get(name) || D.materials.new(name); m.use_nodes = true; const nt = m.node_tree; nt.nodes.clear();
  const node = (type, set) => { const n = nt.nodes.new(type); for (const k in set || {}) n[k] = set[k]; return n; };
  const link = (a, b) => nt.links.new(a, b);
  const out = node('ShaderNodeOutputMaterial'), b = node('ShaderNodeBsdfPrincipled'); link(b.outputs.get('BSDF'), out.inputs.get('Surface'));
  build({ nt, node, link, b, set: (k, v) => { b.inputs.get(k).default_value = v; } });
  return m;
}
// How a plant may sway, written beside the picture: more toward its top, as much
// as the place it stands at says ("sway"), in its own time ("phase").
export function swaying({ node, link }) {
  const co = node('ShaderNodeTexCoord'), xyz = node('ShaderNodeSeparateXYZ'), pw = node('ShaderNodeMath', { operation: 'POWER' }), mul = node('ShaderNodeMath', { operation: 'MULTIPLY' });
  const how = node('ShaderNodeAttribute', { attribute_type: 'INSTANCER', attribute_name: 'sway' }), when = node('ShaderNodeAttribute', { attribute_type: 'INSTANCER', attribute_name: 'phase' });
  link(co.outputs.get('Object'), xyz.inputs[0]); link(xyz.outputs.get('Z'), pw.inputs[0]); pw.inputs[1].default_value = 1.6; link(pw.outputs[0], mul.inputs[0]); link(how.outputs.get('Fac'), mul.inputs[1]);
  for (const [name, from] of [['sway', mul.outputs[0]], ['phase', when.outputs.get('Fac')]]) { const o = node('ShaderNodeOutputAOV', { aov_name: name }); link(from, o.inputs.get('Value')); }
  return when.outputs.get('Fac');
}
