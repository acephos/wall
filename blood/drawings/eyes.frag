// The skin full of eyes. What is the same for a whole eye stands in a table
// (cells.frag), and what changes slowly was worked out for every few points
// (feel.frag, glare.frag). SONG: while music plays; LINE: where the strings of
// the player line are; SING: where the great mouth is.
in vec2 uv;
in vec2 near_;
flat in vec4 great;
out vec4 fragColor;
uniform sampler2D feel, lit_, cells, glare, lies, shines;

const vec3 PAPER = vec3(0.024, 0.016, 0.036);
vec3 acid(float x) { return 0.55 + 0.45 * cos(6.2832 * (x + vec3(0.0, 0.36, 0.67))); }
vec4 told(ivec2 at, int table) { return texelFetch(cells, ivec2(at.x + table * TABLE.x, at.y), 0); }

#ifdef LINE
vec3 strings(vec3 show, vec2 p) {
    float y = p.y - lineY;
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 5; i++) {
        ivec2 at = ivec2(int(gl_FragCoord.x), i);
        vec2 l = texelFetch(lies, at, 0).xy;
        vec4 s = texelFetch(shines, at, 0);
        float d = abs(p.y - l.x) * l.y;
        sum += s.rgb * (smoothstep(2.4 + 1.6 * kick, 0.6, d) + exp(-d * 0.11) * s.a);
    }
    show += sum * smoothstep(-3.6 * from.y - 30.0, -2.6 * from.y - 20.0, y) * smoothstep(1.4 * from.y + 14.0, 0.8 * from.y + 8.0, y);
    // The playhead is an eye too.
    vec2 e = (p - vec2(head, lineY)) / (19.0 + 13.0 * kick + 5.0 * loud);
    float r = length(e);
    if (r < 3.0) {
        show += vec3(1.0, 0.75, 0.4) * exp(-r * 1.6) * 0.8 * song;
        vec2 look = e - 0.30 * vec2(cos(turn * 44.0), sin(turn * 44.0));
        float w = length(look);
        vec3 ball = mix(vec3(0.02), mix(acid(turn) * (0.7 + 0.3 * sin(atan(look.y, look.x) * 13.0)), vec3(0.97, 0.93, 0.84), smoothstep(0.52, 0.58, w)), smoothstep(0.20 + 0.16 * kick, 0.26 + 0.16 * kick, w));
        show = mix(show, ball * song, smoothstep(1.0, 0.92, r));
    }
    return show;
}
#endif

#ifdef SING
// The singing mouth: sing.w opens it around the words, whose height is in lipsTall
float maw(float x) { return sqrt(max(0.0, 1.0 - x * x / 0.95)); }
float gape(float arch) { return sing.z * (lipsTall / 1060.0 + 0.034 + 0.034 * sing.w + 0.012 * kick) * pow(arch, 0.8); }
float lips(vec2 g, float arch) {
    float bow = g.y < 0.0 ? 1.0 - 0.34 * exp(-g.x * g.x * 260.0) + 0.20 * exp(-pow((abs(g.x) - 0.13) * 8.0, 2.0)) : 1.15 - 0.25 * g.x * g.x;
    return sing.z * (0.056 * bow * sqrt(arch) + 0.0001);
}
// It sings on the right monitor: the line now sung stands in its dark.
vec3 singer(vec2 q, float m, float wide, float thick, vec3 glow, out float inside) {
    float px = 2.2 / 2120.0, brow = max(0.0, abs(q.y) - wide) / thick;
    inside = smoothstep(px, -px, abs(q.y) - wide);
    // Lips: full and wet, creased, gone into the skin at their edge
    float round_ = sin(PI * clamp(brow * 0.9 + 0.08, 0.0, 1.0));
    float crease = 0.80 + 0.20 * sin(q.x * 210.0 + 5.0 * sin(q.x * 37.0) + 3.0 * brow) * round_;
    vec3 flesh = mix(vec3(0.30, 0.018, 0.055), vec3(0.17, 0.03, 0.10), brow) * crease * (0.25 + 1.1 * round_);
    float wetline = exp(-pow((brow - (q.y < 0.0 ? 0.62 : 0.36)) * 7.0, 2.0));
    flesh += vec3(0.50, 0.34, 0.36) * wetline * (0.10 + 0.16 * crease) * (0.6 + 0.6 * sing.w);
    flesh *= smoothstep(1.0, 0.80, brow) * (0.9 + 0.5 * sing.w);
    if (inside <= 0.0) return flesh * glow;
    // Only its teeth show at the edges; the words need the dark.
    float upper = step(q.y, 0.0), n = q.x * (upper > 0.5 ? 19.0 : 23.0) + 0.35 * sin(q.x * 31.0) + upper * 0.5;
    vec4 which = four(dice(ivec2(int(floor(n)), int(upper) + 9), 5));
    float across = fract(n) * 2.0 - 1.0, rounded = 1.0 - pow(abs(across), 5.0);
    float reach = which.x < 0.10 ? 0.004 : (0.020 + 0.022 * which.y * which.y + 0.008 * sing.w) * sqrt(m) * (0.55 + 0.45 * rounded) * (1.0 - 0.35 * which.z * abs(across));
    float deep = upper > 0.5 ? q.y + wide : wide - q.y;
    float tooth = smoothstep(px, -px, deep - reach) * smoothstep(0.96, 0.84, abs(across));
    vec3 enamel = mix(vec3(0.80, 0.72, 0.52), vec3(0.62, 0.48, 0.26), which.w) * (0.25 + 0.75 * smoothstep(0.0, 0.016, deep)) * (1.0 - 0.45 * across * across);
    vec3 throat = mix(vec3(0.055, 0.0, 0.018), vec3(0.012, 0.0, 0.006), smoothstep(0.0, 0.09, deep)) + acid(turn) * 0.07 * sing.w * exp(-q.y * q.y * 90.0) * m;
    return mix(flesh * glow, mix(throat, enamel * (glow * 0.8 + 0.22 + 0.3 * sing.w) * (0.35 + 0.65 * m), tooth), inside);
}
#endif

vec3 eyes(vec2 p, inout float dark, inout float cut) {
    vec4 moved = texture(feel, near_), skin = texture(lit_, near_);
    vec3 lamp = vec3(moved.zw, skin.w), color;
#ifdef SING
    vec2 g = (p - sing.xy) / 1060.0;
    float arch = maw(g.x), wide = gape(arch), thick = lips(g, arch);
    if (abs(g.y) < wide + thick && abs(g.x) < 0.974) {
        float inside;
        color = singer(g, arch, wide, thick, 0.42 + lamp * 1.15, inside);
        dark *= 0.25;
        cut = 1.0 - 0.65 * inside;
    } else {
#endif

    // Which eye is this?
    vec2 v = (p + moved.xy) / SMALL;
    v.x += 4.0 * fract(floor(v.y * 0.25) * 0.5);
    vec2 f = floor(v);
    ivec2 at = ivec2(f - first);
    vec4 where = told(at, 0);
    vec2 d = v - f - where.xy;
    // The great eye lies over all of them, half of it on each monitor.
    float brow = 1.0;
    if (great.w > 0.0) {
        vec2 g = (p - home) / (990.0 * great.w);
        float half_ = max(0.0, 1.0 - g.x * g.x / 0.774);
        brow = abs(g.x) < 0.88 ? max(-0.60 * half_ - g.y, g.y - 0.40 * half_) : length(vec2(abs(g.x) - 0.88, g.y));
        if (brow < 0.085) { at = ivec2(0, TABLE.y - 1); where.zw = vec2(1.0, 0.0); d = g * (990.0 / SMALL); }
    }
    bool giant = brow < 0.085;
    vec4 lid = told(at, 1), hue = told(at, 2);
    vec2 q = d * lid.w;
    float edge = giant ? 1.0 : smoothstep(1.02, 0.78, length(max(abs(q) - 0.45, 0.0)) / 0.55) * 0.72 + 0.28;
    q = vec2(where.z * q.x - where.w * q.y, where.w * q.x + where.z * q.y);
    float px = 1.1 / SMALL * lid.w; // a pixel, softened
    bool mouth = lid.z > 0.05;

    // ---- Lids
    float m = max(0.0, 1.0 - q.x * q.x / 0.774);
    float top = lid.x * m - lid.z, low_ = lid.y * m - lid.z;
    float gap = max(top - q.y, q.y - low_), aside = abs(q.x) - 0.88;
    float outside = length(vec2(max(aside, 0.0), max(gap, 0.0)));
    float inside = smoothstep(px, -px, aside < 0.0 ? gap : outside);

    // ---- Skin: folds around every opening
    skin.rgb = skin.rgb * hue.a + hue.rgb;
    float folds = 0.5 + 0.5 * sin(outside * 30.0 - 1.1);
    vec3 flesh = skin.rgb * (0.30 + 0.70 * mix(0.75, folds, exp(-outside * 2.4)));
    float lip = exp(-outside * (mouth ? 11.0 : 24.0)) * 0.8;
    flesh += (mouth ? vec3(0.62, 0.05, 0.16) : skin.rgb + vec3(0.22, 0.10, 0.10)) * lip;
    flesh *= edge;
    if (giant) flesh *= smoothstep(0.085, 0.05, brow);
    vec3 glow = (giant ? 0.42 : 0.19) + lamp * 1.15;
    color = flesh * glow;

    if (inside > 0.0) {
        vec3 wetness;
        vec4 own = told(at, 5);
        if (mouth) {
            float down = (q.y - top) / max(low_ - top, 1e-3);
            wetness = mix(vec3(0.16, 0.0, 0.04), vec3(0.02, 0.0, 0.01), smoothstep(0.0, 0.5, down));
            // a tongue, and crooked teeth
            float tongue = smoothstep(0.03, -0.03, length(vec2(q.x * 0.9, q.y - low_ + 0.02)) - 0.26);
            wetness = mix(wetness, vec3(0.85, 0.16, 0.28), tongue);
            float n = q.x * 6.5 + own.y * 3.0, tooth = fract(n), which = four(dice(ivec2(int(floor(n)), int(own.w)), 5)).x;
            float side = smoothstep(0.02, 0.14, tooth) * smoothstep(0.98, 0.86, tooth);
            float reach = (0.085 + 0.075 * which) * m;
            float teeth = side * smoothstep(px, -px, q.y - top - reach * (0.75 + 0.25 * side));
            float n2 = n * 1.2 + 0.4, tooth2 = fract(n2);
            teeth = max(teeth, smoothstep(0.02, 0.14, tooth2) * smoothstep(0.98, 0.86, tooth2) * smoothstep(px, -px, low_ - q.y - 0.07 * m));
            wetness = mix(wetness, which > 0.86 ? vec3(1.0, 0.72, 0.16) : vec3(0.93, 0.88, 0.72), teeth);
            wetness *= glow * 1.25;
        } else {
            vec2 e = q / 0.94;
            float r2 = min(dot(e, e), 0.999);
            vec3 n = vec3(e, sqrt(1.0 - r2));
            vec4 look = told(at, 4), bug_ = told(at, 6);
            vec2 i = vec2(n.x * look.x - n.z * look.y, n.y * look.w - look.z * (n.x * look.y + n.z * look.x));
            float d_ = length(i), R = own.z;
            vec3 ball = mix(vec3(0.94, 0.90, 0.80), vec3(0.78, 0.30, 0.28), smoothstep(0.35, 1.0, r2));
            color = vec3(0.0);
            if (d_ < R + px * 2.0) {
                vec4 tint = told(at, 3);
                float a = atan(i.y, i.x), deep = d_ / R;
                float fiber = 0.5 + 0.5 * wsin(a * 24.0 + 2.2 * wsin(a * 7.0 + own.y * 20.0) + deep * 5.0);
                if (giant) fiber = fiber * 0.6 + 0.4 * (0.5 + 0.5 * wsin(a * 71.0 + 3.0 * wsin(a * 13.0) - deep * 11.0 + t));
                vec3 iris = mix(tint.brg * 0.5 + tint.rgb * 0.6, tint.rgb, smoothstep(0.35, 0.75, deep)) * (0.42 + 0.75 * fiber);
                iris *= smoothstep(1.02, 0.80, deep) * 0.9 + 0.1;
                iris *= smoothstep(-px, px * 1.5, length(i * bug_.zw) - tint.w);
                float round_ = smoothstep(R + px, R - px, d_);
                ball = mix(ball, iris * 1.25, round_);
                // In the dark they shine by themselves.
                color = iris * own.x * round_;
            }
            float lidShadow = smoothstep(0.0, giant ? 0.22 : 0.30, q.y - top) * 0.75 + 0.25;
            wetness = color + ball * glow * 0.92 * lidShadow * (0.35 + 0.65 * n.z);
            // The bug itself, mirrored in the wet
            vec3 toBug = normalize(vec3(bug_.xy - d * SMALL, giant ? 420.0 : 130.0));
            toBug.xy = vec2(where.z * toBug.x - where.w * toBug.y, where.w * toBug.x + where.z * toBug.y);
            float gloss = max(0.0, dot(n, normalize(toBug + vec3(0.0, 0.0, 1.0))));
            gloss *= gloss; gloss *= gloss; gloss *= gloss; gloss *= gloss; gloss *= gloss;
            wetness += (giant ? gloss * gloss * gloss : gloss * gloss) * vec3(1.0, 0.97, 0.86) * (0.25 + 1.1 * min(1.0, lamp.g));
        }
        color = mix(flesh * glow, wetness, inside);
    }
#ifdef SING
    }
#endif

    // News rolls over it as a bright ring.
    if (news.z >= 0.0) {
        float ring = (length(p - news.xy) - 1250.0 * news.z) / 60.0;
        color += (news.w > 1.5 ? vec3(1.0, 0.12, 0.2) : vec3(0.75, 1.0, 0.3)) * exp(-ring * ring) * 0.35 * smoothstep(4.2, 1.2, news.z);
    }

    // In the soft dark behind the text only a hint of it is left.
    color = color / (1.0 + 0.25 * max(color.r, max(color.g, color.b)));
    color *= 1.0 + song * 0.35 * kick;
    return mix(color, PAPER, dark);
}

void main() {
    vec2 p = off + uv * size;
    float y = uv.y;
    float dark = y < stops.x ? mix(shade.x, shade.y, y / stops.x)
        : y < stops.y ? mix(shade.y, shade.z, (y - stops.x) / (stops.y - stops.x))
        : mix(shade.z, shade.w, (y - stops.y) / (1.0 - stops.y));
    vec3 color = PAPER;
    float cut = 1.0;
    if (dark <= 0.985) color = eyes(p, dark, cut); // there is nothing to see behind the chats and readings
    else dark = 1.0 / 0.9;
    vec3 show = vec3(0.0);
#ifdef SONG
    show = texture(glare, near_).rgb;
#endif
#ifdef LINE
    show = strings(show, p);
#endif
    fragColor = vec4((color + show * cut * (1.0 - 0.45 * dark)) * (1.0 - stops.z), 1.0) * qt_Opacity;
}
