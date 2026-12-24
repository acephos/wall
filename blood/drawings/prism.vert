flat out vec4 lean;    // the crystal's: cosine and sine, and that of the rays; and how far they are spread
flat out vec3 beamCol;
flat out vec4 rayAt[2];
flat out vec4 rayWide[2];

void told() {
    float a = 0.06 * sin(t * 0.45) + 0.14 * claps.x + 0.08 * drum.x, spread = 0.46 + 0.16 * song + 0.12 * kick;
    lean = vec4(cos(a - 0.523598), sin(a - 0.523598), a * 0.45, spread);
    beamCol = mix(vec3(0.95, 0.97, 1.0), vec3(1.0, 0.35, 0.28), alarm * 0.75);
    for (int i = 0; i < 8; i++) {
        rayAt[i / 4][i % 4] = ((float(i) + 0.5) / 8.0 - 0.5) * spread * 1.75;
        rayWide[i / 4][i % 4] = 0.011 + 0.014 * band(i) + 0.008 * kick;
    }
}
