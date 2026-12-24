#version 300 es
// Words, bars and lights: each a box somewhere on the screen.
layout(location = 0) in vec4 box;  // in points, from the top left
layout(location = 1) in vec4 from; // on the sheet of words
layout(location = 2) in vec4 ink;
layout(location = 3) in vec4 how;  // what it is, how round
uniform vec4 screen; // its size, and which way up
out vec2 at, here;
flat out vec4 color, kind;
flat out vec2 size;
void main() {
    vec2 c = vec2(gl_VertexID & 1, gl_VertexID >> 1);
    // Words are blank all around for one point: to its middle is enough, and never reaches what lies beside them
    if (how.x < 0.5) c += (0.5 - c) / max(from.zw, 1.0);
    vec2 p = box.xy + c * box.zw;
    at = (from.xy + c * from.zw) / 2048.0;
    here = c * box.zw;
    size = box.zw;
    color = ink;
    kind = how;
    gl_Position = vec4(p.x / screen.x * 2.0 - 1.0, (1.0 - p.y / screen.y * 2.0) * screen.z, 0.0, 1.0);
}
