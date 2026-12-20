/* Listens to what the machine plays, for the wall. Sound comes in on stdin
 * (22050 Hz, mono, signed 16 bit); every 20 ms one JSON line goes out:
 *   {"at": when, "beat": [eight bands 0-100, bass first, kick, note, snap, pitch, clap]}
 * `at` is when that moment passed, in ms since 1970, not when it was worked out.
 * kick, note, snap and clap are 0 but for the moment a drum, a note in the
 * middle, a sharp high sound, or a snare or clap begins. With the bus name of an MPRIS player as argument
 *   {"began": when}
 * says when its song would have begun: the player tells its place only about
 * once a second, so it is read often and the moment it changes is what counts.
 */
#include <complex.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <systemd/sd-bus.h>

enum { RATE = 22050, HOP = 441, LONG = 2048, SHORT = 1024, PAST = 50 };
static const float EDGE[9] = {38, 75, 115, 200, 450, 1000, 2400, 4800, 10000};
static const float FADE[8] = {150, 150, 140, 120, 110, 100, 75, 65}; /* ms */

static double now(void) { struct timespec t; clock_gettime(CLOCK_REALTIME, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }

static void fft(float complex *a, int n) {
    for (int i = 1, j = 0; i < n; i++) {
        int bit = n >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) { float complex x = a[i]; a[i] = a[j]; a[j] = x; }
    }
    for (int len = 2; len <= n; len <<= 1) {
        float complex step = cexpf(-2 * (float)M_PI * I / len);
        for (int i = 0; i < n; i += len) {
            float complex w = 1;
            for (int k = 0; k < len / 2; k++, w *= step) {
                float complex u = a[i + k], v = a[i + k + len / 2] * w;
                a[i + k] = u + v; a[i + k + len / 2] = u - v;
            }
        }
    }
}
static void spectrum(const float *x, int n, float *mag) {
    static float complex a[LONG];
    for (int i = 0; i < n; i++) a[i] = x[i] * (0.5f - 0.5f * cosf(2 * (float)M_PI * i / n));
    fft(a, n);
    for (int i = 0; i < n / 2; i++) mag[i] = cabsf(a[i]) * 4 / n;
}

/* Something begins: a jump that stands out from the last second and is its own peak */
struct onset { float past[PAST], last, before; int n; double hit; };
static float begins(struct onset *o, float flux, double at, float over, float least, double apart) {
    float mean = 0, spread = 0;
    for (int i = 0; i < PAST; i++) mean += o->past[i] / PAST;
    for (int i = 0; i < PAST; i++) spread += fabsf(o->past[i] - mean) / PAST;
    float line = mean + over * spread + least, peak = o->last, out = 0;
    if (peak > line && peak >= o->before && peak > flux && at - o->hit > apart) {
        o->hit = at;
        out = fminf(1, 0.45f + 0.35f * (peak - line) / (line + 1e-6f));
    }
    o->before = o->last; o->last = flux; o->past[o->n++ % PAST] = flux;
    return out;
}

static sd_bus *bus;
static void place(const char *player) {
    static int64_t shown = -1;
    static double began[5], told; static int n;
    int64_t at = 0;
    if (!bus && sd_bus_open_user(&bus) < 0) { bus = NULL; return; }
    if (sd_bus_get_property_trivial(bus, player, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Position", NULL, 'x', &at) < 0) return;
    if (at == shown) return;
    int first = shown < 0;
    shown = at;
    if (first) return; /* no telling how old that one is */
    double b = now() - at / 1e3, best = b;
    for (int i = 0; i < n && i < 5; i++) if (began[i] < best) best = began[i];
    if (b - best > 350 || (n && b < best + 1 && best < told - 350)) { n = 0; best = b; } /* moved in the song */
    began[n++ % 5] = b;
    if (n >= 10) n = 5 + n % 5;
    if (fabs(best - told) > 4) { told = best; printf("{\"began\": %.0f}\n", best); }
}

int main(int argc, char **argv) {
    static float x[LONG], mag[LONG / 2], old[SHORT / 2], tone[LONG / 2];
    static int16_t in[HOP];
    float peak[8] = {0}, low[8] = {0}, level[8] = {0}, pitch = 0.5f;
    struct onset drum = {0}, note = {0}, sharp = {0}, snare = {0};
    double clock = 0;
    for (;;) {
        for (size_t got = 0; got < sizeof in;) {
            ssize_t r = read(0, (char *)in + got, sizeof in - got);
            if (r <= 0) return 0;
            got += r;
        }
        memmove(x, x + HOP, (LONG - HOP) * sizeof *x);
        for (int i = 0; i < HOP; i++) x[LONG - HOP + i] = in[i] / 32768.0f;
        /* Sound arrives in lumps. It cannot be early, so the steadiest clock is
         * the earliest one seen, let go of slowly. */
        double t = now();
        clock = clock == 0 || fabs(t - clock - 20) > 250 ? t : fmin(clock + 20.02, t);
        double at = clock - 500.0 * SHORT / RATE; /* the middle of the window */

        spectrum(x + LONG - SHORT, SHORT, mag);
        float sum[8] = {0}, jump[4] = {0}, all = 0;
        for (int i = 1; i < SHORT / 2; i++) {
            float f = (float)i * RATE / SHORT, v = log1pf(400 * mag[i]), up = fmaxf(0, v - old[i]);
            old[i] = v;
            for (int b = 0; b < 8; b++) if (f >= EDGE[b] && f < EDGE[b + 1]) sum[b] += mag[i] * mag[i];
            if (f > 38 && f < 130) jump[0] += up / 4;
            else if (f > 220 && f < 2200) { /* only what stands out from its neighbours: a tone, not a drum */
                float near = 0;
                for (int k = 3; k < 8; k++) near += mag[i - k] + mag[i + k];
                if (mag[i] > near * 0.28f) jump[1] += up / 12;
            }
            else if (f > 6500 && f < 10000) jump[2] += up / 162;
            if (f > 1400 && f < 5200) jump[3] += up / 176;
        }
        for (int b = 0; b < 8; b++) { sum[b] = sqrtf(sum[b]); if (peak[b] > all) all = peak[b]; }
        for (int b = 0; b < 8; b++) { /* each band against its own last seconds */
            peak[b] = fmaxf(sum[b], peak[b] * 0.9975f);
            low[b] += (sum[b] - low[b]) * (sum[b] < low[b] ? 0.12f : 0.006f);
            float top = fmaxf(peak[b], fmaxf(all * 0.04f, 0.0012f)), v = (sum[b] - low[b] * 0.8f) / (top - low[b] * 0.8f + 1e-6f);
            v = powf(fminf(1, fmaxf(0, v)), 0.8f);
            level[b] = fmaxf(v, level[b] * expf(-20 / FADE[b]));
        }
        /* These look one step back, to be sure of the peak. */
        float kick = begins(&drum, jump[0], at, 2.0f, 0.10f, 210), snap = begins(&sharp, jump[2], at, 1.8f, 0.05f, 110);
        float clap = begins(&snare, jump[3], at, 2.6f, 0.10f, 240);
        float pluck = begins(&note, jump[1], at, 1.5f, 0.06f, 90);
        if (pluck > 0) { /* which note: the tone with the most in its overtones */
            spectrum(x, LONG, tone);
            float most = 0, found = 0;
            for (int i = 17; i < 130; i++) { /* 180 to 1400 Hz */
                float v = tone[i] + 0.6f * tone[2 * i] + 0.35f * tone[3 * i];
                if (v > most) { most = v; found = (float)i * RATE / LONG; }
            }
            if (found > 0) pitch = fminf(1, fmaxf(0, log2f(found / 180) / 2.9f));
        }
        printf("{\"at\": %.0f, \"beat\": [", at - 20);
        static float prior[8];
        for (int b = 0; b < 8; b++) { printf("%.0f, ", prior[b] * 100); prior[b] = level[b]; }
        printf("%.0f, %.0f, %.0f, %.0f, %.0f]}\n", kick * 100, pluck * 100, snap * 100, pitch * 100, clap * 100);
        if (argc > 1 && argv[1][0]) place(argv[1]);
        fflush(stdout);
    }
}
