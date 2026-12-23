// The gaming wall "arcade", for one tall monitor. It is worked out on 180 x 320 points, each shown as 6 x 6 pixels.

const vec2 GRID = vec2(180.0, 320.0);
const vec2 GATE = vec2(166.0, 104.0); // the portal
const float GROUND = 182.0;

float bayer(vec2 p) {
    ivec2 q = ivec2(p) & 3;
    const float m[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
    return (m[q.y * 4 + q.x] + 0.5) / 16.0;
}
float hash1(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise1(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash1(i), hash1(i + 1.0), f); }
float noise2(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
