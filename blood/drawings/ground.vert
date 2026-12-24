#version 300 es
// One triangle over the whole screen.
precision highp float;
uniform vec2 off, size;
out vec2 place, at;
void main() {
    vec2 p = vec2(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0);
    place = off + vec2(p.x + 1.0, 1.0 - p.y) * 0.5 * size;
    at = (p + 1.0) * 0.5;
    gl_Position = vec4(p, 0.0, 1.0);
}
