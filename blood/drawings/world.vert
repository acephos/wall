// Shared vertex shader for the merged single-pass wall shader.
// Included by wall_{joined,alone,song}[_w].vert and wall_full.vert.


out vec2 qt_TexCoord0;
// x: beat*smoothstep(0,0.3,bond), y: smoothstep(0.5,1,bond), z: clockY, w: crownFade or glowScale
flat out vec4 v_scales;

#if defined(HAS_WAVE)
// Per-frame burst rings: (radA, fadeA*power, radB, fadeB*power)
flat out vec4 v_minBurst;
flat out vec4 v_newsBurst;
flat out vec4 v_burstBounds; // minLo2, minHi2, newsLo2, newsHi2
#endif

#if defined(MODE_SONG)
// Precomputed span constants for strings()
flat out vec4 v_strConst; // span, 1/span, k0, dk
#elif defined(MODE_FULL)
flat out float v_glowScale;
#endif

#if defined(HAS_WAVE)
// Squared radial bounds [lo^2, hi^2] covering active rings (exp(-9) < 1.2e-4 outside 3*width).
vec2 waveBounds2(vec4 bp, float padA, float padB) {
    float lo = 1e9, hi = 0.0;
    if (bp.y > 0.0) { lo = min(lo, max(0.0, bp.x - padA)); hi = max(hi, bp.x + padA); }
    if (bp.w > 0.0) { lo = min(lo, max(0.0, bp.z - padB)); hi = max(hi, bp.z + padB); }
    if (hi <= 0.0) return vec2(1.0, 0.0);
    return vec2(lo * lo, hi * hi);
}
#endif

void main() {
    qt_TexCoord0 = qt_MultiTexCoord0;
#if defined(OWN)
    gl_Position = vec4(qt_MultiTexCoord0 * 2.0 - 1.0, 0.0, 1.0);
#else
    gl_Position = qt_Matrix * qt_Vertex;
#endif

    float clockY = mix(915.0, 204.0, song);
#if defined(HAS_WAVE)
    float mAge = minuteAge();
    float mPow = minutePower();
    vec2 ma = ringParams(mAge);
    vec2 mb = ringParams(mAge - 0.13);
    v_minBurst = vec4(ma.x, ma.y * mPow * 0.8, mb.x, mb.y * mPow * 0.8);

    vec2 na = ringParams(news.z);
    vec2 nb = ringParams(news.z - 0.13);
    v_newsBurst = vec4(na.x, na.y * 1.1, nb.x, nb.y * 1.1);

#if defined(MODE_SONG)
    vec2 mb2 = waveBounds2(v_minBurst, 48.0, 140.0);
    vec2 nb2 = waveBounds2(v_newsBurst, 48.0, 140.0);
#else
    vec2 mb2 = waveBounds2(v_minBurst, 270.0, 140.0);
    vec2 nb2 = waveBounds2(v_newsBurst, 270.0, 140.0);
#endif
    v_burstBounds = vec4(mb2, nb2);
#endif

#if defined(MODE_JOINED) || defined(MODE_FULL)
    float s = 0.5 + 0.5 * sin(t * 6.28318 - 1.6);
    float s2 = s * s;
    float s4 = s2 * s2;
    float beat = 0.75 + 0.5 * noise(vec2(t * 5.0, 1.0)) + 0.5 * (s4 * s4 * s4);
    float glowBeat = beat * smoothstep(0.0, 0.3, bond);
    float sparkFade = smoothstep(0.5, 1.0, bond);
    float flicker = 0.86 + 0.28 * noise(vec2(t * 3.1, 2.0));
    float glowScale = flicker * smoothstep(0.75, 1.0, bond);
#else
    float glowBeat = 0.0;
    float sparkFade = 0.0;
#endif

#if defined(MODE_JOINED)
    v_scales = vec4(glowBeat, sparkFade, clockY, glowScale);
#elif defined(MODE_SONG)
    v_scales = vec4(0.0, 0.0, clockY, 0.0);
    float span = max(1.0, ends - from.x);
    v_strConst = vec4(span, 1.0 / span, 9.0 * span * (1.0 / 3117.0) + 2.0, 7.0 * span * (1.0 / 3117.0));
#elif defined(MODE_FULL)
    v_scales = vec4(glowBeat, sparkFade, clockY, smoothstep(0.6, 0.0, bond));
    v_glowScale = glowScale;
#else
    v_scales = vec4(0.0, 0.0, clockY, smoothstep(0.6, 0.0, bond));
#endif
}
