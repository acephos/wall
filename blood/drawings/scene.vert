out vec2 at;                // in world units
out vec3 haze;
void main() {
    at = mix(area.xy, area.zw, qt_MultiTexCoord0);
    haze = airAt(at.x);
    gl_Position = qt_Matrix * vec4(at - off, 0.0, 1.0);
}
