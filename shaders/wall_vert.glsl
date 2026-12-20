// Shared vertex shader for the merged single-pass wall shader.
// Included by wall_{joined,alone,song,full}.vert with one MODE_* macro defined.
#include "world.glsl"

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;

layout(location = 0) out vec2 qt_TexCoord0;
// Per-frame burst rings: (radA, fadeA*power, radB, fadeB*power)
layout(location = 1) flat out vec4 v_minBurst;
layout(location = 2) flat out vec4 v_newsBurst;
layout(location = 3) flat out vec2 v_clock;
// x: beat*smoothstep(0,0.3,bond), y: smoothstep(0.5,1,bond), z: dustMult, w: crownFade or glowScale
layout(location = 4) flat out vec4 v_scales;

#if defined(MODE_JOINED)
// Precomputed per-frame complex rotation factors for threads()
layout(location = 5) flat out vec2 v_rotB;    // cos/sin(2.4 - 0.06*t)
layout(location = 6) flat out vec4 v_pEven;   // cos/sin(pe0), cos/sin(dpe)
layout(location = 7) flat out vec4 v_pOdd;    // cos/sin(po0), cos/sin(dpo)
#elif defined(MODE_SONG)
// Precomputed span constants for strings()
layout(location = 5) flat out vec4 v_strConst; // span, 1/span, k0, dk
#elif defined(MODE_FULL)
layout(location = 5) flat out float v_glowScale;
#endif

vec2 cossin(float a) { return vec2(cos(a), sin(a)); }

void main() {
    qt_TexCoord0 = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;

    float mAge = minuteAge();
    float mPow = minutePower();
    vec2 ma = ringParams(mAge);
    vec2 mb = ringParams(mAge - 0.13);
    v_minBurst = vec4(ma.x, ma.y * mPow * 0.8, mb.x, mb.y * mPow * 0.8);
    v_clock = CLOCK;

    vec2 na = ringParams(news.z);
    vec2 nb = ringParams(news.z - 0.13);
    v_newsBurst = vec4(na.x, na.y * 1.1, nb.x, nb.y * 1.1);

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
    v_scales = vec4(glowBeat, sparkFade, 0.55 + 0.5 * energy + song * low.x, glowScale);
    v_rotB = cossin(2.4 - t * 0.06);
    float pe0 = -t * (1.6 + energy);
    float dpe = 4.0 - t * 0.2;
    v_pEven = vec4(cossin(pe0), cossin(dpe));
    float po0 = t * (1.7 + energy) + 2.0;
    float dpo = 4.0 + t * 0.2;
    v_pOdd = vec4(cossin(po0), cossin(dpo));
#elif defined(MODE_SONG)
    v_scales = vec4(0.0, 0.0, 0.55 + 0.5 * energy + song * low.x, 0.0);
    float span = max(1.0, ends - from.x);
    v_strConst = vec4(span, 1.0 / span, 9.0 * span * (1.0 / 3117.0) + 2.0, 7.0 * span * (1.0 / 3117.0));
#elif defined(MODE_FULL)
    v_scales = vec4(glowBeat, sparkFade, 0.55 + 0.5 * energy + song * low.x, smoothstep(0.6, 0.0, bond));
    v_glowScale = glowScale;
#else
    v_scales = vec4(0.0, 0.0, 0.55 + 0.5 * energy + song * low.x, smoothstep(0.6, 0.0, bond));
#endif
}
