in vec2 p;
in vec2 near_;
flat in vec3 brass;
flat in vec3 goldHi;
flat in vec3 jewel;
flat in vec3 accent;
flat in vec4 swing;
flat in vec4 angles;
flat in vec2 fork;
flat in vec4 planet[5];
out vec4 fragColor;
uniform sampler2D soft, light;

const vec3 STEEL = vec3(0.60, 0.68, 0.78);
const vec2 PIVOT = vec2(715.0, 130.0);
const float ROD = 740.0;
// Every distance between two gears is that of their radii and 2 more, so the teeth mesh.
const vec2 G0 = vec2(715.0, 295.0);  // Escape wheel (20t, R=96)
const vec2 G1 = vec2(885.0, 420.0);  // Transfer wheel (24t, R=112)
const vec2 G2 = vec2(1107.0, 560.0); // Bridging bezel gear (28t, R=148)
const vec2 G3 = vec2(1345.0, 650.0); // Orrery drive pinion (20t, R=104)
const vec2 SUN = vec2(2240.0, 650.0); // Orrery central turret gear (24t, R=110)

// A milled skeleton gear with five spokes
void drawGear(inout vec3 col, vec2 q, float rPitch, float rInner, float teeth, float angle, vec3 metal, float pulse) {
    float r = dot(q, q), far = rPitch + 12.0;
    if (r > far * far) return;
    r = sqrt(r);
    float ang = atan(q.y, q.x), a = ang - angle;
    float toothH = clamp(rPitch * 0.095, 7.0, 14.0);
    float outer = r - (rPitch - toothH * 0.45 + smoothstep(-0.32, 0.32, cos(a * teeth)) * toothH);
    float rim = max(outer, rInner - r);
    float spoke = max(abs(sin(a * 2.5)) * r - 7.5, max(r - rInner - 4.0, rInner * 0.34 - r));
    float d = max(min(min(rim, spoke), r - rInner * 0.38), rInner * 0.14 - r);
    if (d > 3.8) return;
    float brushed = 0.56 + 0.36 * cos(ang * 2.0 - 0.85) + 0.08 * sin(r * 0.6);
    col = mix(col, metal * brushed + goldHi * (0.14 * pulse), smoothstep(2.4, -1.4, d) * 0.94);
    col += goldHi * smoothstep(3.8, 0.0, abs(d)) * (0.26 + 0.55 * pulse + 0.45 * snap);
}
float leg(vec2 a, vec2 to) { return length(a - to * clamp(dot(a, to) / dot(to, to), 0.0, 1.0)); }

void main() {
    vec4 ground = texture(soft, near_);
    vec3 col = vec3(0.024, 0.022, 0.021) + ground.rgb;
    float train = swing.z;

    // Subtle horological architectural grid
    vec2 gr = abs(fract(p / 128.0 - 0.5) - 0.5) * (128.0 / dFdx(p.x));
    col += vec3(0.014, 0.011, 0.007) * (1.0 - min(min(gr.x, gr.y), 1.0));

    vec2 a = p - PIVOT, q;
    if (side < 0.5) {
        // Graduated brass swing arc scale beneath the bob
        if (a.y > 700.0 && abs(a.x) < 200.0) {
            float d = abs(length(a) - ROD);
            if (d < 3.5) {
                float arcA = atan(a.x, a.y);
                col += brass * smoothstep(3.5, 0.0, d) * smoothstep(0.26, 0.20, abs(arcA)) * (0.14 + 0.24 * smoothstep(0.80, 0.96, cos(arcA * 60.0)));
            }
        }
        // Pendulum rod (runs cleanly behind the open skeleton escape wheel)
        float along = dot(a, swing.xy);
        q = a - swing.xy * clamp(along, 0.0, ROD);
        float d = dot(q, q);
        if (d < 43.0) {
            d = sqrt(d);
            col = mix(col, brass * 0.68, smoothstep(6.5, 1.8, d) * 0.90);
            col += goldHi * smoothstep(2.2, 0.0, abs(d - 1.5)) * (0.35 + 0.45 * train);
        }
        // Heavy milled brass pendulum bob
        q = a - swing.xy * ROD;
        d = dot(q, q);
        if (d < 51000.0) {
            d = sqrt(d);
            if (d < 77.0) {
                float bevel = 0.52 + 0.48 * clamp(dot(normalize(vec3(q / 74.0, 0.65)), normalize(vec3(-0.42, -0.58, 0.70))), 0.0, 1.0);
                float lathe = 0.90 + 0.10 * cos(d * 0.55);
                col = mix(col, brass * bevel * lathe, smoothstep(76.0, 71.0, d));
                col += goldHi * (smoothstep(3.5, 0.0, abs(d - 73.0)) * 0.55 + smoothstep(18.0, 5.0, d) * (0.45 + 0.65 * kick));
            }
            // The jewel inside glows with the music.
            col += jewel * exp(-d * 0.036) * (0.42 + 0.85 * kick + 0.45 * low.x);
        }
        drawGear(col, p - G0, 96.0, 68.0, 20.0, angles.x, brass * 0.92, train);
        drawGear(col, p - G1, 112.0, 80.0, 24.0, angles.y, STEEL * 0.86, train * 0.9);
    } else {
        // The drive shaft from the pinion to the sun, and the pulse that rides it on a drum
        float y = abs(p.y - SUN.y);
        if (y < 190.0) {
            if (y < 8.0) {
                float d = length(vec2(p.x - clamp(p.x, G3.x, SUN.x), y));
                col = mix(col, STEEL * 0.68, smoothstep(8.0, 2.5, d) * 0.90);
                col += goldHi * smoothstep(2.8, 0.0, abs(d - 2.0)) * 0.45;
            }
            for (int i = 0; i < 2; i++) if (waves[i] >= 0.0 && waves[i] < 1.3) {
                float d = length((p - vec2(mix(G3.x, SUN.x, clamp(waves[i] / 0.85, 0.0, 1.0)), SUN.y)) * vec2(0.28, 1.6));
                col += goldHi * exp(-d * 0.025) * smoothstep(1.3, 0.15, waves[i]) * 0.85;
            }
        }
    }
    drawGear(col, p - G2, 148.0, 108.0, 28.0, angles.z, brass, train);
    if (side > 0.5) drawGear(col, p - G3, 104.0, 72.0, 20.0, angles.w, STEEL * 0.90, train * 0.95);
    else if (dot(a, a) < 15000.0) {
        // Rocking anchor pallet fork, which engages the top of the escape wheel
        q = vec2(fork.x * a.x - fork.y * a.y, fork.y * a.x + fork.x * a.y);
        q.x = abs(q.x); // both sides are alike
        float pallet = leg(q - vec2(68.0, 64.0), vec2(-12.0, 22.0));
        col = mix(col, STEEL * 0.92, smoothstep(6.5, 2.0, min(leg(q, vec2(68.0, 64.0)), pallet)) * 0.95);
        col += jewel * smoothstep(7.0, 2.0, pallet) * (0.65 + 0.55 * snap);
        // Pivot jewel cap
        float d = length(a);
        col = mix(col, brass, smoothstep(22.0, 17.0, d));
        col += goldHi * smoothstep(8.0, 3.0, d);
    }
    // Subtle glint where the two large gears mesh, on high notes
    q = p - mix(G2, G3, 148.0 / (148.0 + 104.0));
    float mesh_ = dot(q, q);
    if (mesh_ < 82000.0) col += goldHi * exp(-sqrt(mesh_) * 0.028) * (0.14 + 0.95 * snap + 0.45 * kick);

    if (side > 0.5) {
        // The orrery: every planet rides on an arm that the escapement drives
        vec2 o = p - SUN;
        drawGear(col, o, 110.0, 76.0, 24.0, swing.w, brass * 0.9, train);
        float er = length(vec2(o.x, o.y * 2.05));
        float radii[5] = float[5](210.0, 345.0, 495.0, 665.0, 845.0);
        for (int i = 0; i < 5; i++) {
            vec4 at = planet[i];
            vec3 trackCol = mix(brass, STEEL, float(i) * 0.20);
            float d = abs(er - radii[i]);
            if (d < 3.6) col += trackCol * smoothstep(3.6, 0.0, d) * (0.24 + 0.55 * at.w + 0.28 * voice);
            q = o - at.xy * clamp(dot(o, at.xy), 52.0, at.z);
            d = dot(q, q);
            if (d < 10.3) col += trackCol * smoothstep(3.2, 0.6, sqrt(d)) * (0.28 + 0.25 * at.w);
            // The planet, and the air around it, lit by its band
            q = o - at.xy * at.z;
            d = dot(q, q);
            if (d < 38000.0) {
                d = sqrt(d);
                float pr = 14.0 + float(i == 2) * 7.0 + 4.0 * at.w;
                vec3 pCol = mix(mix(goldHi, vec3(0.46, 0.80, 1.0), float(i) / 4.0), accent, 0.52 * tint);
                col += pCol * exp(-d * 0.042) * (0.42 + 1.05 * at.w + 0.45 * kick);
                if (d < pr + 3.0) {
                    float shade = 0.45 + 0.55 * clamp(dot(normalize(vec3(q / pr, 0.7)), normalize(vec3(-0.4, -0.5, 0.75))), 0.0, 1.0);
                    col = mix(col, pCol * (0.7 + 0.5 * shade), smoothstep(pr, pr - 3.0, d));
                }
            }
        }
        // Glowing sun core & corona sitting atop the central turret
        col += texture(light, near_).rgb;
        col = mix(col, goldHi, smoothstep(42.0, 32.0, length(o)));
    }

    col = mix(vec3(0.020, 0.018, 0.017), col, ground.a);
    fragColor = vec4(col + dither(gl_FragCoord.xy), 1.0) * qt_Opacity;
}
