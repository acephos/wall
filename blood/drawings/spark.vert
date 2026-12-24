// Sparks that fly from between the two fingertips, four rows to each. They sit in a net around that place, 57 to a round
// and 30 units from one round to the next, and most of its cells are empty. Only the half that this wall can show is drawn.
out vec3 v_spark;

const int ROUND = 30;

void main() {
    int row = int(qt_MultiTexCoord0.y * float(ROUND * 42 * 4 - 1) + 0.5), k = row / 4, i = row - k * 4, a = k % ROUND;
    float gone = t * 2.6, first = ceil(-gone);
    vec2 cell = vec2(off.x > 0.0 ? a - 15 : a < 15 ? a - 29 : a - 1, first + float(k / ROUND));
    float way = (cell.x + 0.5) / 9.0, r = (cell.y + 0.5 + gone) * 30.0;
    vec2 corner = (i == 0 ? vec2(-1.0) : i == 3 ? vec2(1.0) : vec2(qt_MultiTexCoord0.x > 0.5 ? 1.0 : -1.0, i == 1 ? -1.0 : 1.0)) * 7.0;
    bool on = hash(cell) >= 0.84 - 0.1 * energy;
    v_spark = vec3(corner, exp(-r / 210.0) * 1.6 * smoothstep(0.5, 1.0, bond) * (1.0 - stops.z));
    gl_Position = on ? qt_Matrix * vec4(touch + vec2(cos(way), sin(way)) * r + corner - off, 0.0, 1.0) : vec4(-2.0, -2.0, 0.0, 1.0);
}
