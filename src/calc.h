extern double strtod(const char *s, char **e); extern int snprintf(char *b, unsigned long n, const char *f, ...); extern unsigned long strlen(const char *s);
static double calcAns, calcIn;
static double calcFactor(const char **p, int *pct) {
    double v; int neg = 0; while (**p == '-') { neg = !neg; (*p)++; }
    if (**p == 'A') { v = calcIn; (*p)++; } else { char *e; v = strtod(*p, &e); if (e == *p) { v = 0; if (**p == '.') e++; } *p = e; }
    while (**p == '%') { v /= 100; *pct = 1; (*p)++; }
    return neg ? -v : v;
}
static double calcTerm(const char **p, int *pct) {
    double v = calcFactor(p, pct);
    while (**p == '*' || **p == '/') { char o = *(*p)++; int q = 0; double f = calcFactor(p, &q); v = o == '*' ? v * f : v / f; *pct = 0; }
    return v;
}
static double calcEval(const char *s) {
    char b[80]; unsigned long n = strlen(s); if (n > 79) n = 79; for (unsigned long i = 0; i < n; i++) b[i] = s[i];
    while (n && (b[n - 1] == '+' || b[n - 1] == '-' || b[n - 1] == '*' || b[n - 1] == '/')) n--;
    b[n] = 0; const char *p = b; int q = 0; double v = calcTerm(&p, &q);
    while (*p == '+' || *p == '-') { char o = *p++; q = 0; double t = calcTerm(&p, &q); if (q) t *= v; v = o == '+' ? v + t : v - t; }
    return v;
}
static int calcPush(char *s, int *done, char k) {
    unsigned long n = strlen(s); char l = n ? s[n - 1] : 0; int op = k == '+' || k == '-' || k == '*' || k == '/', lop = l == '+' || l == '-' || l == '*' || l == '/';
    if (k == 'C') { s[0] = 0; *done = 0; return 1; }
    if (k == '<') { if (*done) s[0] = 0; else if (n) s[n - 1] = 0; *done = 0; return 1; }
    if (k == '=') { if (!n || *done) return 0; calcAns = calcEval(s); *done = 1; return 1; }
    if (*done) { *done = 0; if (op || k == '%') { if (calcAns - calcAns != 0) { s[0] = 0; return 1; } calcIn = calcAns; s[0] = 'A'; s[1] = 0; n = 1; l = 'A'; lop = 0; } else { s[0] = 0; n = 0; l = 0; lop = 0; } }
    if (n > 60) return 0;
    if (op) { if (!n) { if (k != '-') s[n++] = '0'; } else if (lop) { if (n == 1) return 0; n--; } s[n++] = k; s[n] = 0; return 1; }
    if (k == '%') { if (!n || lop) return 0; s[n++] = k; s[n] = 0; return 1; }
    if (l == '%' || l == 'A') s[n++] = '*';
    unsigned long i = n; int dot = 0, digits = 0; while (i && (s[i - 1] == '.' || (s[i - 1] >= '0' && s[i - 1] <= '9'))) { i--; if (s[i] == '.') dot = 1; else digits++; }
    if (k == '.') { if (dot) return 0; if (!digits) s[n++] = '0'; }
    else { if (digits >= 15) return 0; if (digits == 1 && !dot && s[n - 1] == '0') n--; }
    s[n++] = k; s[n] = 0; return 1;
}
static void calcFormat(double v, char *o, char dec, char grp) {
    char b[40]; if (v == 0) v = 0; snprintf(b, 40, "%.12g", v == 0 ? 0.0 : v); char *p = b; if (*p == '-') *o++ = *p++;
    int n = 0, plain = 1; while (p[n] >= '0' && p[n] <= '9') n++; for (char *c = p; *c; c++) if (*c == 'e') plain = 0;
    for (int i = 0; i < n; i++) { *o++ = p[i]; if (grp && plain && n - i > 1 && (n - i - 1) % 3 == 0) *o++ = grp; }
    for (p += n; *p; p++) *o++ = *p == '.' ? dec : *p; *o = 0;
}
