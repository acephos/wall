#version 440
// Draws the two drifting dust layers as exact tiny quads on a degenerate-bridge
// GridMesh(1, totalRows), shading ~0.5% of screen pixels instead of 100%.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float dustGain; // (0.55 + 0.5 * energy + song * low.x) * (1.0 - dim)
    float totalRows;
    vec2 off;
    vec2 size;
    vec4 grid;      // nx0, ny0, nx1, ny1
};

layout(location = 0) out vec2 v_f;
layout(location = 1) flat out vec3 v_color;
layout(location = 2) flat out float v_k;

const vec3 GOLD = vec3(1.0, 0.76, 0.38);

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void main() {
    int row = int(floor(qt_MultiTexCoord0.y * totalRows + 0.5));
    int speck = row >> 2;
    int sub = row & 3;
    int col = qt_MultiTexCoord0.x > 0.5 ? 1 : 0;

    int nx0 = int(grid.x);
    int ny0 = int(grid.y);
    int n0Count = nx0 * ny0;

    int layer = speck < n0Count ? 0 : 1;
    int idx = layer == 0 ? speck : speck - n0Count;
    int nx = layer == 0 ? nx0 : int(grid.z);
    int ix = idx % nx;
    int iy = idx / nx;

    float n = float(layer);
    float wide = 150.0 - 55.0 * n;
    float shiftX = t * (15.0 + 9.0 * n);
    float shiftY = t * (11.0 + 8.0 * n);

    float baseCx = floor((off.x + shiftX - 40.0) / wide + n * 17.0);
    float baseCy = floor((off.y + shiftY - 16.0) / wide + n * 17.0);
    vec2 cell = vec2(baseCx + float(ix), baseCy + float(iy));

    float h = hash(cell);
    if (h < 0.62) {
        gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
        v_f = vec2(100.0);
        v_color = vec3(0.0);
        v_k = 1.0;
        return;
    }

    float gx = cell.x + 0.5 + 0.6 * (hash(cell + 1.3) - 0.5);
    float gy = cell.y + 0.5 + 0.6 * (hash(cell + 9.2) - 0.5);
    float centerY = (gy - n * 17.0) * wide - shiftY;
    float swayCenter = 30.0 * sin(t * 0.2 + centerY * 0.004);
    float centerX = (gx - n * 17.0) * wide - shiftX - swayCenter;

    float radY = layer == 0 ? 9.5 : 6.5;
    float radX = radY + 1.5;

    // 4-row degenerate bridge: sub 0 = (x0,y0) collapsed, sub 1 = top edge,
    // sub 2 = bottom edge, sub 3 = (x0,y1) collapsed.
    float sx = (sub == 0 || sub == 3 || col == 0) ? -1.0 : 1.0;
    float sy = (sub <= 1) ? -1.0 : 1.0;

    float py = centerY + sy * radY;
    float px = centerX + sx * radX;
    float swayAtY = 30.0 * sin(t * 0.2 + py * 0.004);

    v_f = vec2(sx * radX + (swayAtY - swayCenter), sy * radY);
    float tw = 0.5 + 0.5 * sin(t * (0.5 + h) + h * 90.0);
    v_color = GOLD * ((0.25 + 0.75 * tw * tw * tw) * dustGain);
    v_k = 0.16 + 0.2 * n;

    gl_Position = qt_Matrix * vec4(px - off.x, py - off.y, 0.0, 1.0);
}
