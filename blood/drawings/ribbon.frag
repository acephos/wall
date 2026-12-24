#version 300 es
// Satin that is a little hollow across, so a turn never closes to a point: for
// every pixel this finds where the line of sight meets the curved cloth, which
// of its two sides that is, and how its threads lie to the light there.
precision highp float;
precision highp int;
uniform float song, head, power, dim;
uniform sampler2D yarn;
in vec3 place;
flat in int lane;
in vec4 shape, slope, way;
in vec3 fall;
flat in vec3 front, back;
out vec4 color;

const vec3 LAMP = vec3(-0.470, -0.590, 0.656), HALF = vec3(-0.258, -0.324, 0.910); // up to the left; and halfway from it to us
const vec3 SKY = vec3(0.800, 0.180, 0.572), HALF2 = vec3(0.451, 0.102, 0.887);     // a cooler one to the right

vec3 cloth(float s, float c, float n, float hollow, float fine) {
    float thick = shape.x, bow = hollow * (1.0 - s * s);
    // The two ways its surface runs: along its threads and across them
    float x = s * c - bow * n, z = s * n + bow * c;
    vec3 run = normalize(vec3(way.xy + way.zw * (slope.z - thick * z * slope.x), slope.y + thick * x * slope.x));
    vec3 over = vec3(way.zw * (c + 2.0 * hollow * s * n), n - 2.0 * hollow * s * c);
    vec3 up = normalize(cross(run, over));
    bool face = up.z * (way.x * way.w - way.y * way.z) > 0.0;
    if (up.z < 0.0) up = -up;
    bool shows = c + 2.0 * hollow * s * n > 0.0;
    vec3 dye = shows ? front : back;

    // Threads: thousands lie side by side along it, each a little different, thicker and thinner on its way
    float thread = s * thick * 0.95 / slope.w;
    float rough = (texture(yarn, vec2(place.y / 5760.0, (thread + float(lane) * 23.0) / 64.0)).r - 0.5) * fine;
    vec3 weft = normalize(over);
    up = normalize(up + weft * rough * 0.16);

    float lit = dot(up, LAMP), cool = dot(up, SKY), facing = max(up.z, 0.0);
    float day = clamp(lit * 0.72 + 0.28, 0.0, 1.0); day *= day;
    vec3 c3 = dye * (0.022 + 0.44 * day + 0.10 * max(0.0, cool) * vec3(0.7, 0.85, 1.25));
    // What satin is known for: a sheen that lies across its threads and slides as it moves, broad, with a finer one in it
    float lies = dot(run, HALF), a = max(0.0, 1.0 - lies * lies), open_ = smoothstep(0.35, 0.95, dot(up, HALF));
    a *= a; a *= a; a *= a; a *= a;
    float b = a * a; b *= b;
    float lies2 = dot(run, HALF2), e = max(0.0, 1.0 - lies2 * lies2); e *= e; e *= e; e *= e; e *= smoothstep(0.55, 1.0, dot(up, HALF2));
    float gloss = max(0.0, dot(up, HALF)); gloss *= gloss; gloss *= gloss; gloss *= gloss; gloss *= gloss;
    c3 += (dye * 0.85 + 0.018) * 1.25 * a * open_ * (1.0 + 1.1 * rough);
    c3 += (dye * 0.55 + 0.16) * 0.50 * b * gloss * (1.0 + 2.2 * rough);
    c3 += (dye * 0.70 + vec3(0.012, 0.018, 0.034)) * 0.20 * e;
    // Light through it where it turns away, and a soft edge of light where we see along it
    c3 += dye * dye * 0.30 * max(0.0, -dot(up, LAMP) + 0.15);
    float rim = 1.0 - facing; rim *= rim * rim;
    c3 += (dye + 0.02) * 0.22 * rim;
    // The hollow keeps some of the light out; the woven border is a little denser
    c3 *= 1.0 - (shows ? 0.0 : 0.30 * (1.0 - s * s));
    float border = smoothstep(3.6, 2.4, thick * (1.0 - abs(s))) * fine;
    c3 *= 1.0 - 0.22 * border;
    return c3;
}

void main() {
    float thick = shape.x, c = shape.y, n = shape.z, hollow = shape.w, unit = 1.0 / sqrt(c * c + n * n);
    c *= unit; n *= unit;
    float x = place.x / thick, one = fwidth(place.x) / thick;
    // From where to where it reaches: its two borders, or the back of the bow if that sticks out further
    float A = hollow * n, turn = -c / (2.0 * A + (A < 0.0 ? -1e-5 : 1e-5)), from = -abs(c), to = abs(c);
    if (abs(turn) < 1.0) { float far = -A - c * c / (4.0 * A + (A < 0.0 ? -1e-5 : 1e-5)); from = min(from, far); to = max(to, far); }
    float outside = max(from - x, x - to), body = clamp(0.5 - outside / one, 0.0, 1.0);

    // Its shadow on what lies behind: near and sharp while it lies low, wide and soft when lifted
    float under = (max(from - x + fall.x / thick, x - fall.x / thick - to)) * thick;
    float shadow = 0.72 * smoothstep(fall.y * 1.8, -fall.y * 0.9, under);
    shadow = max(shadow, 0.34 * smoothstep(9.0, 0.0, outside * thick));
    if (body <= 0.0) {
        if (shadow <= 0.003) discard;
        color = vec4(0.0, 0.0, 0.0, shadow);
        return;
    }
    x = clamp(x, from, to);
    // Where the line of sight meets it: x = s c - h (1 - s^2) n, solved for s; the nearer of the two if there are two
    float C = -A - x, q = -0.5 * (c + (c < 0.0 ? -1.0 : 1.0) * sqrt(max(0.0, c * c - 4.0 * A * C)));
    float s1 = C / (abs(q) < 1e-5 ? 1e-5 : q), s2 = abs(A) < 1e-4 ? 9.0 : q / A;
    float z1 = s1 * n + hollow * (1.0 - s1 * s1) * c, z2 = s2 * n + hollow * (1.0 - s2 * s2) * c;
    bool in1 = abs(s1) <= 1.0 + one, in2 = abs(s2) <= 1.0 + one;
    float s = in1 && (!in2 || z1 >= z2) ? s1 : in2 ? s2 : s1, other = s == s1 ? s2 : s1;
    float fine = clamp(1.6 - one * thick * 0.9 / max(0.15, abs(c)), 0.0, 1.0);
    vec3 seen = cloth(clamp(s, -1.0, 1.0), c, n, hollow, fine);
    if (in1 && in2) { // its near border crosses its far side here
        float edge = clamp((1.0 - abs(s)) * max(0.05, abs(c + 2.0 * hollow * s * n)) / one + 0.5, 0.0, 1.0);
        if (edge < 1.0) seen = mix(cloth(clamp(other, -1.0, 1.0), c, n, hollow, fine) * 0.55, seen, edge);
    }

    // What has not been played yet lies in half the light. Where the song is, one turns into the other, and the silk itself
    // shines a little more there: a sheen in its own color, not a line drawn over it
    vec3 dye = shape.y > 0.0 ? front : back;
    float off = place.y - head;
    seen *= mix(1.0, 0.30, smoothstep(-44.0, 44.0, off) * song);
    seen += seen * fall.z * 3.6 + dye * fall.z * 0.34;
    if (abs(off) < 110.0) seen += (seen * 1.7 + dye * 0.34 + 0.012) * song * exp(-off * off / 1300.0);
    seen *= power;
    seen = seen * (1.0 + seen * 0.03) / (1.0 + seen); // bright light bends off, as on film
    seen = sqrt(seen);
    float grain = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
    seen += grain / 255.0;
    color = vec4(seen * body, max(body, shadow)) * dim;
}
