#define LUT_A 25
#define LUT_B 11
#define LUT_SIZE (LUT_A * LUT_A * LUT_A * 4 + LUT_B * LUT_B * LUT_B * LUT_B * 3)
static const unsigned char *gInk;
static void blend(const unsigned char *t, int n, int dims, int outs, const double *in, double *out) {
    int at[4]; double part[4]; for (int i = 0; i < outs; i++) out[i] = 0;
    for (int i = 0; i < dims; i++) { double v = (in[i] < 0 ? 0 : in[i] > 1 ? 1 : in[i]) * (n - 1); at[i] = v >= n - 1 ? n - 2 : (int)v; part[i] = v - at[i]; }
    for (int m = 0; m < 1 << dims; m++) { double w = 1; int k = 0; for (int i = 0; i < dims; i++) { int up = m >> i & 1; w *= up ? part[i] : 1 - part[i]; k = k * n + at[i] + up; } if (w > 0) for (int i = 0; i < outs; i++) out[i] += w * t[k * outs + i]; }
}
static void toInk(const int *rgb, int *ink) {
    double a[3], b[4]; for (int i = 0; i < 3; i++) a[i] = rgb[i] / 255.0; blend(gInk, LUT_A, 3, 4, a, b); for (int i = 0; i < 4; i++) ink[i] = (int)(b[i] / 2.55 + .5);
}
static void fromInk(const double *ink, int *rgb) {
    double a[4], b[3]; for (int i = 0; i < 4; i++) a[i] = ink[i] / 100; blend(gInk + LUT_A * LUT_A * LUT_A * 4, LUT_B, 4, 3, a, b); for (int i = 0; i < 3; i++) rgb[i] = (int)(b[i] + .5);
}
static int hexed(char c) { return c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : c >= 'A' && c <= 'F' ? c - 'A' + 10 : -1; }
static int low(char c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
static int numbers(const char *p, double *v, int *pct, int max) {
    int n = 0; *pct = 0;
    while (*p) {
        if ((*p >= '0' && *p <= '9') || (*p == '.' && p[1] >= '0' && p[1] <= '9')) { if (n == max) return -1; char *e; v[n++] = strtod(p, &e); p = e; if (*p == '%') { ++*pct; p++; } }
        else if (*p == ' ' || *p == ',' || *p == ';' || *p == '/' || *p == '\t') p++; else if ((*p == ')') && !p[1]) p++; else return -1;
    }
    return n;
}
static int readTint(const char *t, int loose, int *rgb, double *ink) {
    while (*t == ' ' || *t == '\n' || *t == '\t') t++; unsigned long n = strlen(t); while (n && (t[n - 1] == ' ' || t[n - 1] == '\n' || t[n - 1] == '\r' || t[n - 1] == ';' || t[n - 1] == '\t')) n--; if (!n || n > 48) return 0;
    char s[50]; for (unsigned long i = 0; i < n; i++) s[i] = (char)low(t[i]); s[n] = 0; const char *p = s; int mark = *p == '#'; if (mark) p++;
    int h = 0; while (hexed(p[h]) >= 0) h++;
    if (!p[h] && (mark ? h == 3 || h == 4 || h == 6 || h == 8 : loose && h == 6)) { for (int i = 0; i < 3; i++) rgb[i] = h < 6 ? hexed(p[i]) * 17 : hexed(p[i * 2]) * 16 + hexed(p[i * 2 + 1]); return 1; }
    if (mark) return 0;
    double v[4]; int pct, k = 0;
    if (p[0] == 'r' && p[1] == 'g' && p[2] == 'b') {
        p += p[3] == 'a' ? 4 : 3; while (*p == ' ' || *p == ':') p++; if (*p == '(') p++; k = numbers(p, v, &pct, 4); if (k < 3) return 0;
        for (int i = 0; i < 3; i++) { double q = pct >= 3 ? v[i] * 2.55 : v[i]; if (q > 255.01) return 0; rgb[i] = (int)(q + .5); } return 1;
    }
    if (p[0] == 'c' && p[1] == 'm' && p[2] == 'y' && p[3] == 'k') { p += 4; while (*p == ' ' || *p == ':') p++; if (*p == '(') p++; k = numbers(p, v, &pct, 4); }
    else if (p[0] == 'c' && (p[1] == ' ' || p[1] == ':' || p[1] == '=' || (p[1] >= '0' && p[1] <= '9'))) {
        static const char want[] = "cmyk"; char b[50]; int j = 0, seen = 0; for (; *p; p++) { if (seen < 4 && *p == want[seen]) { seen++; b[j++] = ' '; } else b[j++] = *p == ':' || *p == '=' ? ' ' : *p; } b[j] = 0; if (seen < 4) return 0; k = numbers(b, v, &pct, 4);
    } else if (loose) { k = numbers(p, v, &pct, 4); if (k == 3) { for (int i = 0; i < 3; i++) { if (v[i] > 255) return 0; rgb[i] = (int)(v[i] + .5); } return 1; } }
    if (k != 4) return 0; for (int i = 0; i < 4; i++) { if (v[i] > 100) return 0; ink[i] = v[i]; } fromInk(ink, rgb); return 2;
}
static double cube(double x) { double y = x > .3 ? .8 : .4; if (x <= 0) return 0; for (int i = 0; i < 12; i++) y -= (y * y * y - x) / (3 * y * y); return y; }
static void lab(const double *c, double *o) {
    double r = c[0] * c[0], g = c[1] * c[1], b = c[2] * c[2], l = cube(.4122 * r + .5363 * g + .0515 * b), m = cube(.2119 * r + .6807 * g + .1074 * b), s = cube(.0883 * r + .2817 * g + .63 * b);
    o[0] = .2105 * l + .7936 * m - .0041 * s; o[1] = 1.978 * l - 2.4286 * m + .4506 * s; o[2] = .0259 * l + .7828 * m - .8087 * s;
}
static double apart(const double *a, const double *b) { double l = a[0] - b[0], p = a[1] - b[1], q = a[2] - b[2]; return l * l * .6 + (p * p + q * q) * 2.4; }
static int paletteOf(const unsigned char *px, long n, int (*out)[3]) {
    enum { G = 16, K = 5 }; static double sum[G * G * G][4]; static struct { double c[3], l[3], w; } e[G * G * G]; int m = 0; double all = 0;
    for (int i = 0; i < G * G * G; i++) for (int j = 0; j < 4; j++) sum[i][j] = 0;
    for (long i = 0; i < n; i++) { const unsigned char *p = px + i * 4; if (p[3] < 128) continue; double *q = sum[(p[0] >> 4) * G * G + (p[1] >> 4) * G + (p[2] >> 4)]; q[0] += p[0]; q[1] += p[1]; q[2] += p[2]; q[3]++; all++; }
    if (all < 1) return 0;
    for (int i = 0; i < G * G * G; i++) if (sum[i][3] > 0) { for (int j = 0; j < 3; j++) e[m].c[j] = sum[i][j] / sum[i][3] / 255; lab(e[m].c, e[m].l); double v = e[m].l[1] * e[m].l[1] + e[m].l[2] * e[m].l[2]; e[m].w = sum[i][3] / all * (1 + 14 * v); m++; }
    int k = 0; double at[K][3], size[K];
    for (; k < K; k++) {
        double best = 0; int pick = -1;
        for (int i = 0; i < m; i++) { double d = 1; for (int j = 0; j < k; j++) { double x = apart(e[i].l, at[j]); if (x < d) d = x; } double v = d * cube(e[i].w); if (k && d < .004) v = 0; if (v > best) { best = v; pick = i; } }
        if (pick < 0) break; for (int j = 0; j < 3; j++) at[k][j] = e[pick].l[j];
    }
    double mean[K][3];
    for (int turn = 0; turn < 14; turn++) {
        double s[K][3] = {{0}}, c[K][3] = {{0}}; for (int j = 0; j < k; j++) size[j] = 0;
        for (int i = 0; i < m; i++) { int b = 0; double d = 1e9; for (int j = 0; j < k; j++) { double x = apart(e[i].l, at[j]); if (x < d) { d = x; b = j; } } for (int j = 0; j < 3; j++) { s[b][j] += e[i].l[j] * e[i].w; c[b][j] += e[i].c[j] * e[i].w; } size[b] += e[i].w; }
        for (int j = 0; j < k; j++) if (size[j] > 0) for (int q = 0; q < 3; q++) { at[j][q] = s[j][q] / size[j]; mean[j][q] = c[j][q] / size[j]; }
    }
    int done = 0; for (int r = 0; r < k; r++) { int b = -1; for (int j = 0; j < k; j++) if (size[j] > 0 && (b < 0 || at[j][0] < at[b][0])) b = j; if (b < 0) break; for (int q = 0; q < 3; q++) out[done][q] = (int)(mean[b][q] * 255 + .5); size[b] = 0; done++; }
    return done;
}
static const double ratios[] = { 1.125, 1.2, 1.25, 1.333, 1.414, 1.5, 1.618 };
static double stepOf(int base, int ratio, int up) { double v = base; while (up-- > 0) v *= ratios[ratio]; return (long)(v * 100 + .5) / 100.0; }
