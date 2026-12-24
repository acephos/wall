// The movement: a pendulum that swings once in four seconds, and gears that
// follow it at the exact ratios of their teeth.
flat out vec3 brass;
flat out vec3 goldHi;
flat out vec3 jewel;
flat out vec3 accent;
flat out vec4 swing;     // where the pendulum hangs, how lively the train is, and the turning of the sun's gear
flat out vec4 angles;    // of the other gears
flat out vec2 fork;
flat out vec4 planet[5]; // which way it is from the sun, how far, and how loud its band

void told() {
    vec3 defaultBrass = vec3(0.86, 0.68, 0.36), alertCol = vec3(1.0, 0.22, 0.18);
    accent = sampleCoverAccent(defaultBrass);
    brass = mix(defaultBrass, mix(defaultBrass, accent, 0.55), tint * 0.72);
    brass = mix(brass, mix(brass, alertCol, 0.68), alarm);
    goldHi = mix(vec3(1.0, 0.93, 0.76), accent * 0.5 + vec3(0.6), 0.35 * tint);
    jewel = mix(mix(vec3(1.0, 0.56, 0.20), accent, 0.55 * tint), alertCol, alarm * 0.8);

    // Its swing glides with the loudness only, no drum jerks it.
    float theta = (0.135 + 0.052 * smoothstep(0.0, 1.0, loud * 1.15)) * sin(mod(t, 4.0) * PI * 0.5);
    // The escapement goes on evenly, a little faster as the pendulum passes the middle.
    float phi = t * 0.5235987 + 0.038 * sin(mod(t, 2.0) * PI);
    float train = 0.12 + 0.35 * loud;
    for (int i = 0; i < 3; i++) if (waves[i] >= 0.0 && waves[i] < 1.8) train += 0.55 * smoothstep(1.8, 0.05, waves[i]) * exp(-waves[i] * 2.2);
    swing = vec4(sin(theta), cos(theta), train, mod(phi * (20.0 / 24.0), TAU));
    angles = mod(vec4(phi, -phi * (20.0 / 24.0) + 0.13, phi * (20.0 / 28.0) + 0.06, -phi + 0.16), TAU);
    fork = vec2(cos(theta * 1.15), sin(theta * 1.15));
    float radii[5] = float[5](210.0, 345.0, 495.0, 665.0, 845.0);
    float ratios[5] = float[5](1.0, -0.625, 0.375, -0.25, 0.15);
    float offsets[5] = float[5](0.4, 2.1, 4.0, 1.2, 5.1);
    for (int i = 0; i < 5; i++) {
        float a = mod(phi * ratios[i] + offsets[i], TAU);
        vec2 at = vec2(cos(a), sin(a) / 2.05) * radii[i];
        planet[i] = vec4(normalize(at), length(at), band(i + 1));
    }
}
