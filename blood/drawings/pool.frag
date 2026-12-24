// The open lake, which is worked out for every other point along a row: far more is seen of it from left to right than from near
// to far, so nothing it shows is that narrow.
out vec4 fragColor;
uniform sampler2D pool;
void main() {
    vec3 c = texture(pool, gl_FragCoord.xy / (vec2(textureSize(pool, 0)) * vec2(2.0, 1.0))).rgb;
    c = mix(c, DUSK, dusked(dusk.x - gl_FragCoord.y * dusk.y));
    fragColor = vec4(c + (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0, 1.0);
}
