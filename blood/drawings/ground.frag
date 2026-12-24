#version 300 es
// The wall behind the ribbons (haze.frag), as it is lit at this moment.
precision highp float;
uniform sampler2D haze, corner;
uniform float warm; // how hard the ribbons shine on it now, at the corner
in vec2 at;
out vec4 color;
void main() {
    float grain = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
    vec3 c = texture(haze, at).rgb + grain / 255.0;
    if (warm > 0.0) c += warm * texture(corner, at).rgb;
    color = vec4(c, 1.0);
}
