out vec2 at;                // in world units
out vec3 haze;
void main() {
    at = mix(area.xy, area.zw, ofMesh);
    haze = airAt(at.x);
    gl_Position = toScreen * vec4(at - off, 0.0, 1.0);
}
