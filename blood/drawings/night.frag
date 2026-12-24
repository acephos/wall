// The night behind the aurora, with the Milky Way and thin cloud low over the land: softer still, and at a quarter of the size.
out vec4 fragColor;
uniform sampler2D grain;
vec3 thin(vec2 p) {
    float e = clamp((HY - p.y) / HY, 0.0, 1.0);
    float b = (p.y - 330.0 + 0.22 * (p.x - 1500.0)) / 190.0, n = texture(grain, p * vec2(0.00062, 0.00078) + 0.2).r, m = texture(grain, p * vec2(0.0023, 0.0026)).b;
    float veil = smoothstep(0.46, 0.86, 0.6 * texture(grain, vec2(p.x * 0.00028 - t * 0.0006, p.y * 0.0017)).g + 0.4 * m) * smoothstep(0.02, 0.22, e) * smoothstep(0.78, 0.35, e);
    return exp(-b * b) * smoothstep(0.30, 0.85, 0.55 * n + 0.45 * m) * vec3(0.0060, 0.0064, 0.0092) + veil * (vec3(0.0022, 0.0030, 0.0046) + veils.rgb);
}
void main() { vec2 p = vec2(off.x - SIDE, SKY.x) + gl_FragCoord.xy * rays.zw * 2.0; fragColor = vec4(p.y < -8.0 ? vec3(0.0) : plain(p) + thin(p), 1.0); }
