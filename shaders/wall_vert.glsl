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
// x: beat*smoothstep(0,0.3,bond), y: smoothstep(0.5,1,bond), z: dustMult, w: crownFade
layout(location = 4) flat out vec4 v_scales;
#if !defined(MODE_SONG)
// Per-frame bend rings: (radius, fade * power, origin.x, origin.y)
layout(location = 5) flat out vec4 v_minRing;
layout(location = 6) flat out vec4 v_newsRing;
layout(location = 7) flat out float v_glowScale;
#endif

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
#else
    float glowBeat = 0.0;
    float sparkFade = 0.0;
#endif
    v_scales = vec4(
        glowBeat,
        sparkFade,
        0.55 + 0.5 * energy + song * low.x,
        smoothstep(0.6, 0.0, bond)
    );

#if !defined(MODE_SONG)
    v_minRing = vec4(ma.x, ma.y * mPow, v_clock);
    v_newsRing = vec4(na.x, na.y * 1.2, news.xy);
#if defined(MODE_JOINED) || defined(MODE_FULL)
    float flicker = 0.86 + 0.28 * noise(vec2(t * 3.1, 2.0));
    v_glowScale = flicker * smoothstep(0.75, 1.0, bond);
#else
    v_glowScale = 0.0;
#endif
#endif
}
