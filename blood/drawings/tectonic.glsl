vec3 magmaOf(vec3 artTint) { return mix(mix(vec3(1.0, 0.42, 0.16), vec3(1.0, 0.54, 0.28) * artTint, 0.42 * tint), vec3(1.0, 0.16, 0.18), alarm * 0.85); }
vec3 amberOf(vec3 artTint) { return mix(mix(vec3(1.0, 0.82, 0.48), artTint, 0.35 * tint), vec3(1.0, 0.45, 0.42), alarm * 0.8); }
// The needle of a live seismograph, which is also a fault in the ground. It trembles most where it tears across the gap.
float riftAt(float y) {
    float seg = sin(y * 0.028 - t * 6.5) * (16.0 + 72.0 * low.x + 85.0 * kick)
              + sin(y * 0.075 + t * 11.0) * (8.0 + 46.0 * low.z + 55.0 * voice)
              + (vnoise(vec2(y * 0.045, t * 4.5)) - 0.5) * (24.0 + 95.0 * snap);
    return 815.0 + seg * (0.35 + 0.85 * exp(-pow((y - 780.0) / 360.0, 2.0))) * (0.28 + 0.72 * song + 0.4 * energy);
}
