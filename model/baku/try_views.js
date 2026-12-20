// Renders the char in several views: params.views = list of names (side, top, 34, head, tail, small)
import { fish, fish_maps, skin } from './fish.js';
await ba.session.reset({ width: 1500, height: 700, fps: 24 });
const S = C.scene, o = await fish('char'); S.collection.objects.link(o);
const l = D.lights.new('key', 'SUN'); l.energy = 3.2; l.angle = 0.1; const lo = D.objects.new('key', l); S.collection.objects.link(lo); lo.rotation_euler = Vector([0.3, 0.5, -0.8]).to_track_quat('-Z', 'Y').to_euler();
const l2 = D.lights.new('fill', 'SUN'); l2.energy = 0.8; l2.angle = 0.4; const lo2 = D.objects.new('fill', l2); S.collection.objects.link(lo2); lo2.rotation_euler = Vector([-0.6, -0.4, -0.5]).to_track_quat('-Z', 'Y').to_euler();
const w = D.worlds.new('w'); S.world = w; w.use_nodes = true; const bg = w.node_tree.nodes.get('Background'); bg.inputs[0].default_value = [0.10, 0.16, 0.18, 1]; bg.inputs[1].default_value = 1;
const c = D.cameras.new('cam'), co = D.objects.new('cam', c); S.collection.objects.link(co); S.camera = co; c.lens = 85;
S.render.engine = 'CYCLES'; S.cycles.device = 'GPU'; S.cycles.samples = 96; S.cycles.use_denoising = true;
const look = (loc, tgt) => { co.location = loc; co.rotation_euler = Vector([tgt[0] - loc[0], tgt[1] - loc[1], tgt[2] - loc[2]]).to_track_quat('-Z', 'Y').to_euler(); };
const V = { side: [[0, -3.4, 0.02], [0, 0, 0.0], 1500, 700], top: [[0, 0, 3.4], [0, 0, 0], 1500, 700], '34': [[0.7, -2.9, 1.9], [0, 0, 0.0], 1500, 800], head: [[0.45, -1.2, 0.15], [0.33, 0, 0], 1400, 900], tailv: [[-0.45, -1.2, 0.2], [-0.38, 0, 0], 1400, 900], tiny: [[0.2, -3.4, 4.9], [0, 0, 0], 640, 340], tiny2: [[0, 0, 6.0], [0, 0, 0], 640, 340], mid: [[-0.02, -1.5, -0.1], [-0.02, 0, -0.05], 1400, 800], headtop: [[0.35, 0, 1.2], [0.33, 0, 0], 1400, 900], small: [[0, -3.4, 0.9], [0, 0, 0], 1500, 700] };
const out = [];
for (const name of params.views || ['side']) {
  const [loc, tgt, W, H] = V[name]; S.render.resolution_x = W; S.render.resolution_y = H; look(loc, tgt);
  if (name === 'small') { co.location = [0, -3.4 * 4, 1.5 * 4]; c.lens = 85; S.render.resolution_x = 1400; S.render.resolution_y = 700; look(co.location, [0, 0, 0]); }
  const a = await ba.render.frame({ path: params.out + '/v-' + name + '.png', attach: 'none' }); out.push(name + ':' + Math.round(a.elapsed_ms));
}
const m = fish_maps(); if (params.bins) { fs.write_bytes('t/out/shape.bin', m.bytes); const px = skin(); fs.write_bytes('t/out/skin.bin', new Uint8Array(px.map(v => Math.round(255 * Math.sqrt(v))))); }
return { rows: m.rows, out };
