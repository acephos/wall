in vec2 uv;
out vec4 lie; // over every column: where each branch is, how much fires there, how wide it is; then the nearest of its nodes

void main() {
    float x = (off.x + uv.x * size.x - GANGLION.x) / 2180.0;
    int i = int(gl_FragCoord.y);
    if (i < 6) {
        float fire = fired(clamp(x, 0.0, 1.0), i);
        lie = vec4(axonY(clamp(x, 0.0, 1.0), i), fire, 3.6 + 2.5 * band(i + 1) + 3.0 * fire, 1.0);
    } else {
        i -= 6;
        float nx = nodeAt(i, 1);
        for (int n = 2; n <= 3; n++) if (abs(x - nodeAt(i, n)) < abs(x - nx)) nx = nodeAt(i, n);
        float fire = nodeFire(nx, i);
        lie = vec4((x - nx) * 2180.0, axonY(nx, i), 10.0 + 8.0 * band(i + 1) + 12.0 * fire, 0.65 + 0.55 * fire);
    }
}
