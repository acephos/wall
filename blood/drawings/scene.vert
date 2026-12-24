out vec2 at;                // in world units
out float air;              // what the curtains over there spread into the air
out vec2 swell;             // how the great waves tip the lake here
// Swells: from under the fall always, and one from every drum, right across both walls
vec2 swells(vec2 p) {
    float down = max(p.y - HY, 0.5), dist = EYE * F / down, foot = dist * dist / (F * EYE);
    vec2 q = vec2((p.x - CX) / F * dist, dist) - PLUNGE; float r = length(q) + 0.1, n = 0.0;
    n += 0.016 * exp(-r / 60.0) * sin(r * 0.62 - spin(3.4)) * smoothstep(4.0, 1.0, foot) + 0.013 * exp(-r / 130.0) * sin(r * 0.26 - spin(2.0)) * smoothstep(9.0, 3.0, foot);
    // The drums no longer send waves across the lake: they send light (view.glsl)
    return q / r * n;
}
uniform sampler2D ray_;
void main() {
    vec2 q = qt_MultiTexCoord0;
    at = vec2(mix(area.x, area.z, q.x), mix(area.y, area.w, area.y < HY ? q.y : q.y * q.y * (1.5 - 0.5 * q.y)));
    swell = vec2(0.0); air = 0.0;
    if (at.y >= HY) {
        swell = swells(at);
        air = textureLod(ray_, vec2((CX + (at.x - CX) * 5600.0 / (2.0 * HY - at.y + 5200.0) - rays.x) / rays.y, 0.875), 0.0).w;
    }
    gl_Position = qt_Matrix * vec4(at - off, 0.0, 1.0);
}
