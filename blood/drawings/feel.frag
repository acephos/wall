// What changes slowly from place to place, for every eighth point: how the skin is
// moved, its color, and the light of the bugs.
layout(location = 0) out vec4 moved;
layout(location = 1) out vec4 lit;

void main() {
    vec2 p = off - RIM + uv * (size + 2.0 * RIM);
    vec3 lamp = lampAt(p);
    // The colors of the skin run from one into the other.
    float a = wsin(p.x * 0.0031 + 1.3 * wsin(p.y * 0.0027 + t * 0.05) + t * 0.07), b = wsin(p.y * 0.0037 - 1.1 * sin(p.x * 0.0019) - t * 0.06);
    vec3 one = mix(vec3(0.46, 0.10, 0.24), vec3(0.10, 0.27, 0.38), 0.5 + 0.5 * a);
    moved = vec4(seenAt(p) - p, lamp.rg);
    lit = vec4(mix(one, vec3(0.34, 0.12, 0.50), 0.30 + 0.30 * b), lamp.b);
}
