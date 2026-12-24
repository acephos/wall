out vec2 at;                // in world units
out vec3 sheet0, sheet1, sheet2, sheet3, sheet4; // the curtains on this ray: how low each hangs, how bright it is and how soon it fades
out float air;              // what they all spread into the air
out vec2 swell;             // how the great waves tip the lake here
// Swells: from under the fall always, and one from every drum, right across both walls
vec2 swells(vec2 p) {
    float down = max(p.y - HY, 0.5), dist = EYE * F / down, foot = dist * dist / (F * EYE);
    vec2 q = vec2((p.x - CX) / F * dist, dist) - PLUNGE; float r = length(q) + 0.1, n = 0.0;
    n += 0.016 * exp(-r / 60.0) * sin(r * 0.62 - spin(3.4)) * smoothstep(4.0, 1.0, foot) + 0.013 * exp(-r / 130.0) * sin(r * 0.26 - spin(2.0)) * smoothstep(9.0, 3.0, foot);
    // The drums no longer send waves across the lake: they send light (view.glsl)
    return q / r * n;
}
void main() {
    // Columns stand along the rays of the aurora, which below the horizon are mirrored
    float row = qt_MultiTexCoord0.y, y = mix(area.y, area.w, area.y < HY ? row : row * row * (1.5 - 0.5 * row));
    vec2 span = area.xz;
    float l0 = span.x - CX, r0 = span.y - CX; // wide enough for the nearest and the farthest row
    float u = CX + mix(min(l0 * 1.12, l0 * 0.92), max(r0 * 1.12, r0 * 0.92), qt_MultiTexCoord0.x);
    at = vec2(CX + (u - CX) * ((y > HY ? 2.0 * HY - y : y) + 5200.0) / 5600.0, y);
    swell = y < HY ? vec2(0.0) : swells(at);
    vec3 sheets[5]; curtains(u, sheets, air); sheet0 = sheets[0]; sheet1 = sheets[1]; sheet2 = sheets[2]; sheet3 = sheets[3]; sheet4 = sheets[4];
    gl_Position = qt_Matrix * vec4(at - off, 0.0, 1.0);
}
