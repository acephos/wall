#version 300 es
// The song's cover, and the room around it for its light.
precision highp float;
uniform vec4 box;   // in points, from the top left
uniform vec2 screen;
out vec2 from;      // from its middle, in points
flat out float room;
void main() {
    vec2 c = vec2(gl_VertexID & 1, gl_VertexID >> 1), p = box.xy + c * box.zw;
    from = (c - 0.5) * box.zw;
    room = box.z;
    gl_Position = vec4(p.x / screen.x * 2.0 - 1.0, 1.0 - p.y / screen.y * 2.0, 0.0, 1.0);
}
