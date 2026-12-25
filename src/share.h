extern int socket(int d, int t, int p); extern int bind(int s, const void *a, unsigned l); extern int listen(int s, int n); extern int accept(int s, void *a, unsigned *l); extern int getsockname(int s, void *a, unsigned *l);
extern long recv(int s, void *b, unsigned long n, int f); extern long send(int s, const void *b, unsigned long n, int f); extern int setsockopt(int s, int l, int o, const void *v, unsigned n); extern int shutdown(int s, int h);
extern int open(const char *p, int f, ...); extern long read(int f, void *b, unsigned long n); extern long lseek(int f, long o, int w); extern int close(int f);
extern int strncmp(const char *a, const char *b, unsigned long n); extern int strcmp(const char *a, const char *b); extern char *strchr(const char *s, int c); extern char *strstr(const char *a, const char *b); extern char *strcasestr(const char *a, const char *b); extern long strtol(const char *s, char **e, int b);
#ifndef SHARE_TEST
struct Addr { unsigned char len, family; unsigned short port; unsigned ip; char zero[8]; };
#define SOL 0xffff
#define RCVTIMEO 0x1006
#define SNDTIMEO 0x1005
#define NOSIGPIPE 0x1022
#define QUIET 0
#endif
typedef struct { const char *path, *name, *mime; int attach; long size; } Share;
static volatile int shareDone, shareLive, shareGen; static volatile double shareSent;
static int sendAll(int s, const char *b, long n) { while (n > 0) { long k = send(s, b, (unsigned long)n, QUIET); if (k <= 0) return 0; b += k; n -= k; } return 1; }
static void answer(int s, const char *code, const char *type, const char *body, int head) {
    char h[700]; snprintf(h, 700, "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %lu\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nReferrer-Policy: no-referrer\r\nContent-Security-Policy: default-src 'none'; img-src 'self'; media-src 'self'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'\r\nConnection: close\r\n\r\n", code, type, strlen(body));
    if (sendAll(s, h, (long)strlen(h)) && !head) sendAll(s, body, (long)strlen(body));
}
static void shareFile(int s, const Share *f, const char *req, int head) {
    int gen = shareGen, d = open(f->path, 0x0); if (d < 0) { answer(s, "404 Not Found", "text/plain", "", head); return; }
    long from = 0, to = f->size - 1; int part = 0; const char *r = strcasestr(req, "\nrange: bytes=");
    if (r && f->size > 0) {
        r += 14; char *e; if (*r == '-') { long n = strtol(r + 1, &e, 10); if (n > 0) { from = n > f->size ? 0 : f->size - n; part = 1; } }
        else if (*r >= '0' && *r <= '9') { from = strtol(r, &e, 10); if (*e == '-' && e[1] >= '0' && e[1] <= '9') to = strtol(e + 1, &e, 10); if (to > f->size - 1) to = f->size - 1; part = 1; }
        if (part && (from > to || from < 0)) { char h[200]; snprintf(h, 200, "HTTP/1.1 416 Range Not Satisfiable\r\nContent-Range: bytes */%ld\r\nContent-Length: 0\r\nConnection: close\r\n\r\n", f->size); sendAll(s, h, (long)strlen(h)); close(d); return; }
    }
    char h[1800], c[80] = ""; if (part) snprintf(c, 80, "Content-Range: bytes %ld-%ld/%ld\r\n", from, to, f->size);
    snprintf(h, 1800, "HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %ld\r\n%sAccept-Ranges: bytes\r\nContent-Disposition: %s; filename*=UTF-8''%s\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nConnection: close\r\n\r\n", part ? "206 Partial Content" : "200 OK", f->mime, to - from + 1, c, f->attach ? "attachment" : "inline", f->name);
    if (sendAll(s, h, (long)strlen(h)) && !head) {
        char b[65536]; long left = to - from + 1; lseek(d, from, 0);
        while (left > 0 && gen == shareGen) { long n = read(d, b, left < 65536 ? (unsigned long)left : 65536); if (n <= 0 || !sendAll(s, b, n)) break; left -= n; shareSent = f->size ? (double)(to + 1 - left) / f->size : 1; }
        if (left == 0 && to == f->size - 1) shareDone = 1;
    }
    close(d);
}
static void serveOne(int s, const char *token, const Share *l, int n, const char *page) {
    long wait[2] = { 15, 0 }; int one = 1; setsockopt(s, SOL, RCVTIMEO, wait, 16); setsockopt(s, SOL, SNDTIMEO, wait, 16); if (NOSIGPIPE) setsockopt(s, SOL, NOSIGPIPE, &one, 4);
    char q[8193] = ""; long k = 0; for (int turn = 0; turn < 40 && k < 8192 && !strstr(q, "\r\n\r\n"); turn++) { long r = recv(s, q + k, (unsigned long)(8192 - k), 0); if (r <= 0) break; k += r; q[k] = 0; }
    int head = !strncmp(q, "HEAD ", 5), get = !strncmp(q, "GET ", 4); char *p = q + (head ? 5 : 4), *e = head || get ? strchr(p, ' ') : 0; unsigned long t = strlen(token);
    if (!e || !strstr(e, "\r\n\r\n") || p[0] != '/' || strncmp(p + 1, token, t)) answer(s, "404 Not Found", "text/plain", "", head);
    else {
        char *rest = p + 1 + t; if (rest == e) answer(s, "200 OK", "text/html; charset=utf-8", page, head);
        else { long i = -1; char *z = rest; if (*rest == '/' && rest[1] >= '0' && rest[1] <= '9') i = strtol(rest + 1, &z, 10); if (i >= 0 && i < n && z == e) shareFile(s, l + i, e, head); else answer(s, "404 Not Found", "text/plain", "", head); }
    }
    shutdown(s, 1); close(s);
}
#ifndef SHARE_TEST
struct Poll { int fd; short want, got; }; extern int poll(struct Poll *p, unsigned n, int ms); extern char *strdup(const char *s); extern void *calloc(unsigned long n, unsigned long k); extern void arc4random_buf(void *b, unsigned long n);
struct Net { struct Net *next; char *name; unsigned flags; struct Addr *addr; void *mask, *dst, *data; }; extern int getifaddrs(struct Net **o); extern void freeifaddrs(struct Net *n);
static unsigned wifiAddress(void) {
    struct Net *l = 0; unsigned ip = 0; if (getifaddrs(&l)) return 0;
    for (struct Net *n = l; n; n = n->next) if (n->addr && n->addr->family == 2 && (n->flags & 0x41) == 0x41 && !strncmp(n->name, "en", 2) && (n->addr->ip & 0xffff) != 0xfea9) { if (!ip || !strcmp(n->name, "en0")) ip = n->addr->ip; }
    freeifaddrs(l); return ip;
}
static int openDoor(unsigned ip, unsigned short *port) {
    int s = socket(2, 1, 0); if (s < 0) return -1;
    struct Addr a = { 16, 2, 0, ip, { 0 } }; unsigned n = 16; if (bind(s, &a, 16) || listen(s, 16) || getsockname(s, &a, &n)) { close(s); return -1; }
    *port = (unsigned short)(a.port >> 8 | a.port << 8); return s;
}
static NSString *percent(NSString *t) { NSMutableString *o = [NSMutableString new]; for (const unsigned char *c = (const unsigned char*)[t UTF8String]; *c; c++) { if ((*c >= '0' && *c <= '9') || (*c >= 'A' && *c <= 'Z') || (*c >= 'a' && *c <= 'z') || *c == '.' || *c == '-' || *c == '_') [o appendFormat:@"%c", *c]; else [o appendFormat:@"%%%02X", *c]; } return o; }
static NSString *escaped(NSString *t) { t = [t stringByReplacingOccurrencesOfString:@"&" withString:@"&amp;"]; t = [t stringByReplacingOccurrencesOfString:@"<" withString:@"&lt;"]; t = [t stringByReplacingOccurrencesOfString:@">" withString:@"&gt;"]; return [t stringByReplacingOccurrencesOfString:@"\"" withString:@"&quot;"]; }
static NSString *mimeOf(NSString *p) {
    NSString *t = [@{ @"jpg": @"image/jpeg", @"jpeg": @"image/jpeg", @"png": @"image/png", @"gif": @"image/gif", @"heic": @"image/heic", @"webp": @"image/webp", @"mp4": @"video/mp4", @"m4v": @"video/mp4", @"mov": @"video/quicktime", @"mp3": @"audio/mpeg", @"m4a": @"audio/mp4", @"wav": @"audio/wav", @"pdf": @"application/pdf" } objectForKey:[[p pathExtension] lowercaseString]]; return t ? t : @"application/octet-stream";
}
static NSString *sharePage(NSArray *l, NSString *token) {
    NSMutableString *o = [NSMutableString new]; [o appendString:@"<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1,viewport-fit=cover'><title>Lost Island</title><style>body{margin:0;padding:24px 20px 40px;background:#000;color:#fff;font:17px -apple-system,sans-serif;text-align:center}h1{font-size:22px;margin:8px 0 24px}.f{background:#1c1c1e;border-radius:28px;padding:18px;margin:0 auto 18px;max-width:520px}img,video{width:100%;border-radius:16px;display:block}p{margin:14px 0 4px;font-weight:600;overflow-wrap:anywhere}small{color:#98989f;display:block;font-size:14px}a{display:inline-block;margin-top:14px;padding:13px 26px;border-radius:999px;background:#fff;color:#000;text-decoration:none;font-weight:600}a.k{background:#3a3a3c;color:#fff}.o{display:none;position:fixed;inset:0;background:#000;overflow:auto;padding:24px 18px 40px;box-sizing:border-box}.o:target{display:block}.o img{max-width:640px;margin:0 auto}.o p{font-size:19px;margin:20px auto 6px;max-width:460px}</style><h1>Lost Island</h1>"];
    for (NSUInteger i = 0; i < [l count]; i++) {
        NSString *p = [l objectAtIndex:i], *m = mimeOf(p), *u = [NSString stringWithFormat:@"/%@/%d", token, (int)i]; [o appendString:@"<div class=f>"]; BOOL pic = [m hasPrefix:@"image"];
        if (pic) [o appendFormat:@"<img src='%@' alt=''>", u]; else if ([m hasPrefix:@"video"]) [o appendFormat:@"<video controls playsinline preload=metadata src='%@'></video>", u];
        BOOL film = [m hasPrefix:@"video"]; [o appendFormat:@"<p>%@</p><small>%@</small>", escaped([p lastPathComponent]), sizeText(fileSize(p))];
        if (pic || film) [o appendFormat:@"<a href='#s%d'>%@</a></div><div class=o id=s%d>", (int)i, T(@"Salva in galleria", @"Save to Photos"), (int)i];
        if (pic) [o appendFormat:@"<p>%@</p><small>%@</small><br><img src='%@' alt=''>", T(@"Tieni premuta la foto", @"Touch and hold the photo"), T(@"poi scegli “Salva in Foto”", @"then choose “Save to Photos”"), u];
        else if (film) [o appendFormat:@"<p>%@</p><small>%@</small>", T(@"Scarica il video e aprilo da File", @"Download the video and open it in Files"), T(@"poi tocca Condividi e “Salva video”", @"then tap Share and “Save Video”")];
        [o appendFormat:@"<a %@ href='%@' download>%@</a>", pic ? @"class=k" : @"", u, pic ? T(@"Scarica come file", @"Download as a file") : T(@"Scarica", @"Download")]; if (pic || film) [o appendFormat:@"<br><a class=k href='#'>%@</a>", T(@"Indietro", @"Back")]; [o appendString:@"</div>"];
    } return o;
}
#endif
