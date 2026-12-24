// The aurora, for the sky and for the lake that shows it again: a picture of its own at half size, as it is soft all over;
// and the mist over the fall, where that stands before the land.
out vec4 fragColor;
uniform sampler2D grain, ray_;
vec3 curtains(vec2 p) {
    // Light wells up and dies in them, nowhere the same from foot to top
    float x = p.x * 0.00055, y = p.y, g = 0.6 * texture(grain, vec2(x - t * 0.0013, y * 0.0011 + t * 0.0022)).r + 0.4 * texture(grain, vec2(x * 3.1 + t * 0.0021, y * 0.0019 + t * 0.0040)).g;
    g = smoothstep(0.22, 0.78, g);
    // Each a soft bright hem, and above it rays that fade far up into the other color. What they share is worked out once:
    // how much there is of the hem's color, of their own and of the other
    vec3 much = vec3(0.0);
    // Which ray this is on: they all lean to one point far overhead
    float ray = (CX + (p.x - CX) * 5600.0 / (p.y + 5200.0) - rays.x) / rays.y;
    vec4 s0 = textureLod(ray_, vec2(ray, 0.125), 0.0), s1 = textureLod(ray_, vec2(ray, 0.375), 0.0), s2 = textureLod(ray_, vec2(ray, 0.625), 0.0), s3 = textureLod(ray_, vec2(ray, 0.875), 0.0);
    float a = 1.45 - 0.9 * g;
    #define SHEET_(size, hang, s) { float over = hang + s.x - y, up = over / size, high = over * s.z * a, k = smoothstep(0.10, 1.7, high), rise = smoothstep(-28.0, 24.0, up) * s.y, tall = rise * exp(-max(high, 0.0) * 1.2); much += vec3(rise * exp(-max(up, 0.0) / 34.0), tall - tall * k, tall * k); }
    SHEET_(1.45, 150.0, s0) SHEET_(1.05, 262.0, s1) SHEET_(0.76, 348.0, s2) SHEET_(0.54, 414.0, vec3(s0.w, s1.w, s2.w)) SHEET_(0.38, 462.0, s3)
    much *= vec3((0.16 + 0.40 * g) * more, vec2((0.08 + 0.25 * g) * most));
    float b = (y - 300.0) / 300.0;
    vec3 c = core * much.x + clear * much.y + tops * much.z + airy * (s3.w * exp(-b * b)); // the air around them glows too
    return c / (1.0 + 0.30 * max(c.r, max(c.g, c.b)));
}
void main() {
    vec2 p = vec2(off.x - SIDE, SKY.x) + gl_FragCoord.xy * rays.zw;
    fragColor = vec4(curtains(p), p.y < 680.0 ? 0.0 : mist(p, grain));
}
