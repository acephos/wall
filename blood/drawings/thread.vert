// The seven threads, on one mesh of 1 by 7 * 132 strips.
out vec4 v_thread; // how far from its middle; the pulse, and how much is seen

const int ROWS = 132;

void main() {
    int row = int(qt_MultiTexCoord0.y * float(7 * ROWS - 1) + 0.5), k = row / ROWS, i = row - k * ROWS;
    float x = off.x + size.x * float(clamp(i - 1, 0, ROWS - 3)) / float(ROWS - 3) - touch.x;
    vec4 l = thread(x, float(k));
    // between two of them nothing shows
    float side = i == 0 || i == ROWS - 1 || l.w <= 0.0 ? 0.0 : qt_MultiTexCoord0.x > 0.5 ? 3.0 : -3.0;
    v_thread = vec4(side, l.z, l.w, 0.0);
    gl_Position = qt_Matrix * vec4(vec2(x, l.x + side * sqrt(1.0 + l.y * l.y)) + touch - off, 0.0, 1.0);
}
