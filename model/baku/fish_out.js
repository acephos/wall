// Writes the fish as the pictures the wall reads: shape.bin (33 x 4 x 71, RGBA) and skin.bin (1024 x 1024, RGBA, square roots of light)
import { fish_maps, skin } from './fish.js';
const m = fish_maps(), px = skin(); fs.write_bytes('t/out/shape.bin', m.bytes); fs.write_bytes('t/out/skin.bin', new Uint8Array(px.map(v => Math.round(255 * Math.sqrt(v)))));
return [m.wide, m.rows];
