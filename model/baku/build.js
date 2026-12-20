// Takes the bare land (scene.py's ground.blend) and makes a place of it: plants
// the woods, hangs ice beside the fall and lays floes before the shores.
import { fir, birch, grass, materials } from './plants.js';
import { dice, noise, step, Pile, material } from './kit.js';
const dir = params.work + '/' + params.run, t0 = Date.now(), told = {};
await ba.session.open({ path: dir + '/ground.blend' });
const S = C.scene, m = materials(), EYE = 6, F = 2146, CX = 1647, HY = 880;

const ice = material('ice', k => {
  const t = k.node('ShaderNodeTexNoise'), g = k.node('ShaderNodeNewGeometry'), mp = k.node('ShaderNodeMapping'), b = k.node('ShaderNodeBump'), r = k.node('ShaderNodeValToRGB');
  mp.inputs.get('Scale').default_value = [1.6, 1.6, 0.22]; k.link(g.outputs.get('Position'), mp.inputs[0]); k.link(mp.outputs[0], t.inputs.get('Vector')); t.inputs.get('Detail').default_value = 5;
  b.inputs.get('Strength').default_value = 0.5; b.inputs.get('Distance').default_value = 0.25; k.link(t.outputs[0], b.inputs.get('Height')); k.link(b.outputs[0], k.b.inputs.get('Normal'));
  r.color_ramp.elements[0].position = 0.3; r.color_ramp.elements[0].color = [0.10, 0.145, 0.17, 1]; r.color_ramp.elements[1].position = 0.75; r.color_ramp.elements[1].color = [0.36, 0.43, 0.48, 1]; k.link(t.outputs[0], r.inputs[0]); k.link(r.outputs[0], k.b.inputs.get('Base Color'));
  k.set('Roughness', 0.16); k.set('Specular IOR Level', 0.6);
});

// ---- frozen curtains where the spray reaches the rock
{
  const r = dice(50), P = new Pile(60000), dg = C.evaluated_depsgraph_get(); let hung = 0;
  const hit = (sx, sy) => { const [ok, at] = S.ray_cast(dg, [0, 0, EYE], Vector([(sx - CX) / F, 1, (HY - sy) / F]).normalized()); return ok && at[1] > 200 ? [at[0], at[1], at[2]] : null; };
  for (let i = 0; i < 230; i++) {
    const low = r() < 0.4, side = r(), sx0 = low ? (side < 0.5 ? 236 - 46 * r() * r() : side < 0.9 ? 398 + 60 * r() * r() : 236 + 170 * r()) : (side < 0.42 ? 250 - 50 * r() * r() : side < 0.85 ? 385 + 75 * r() * r() : 255 + 140 * r());
    const from = low ? 612 + 110 * r() : 322 + 190 * r() * r(), end = low ? 812 : 598, long = (low ? 20 : 24) + (low ? 85 : 130) * Math.pow(r(), 2.6), strands = 3 + Math.floor(r() * 5);
    for (let q = 0; q < strands; q++) {
      const sx = sx0 + (r() - 0.5) * 13, sy = from + (r() - 0.5) * 8, len = Math.min(long * (0.45 + 0.75 * r()), end - sy), n = 7, thick = 0.10 + 0.26 * r() * r() + 0.06 * r(), pts = []; if (len < 10) continue;
      let near = 1e9; for (let k = 0; k <= n; k++) { const h = hit(sx, sy + len * k / n); if (!h) break; near = Math.min(near, h[1]); pts.push([(sx - CX) / F * near, near - 0.15, EYE + (HY - sy - len * k / n) / F * near, thick * (1 - Math.pow(k / n, 1.1)) * (0.75 + 0.5 * noise(k * 0.9, i + q * 0.3, 3)) + 0.03]); }
      if (pts.length < 4) continue; let last = null; hung++;
      for (const p of pts) { const ring = []; for (let j = 0; j < 7; j++) { const a = j * 2 * Math.PI / 7, w = p[3] * (0.8 + 0.4 * noise(j * 1.7, i, 4)); ring.push(P.v(p[0] + Math.cos(a) * w * 1.3, p[1] + Math.sin(a) * w, p[2])); } if (last) for (let j = 0; j < 7; j++) P.quad(last[j], last[(j + 1) % 7], ring[(j + 1) % 7], ring[j], 0); last = ring; }
    }
  }
  const o = await P.into('icicles', [ice], true); S.collection.objects.link(o); told.icicles = hung;
}
// ---- floes
{
  const r = dice(61), P = new Pile(20000), spots = [];
  const lay = (x, y, R) => { if (spots.some(s => Math.hypot(s[0] - x, (s[1] - y)) < (s[2] + R) * 0.95)) return; spots.push([x, y, R]);
    const n = 7 + Math.floor(r() * 4), turn = r() * 6, id = spots.length, rim = [], foot = [], in1 = [], in2 = [];
    const c = P.v(x, y, 0.11 + 0.03 * R);
    for (let i = 0; i < n; i++) { const a = turn + i * 2 * Math.PI / n, w = R * (0.55 + 0.75 * noise(i * 1.15, id * 3.7, 9)), ca = Math.cos(a), sa = Math.sin(a); foot.push(P.v(x + ca * w * 1.03, y + sa * w * 1.03, -0.03)); rim.push(P.v(x + ca * w, y + sa * w, 0.055)); in1.push(P.v(x + ca * w * 0.93, y + sa * w * 0.93, 0.080 + 0.02 * noise(i, id, 2))); in2.push(P.v(x + ca * w * 0.6, y + sa * w * 0.6, 0.10 + 0.03 * R * noise(i * 1.3, id, 5))); }
    for (let i = 0; i < n; i++) { const j = (i + 1) % n; P.quad(foot[i], foot[j], rim[j], rim[i], 0); P.quad(rim[i], rim[j], in1[j], in1[i], 1); P.quad(in1[i], in1[j], in2[j], in2[i], 1); P.tri(in2[i], in2[j], c, 1); } };
  const at = (sx, y, R) => lay((sx - CX) / F * y, y, R);
  for (let i = 0; i < 52; i++) { const y = 64 + 34 * r(); at(2190 + 430 * Math.pow(r(), 0.7) + (95 - y) * 4, y, 0.22 + 1.5 * Math.pow(r(), 2.6)); } // before the stand of firs
  for (let i = 0; i < 30; i++) { const a = r() * 6.28, d = 9.5 + 5 * r() * r(); lay(-23.6 + Math.cos(a) * d, 95 + Math.sin(a) * d * 0.62, 0.2 + 0.9 * r() * r()); } // about the islet
  for (let i = 0; i < 9; i++) at(1400 + 900 * r(), 120 + 160 * r(), 0.8 + 2.6 * r() * r()); // and adrift
  const o = await P.into('floes', [ice, m.snow], false); S.collection.objects.link(o); told.floes = spots.length;
}

// ---- what grows
const kinds = async (name, make) => { const c = D.collections.new(name); for (const o of await make()) c.objects.link(o); return c; };
const many = async (n, f) => { const a = []; for (let i = 0; i < n; i++) a.push(await f(i)); return a; };
const laden = await kinds('firs near', () => many(7, i => fir('fir-a' + i, 100 + i, 1, [0.75, 0.45, 0.9, 0.6, 1, 0.55, 0.8][i], m)));
const mid = await kinds('firs mid', () => many(6, i => fir('fir-b' + i, 140 + i, 0.32, [0.8, 0.5, 0.95, 0.65, 0.4, 0.85][i], m)));
const back = await kinds('firs far', () => many(6, i => fir('fir-c' + i, 170 + i, 0.07, [0.55, 0.35, 0.75, 0.5, 0.25, 0.6][i], m)));
const bare = await kinds('birches', () => many(4, i => birch('birch' + i, 200 + i, m))), dry = await kinds('tufts of grass', () => many(5, i => grass('tuft' + i, 220 + i, m)));
told.faces = [laden, mid, back, bare].map(c => Array.from(c.objects).reduce((s, o) => s + o.data.polygons.length, 0));

function plant(where, collection) {
  const ob = D.objects.get(where); if (!ob) throw new Error('no place ' + where);
  const g = D.node_groups.new('plant ' + where, 'GeometryNodeTree'); g.interface.new_socket({ name: 'Geometry', in_out: 'INPUT', socket_type: 'NodeSocketGeometry' }); g.interface.new_socket({ name: 'Geometry', in_out: 'OUTPUT', socket_type: 'NodeSocketGeometry' });
  const n = t => g.nodes.new(t), link = (a, b) => g.links.new(a, b), value = (name, type) => { const a = n('GeometryNodeInputNamedAttribute'); a.data_type = type; a.inputs.get('Name').default_value = name; return a.outputs.get('Attribute'); };
  const i = n('NodeGroupInput'), o = n('NodeGroupOutput'), put = n('GeometryNodeInstanceOnPoints'), info = n('GeometryNodeCollectionInfo'), turn = n('ShaderNodeCombineXYZ');
  info.inputs.get('Collection').default_value = collection; info.inputs.get('Separate Children').default_value = true; info.inputs.get('Reset Children').default_value = true;
  link(i.outputs[0], put.inputs.get('Points')); link(info.outputs[0], put.inputs.get('Instance')); put.inputs.get('Pick Instance').default_value = true; link(value('which', 'INT'), put.inputs.get('Instance Index'));
  link(value('leanx', 'FLOAT'), turn.inputs[0]); link(value('leany', 'FLOAT'), turn.inputs[1]); link(value('turn', 'FLOAT'), turn.inputs[2]); link(turn.outputs[0], put.inputs.get('Rotation')); link(value('size', 'FLOAT'), put.inputs.get('Scale'));
  link(put.outputs[0], o.inputs[0]); const mod = ob.modifiers.new('plant', 'NODES'); mod.node_group = g; told[where] = ob.data.vertices.length;
}
plant('woods', mid); plant('foot', mid); plant('stand', laden); plant('islet', laden); plant('far', back); plant('birches', bare); plant('tufts', dry);
await ba.session.save({ path: dir + '/valley.blend' });
told.ms = Date.now() - t0; return told;
