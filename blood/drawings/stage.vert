// Every look says in told() what is the same for its whole picture.
out vec2 p;
out vec2 near_; // the place in what is worked out for every fourth point
out vec2 uv;

void main() {
    uv = qt_MultiTexCoord0;
    near_ = (uv * size + RIM) / (size + 2.0 * RIM);
#ifdef OWN
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
    p = off - RIM + uv * (size + 2.0 * RIM);
#else
    gl_Position = qt_Matrix * qt_Vertex;
    p = off + uv * size;
#endif
    told();
}
