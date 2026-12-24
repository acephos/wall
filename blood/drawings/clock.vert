out vec2 uv;
flat out vec4 bugsA;
flat out vec4 bugsB;
flat out vec4 there;

void main() {
    uv = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;
    bugsA = vec4(bug(t, 0), bug(t, 1));
    bugsB = vec4(bug(t, 2), bug(t, 3));
    there = vec4(here(0), here(1), here(2), here(3));
}
