// Renders valley.blend as one camera sees it over both monitors, once for each
// light, with what the wall needs beside the picture: color, distance, sway.
const { work, run, scale, samples, regions, views, quick } = params, dir = work + '/' + run;
const BOX = { tall: [0, 0, 1080, 1060, 1], wide: [1134, 299, 2160, 901, 2560 / 2160] }, F = 2146, CX = 1647, HY = 880, EYE = 6;
if (!D.objects.get('land-tall') || !D.objects.get('icicles')) await ba.session.open({ path: dir + '/valley.blend' });
const S = C.scene, cam = S.camera, out = [];
// Depth of field, as a real lens would give it: sharp at the fall (about 250 m), the near shore and the far
// ridges a few pixels soft. An f-number this small only makes sense for a camera this wide: see README.
if (params.dof) { cam.data.dof.use_dof = true; cam.data.dof.focus_distance = params.dof.focus || 250; cam.data.dof.aperture_fstop = params.dof.fstop || 0.22; cam.data.dof.aperture_blades = 0; }
S.render.engine = 'CYCLES'; S.cycles.device = 'GPU'; S.cycles.samples = samples; S.cycles.use_denoising = true;
const im = S.render.image_settings; im.media_type = 'IMAGE'; im.file_format = 'OPEN_EXR'; im.color_mode = 'RGBA'; im.color_depth = '32';
async function shot(name) { const r = await ba.render.frame({ path: `${dir}/${name}.exr`, attach: 'none' }); out.push([name, r.device, r.elapsed_ms, ...(r.warnings || [])]); }
function passes(what) {
  const t = D.node_groups.new(what, 'CompositorNodeTree'); t.interface.new_socket({ name: 'Image', in_out: 'OUTPUT', socket_type: 'NodeSocketColor' });
  const rl = t.nodes.new('CompositorNodeRLayers'), o = t.nodes.new('NodeGroupOutput'), l = (a, b) => t.links.new(a, b);
  if (what === 'color') l(rl.outputs.get('Diffuse Color'), o.inputs[0]);
  else { const c = t.nodes.new('CompositorNodeCombineColor'); l(rl.outputs.get('Depth'), c.inputs[0]); l(rl.outputs.get('sway'), c.inputs[1]); l(rl.outputs.get('phase'), c.inputs[2]); l(c.outputs[0], o.inputs[0]); }
  return t;
}
const lights = { moon: 0.065, left: 0, right: 0 }, air = S.world.node_tree.nodes.get('Background');
for (const region of regions) for (const view of views) {
  const [x0, y0, w, h, k] = BOX[region], yb = view === 'main' ? h : HY - y0 + 12, q = scale * k * (view === 'main' ? 1 : 0.5);
  for (const r of ['tall', 'wide']) { const o = D.objects.get('land-' + r); if (o) o.hide_render = r !== region; }
  cam.location = [0, 0, view === 'main' ? EYE : -EYE]; cam.data.lens = F * 36 / w; cam.data.shift_x = (x0 + w / 2 - CX) / w; cam.data.shift_y = (HY - (y0 + yb / 2)) / w;
  S.render.resolution_x = Math.round(w * q); S.render.resolution_y = Math.round(yb * q); S.render.resolution_percentage = 100;
  for (const name in lights) {
    for (const o in lights) D.objects.get(o).hide_render = o !== name;
    air.inputs[1].default_value = lights[name];
    S.compositing_node_group = null; await shot(`${region}_${view}_${name}`);
  }
  // Baku writes one picture at a time, so what else is known of each place comes through the compositor
  S.cycles.use_denoising = false; S.cycles.samples = Math.min(samples, 32); S.cycles.max_bounces = 0;
  for (const what of ['color', 'data']) { S.compositing_node_group = D.node_groups.get(what) || passes(what); await shot(`${region}_${view}_${what}`); }
  S.compositing_node_group = null; S.cycles.use_denoising = true; S.cycles.samples = samples; S.cycles.max_bounces = 4;
}
return out;
