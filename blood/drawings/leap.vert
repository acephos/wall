// The water a leaping fish throws up where it leaves the lake and where it falls back.
out vec2 across;
flat out vec4 ink;
float h(float n) { return fract(sin(mod(n, 613.0) * 12.9898 + 4.1) * 43758.5453); }
void main() {
    int v = gl_VertexID, id = v / 8, row = (v / 2) % 4, set = id / 70; // out and in, for each of the four
    vec2 side = vec2(v % 2, row / 2) * 2.0 - 1.0; float open = row == 0 || row == 3 ? 0.0 : 1.0;
    vec4 L = leapt[set / 2]; float age = L.w; bool in_ = set % 2 == 1;
    float y = L.y, way = L.z;
    float when = in_ ? 0.95 : 0.12, a = age < 0.0 ? -1.0 : age - when, s = float(id) * 3.7 + neons[set / 2].w;
    vec2 from = vec2(L.x + way * 1.6 * (when - 0.10), y); float unit = F / y;
    float push = (in_ ? 3.0 : 2.2) * (0.35 + 0.75 * h(s)), lean = (h(s + 2.0) - 0.5) * 2.0;
    vec2 go = vec2(lean * 0.9 + way * 0.5, -push), at = vec2(CX + F * from.x / y, HY + F * EYE / y) + unit * (go * a + vec2(0.0, 4.9) * a * a) + vec2(0.0, (h(s + 5.0) - 0.5) * 0.06 * unit) + vec2((h(s + 6.0) - 0.5) * 0.35 * unit, 0.0);
    vec2 d = go + vec2(0.0, 9.8) * a; float fast = length(d); d /= max(fast, 0.01);
    float w = (0.6 + 0.8 * h(s + 3.0)) * unit / 40.0, len = w + unit * fast * 0.013, life = 2.0 * push / 9.8 + 0.06;
    float show = a < 0.0 || a > life ? 0.0 : smoothstep(0.0, 0.04, a) * smoothstep(life, life * 0.7, a) * (0.4 + 0.6 * h(s + 4.0));
    at += (d * side.y * len + vec2(-d.y, d.x) * side.x * w) * (show > 0.0 ? open : 0.0);
    vec3 neon_ = neons[set / 2].rgb;
    ink = vec4(mix(vec3(0.60, 0.72, 0.88), neon_ * 1.3, 0.75 * song), show * (1.0 + 0.6 * song));
    float dark = dusked((at.y - 1176.0) / (off.y + size.y - 1176.0)); ink.rgb = mix(ink.rgb, DUSK * 0.35, dark); // 0.35: how much of what is behind it a drop hides (spray.frag)
    across = side; gl_Position = qt_Matrix * vec4(at - off, 0.0, 1.0);
}
