out vec2 uv;
out vec2 near_; // the place in what is worked out for every few points
flat out vec4 bugsA;
flat out vec4 bugsB;
flat out vec4 there;
flat out vec4 mood;  // rolling, staring, scattered, twisted
flat out vec4 great; // open, how far it has shut the others, its blink, wobble

void main() {
    uv = qt_MultiTexCoord0;
#ifdef OWN
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
#else
    gl_Position = qt_Matrix * qt_Vertex;
#endif
    near_ = (uv * size + RIM) / (size + 2.0 * RIM);
    bugsA = vec4(bug(t, 0), bug(t, 1));
    bugsB = vec4(bug(t, 2), bug(t, 3));
    there = vec4(here(0), here(1), here(2), here(3));

    // Every quarter minute they all have the same fit.
    float slot = floor(t / 15.0), in_ = t - slot * 15.0;
    float fit = smoothstep(8.2, 9.0, in_) * smoothstep(13.6, 12.8, in_);
    int kind = int(dice(ivec2(int(slot), 3), 77) % 4u);
    mood = vec4(kind == 0 ? fit : 0.0, kind == 1 ? fit : 0.0, kind == 2 ? fit : 0.0, kind == 3 ? fit : 0.0);

    // With every minute the small ones shut and the great one opens.
    float m = mod(t, 60.0);
    float open = smoothstep(0.9, 1.7, m) * smoothstep(7.4, 6.8, m);
    float blink = 1.0 - smoothstep(0.16, 0.0, abs(m - 4.1)) - smoothstep(0.12, 0.0, abs(m - 4.5));
    great = vec4(open * blink, m, smoothstep(2.6, 2.9, m) * smoothstep(5.9, 5.6, m), smoothstep(0.75, 0.95, m) * smoothstep(7.7, 7.4, m));
    if (t > 3599.4) great.y = 0.9; // the hour begins anew behind shut lids
}
