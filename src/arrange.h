@interface Arrange : NSView { @public __unsafe_unretained Island *owner; char vis[8], out[8], held; double px[7], py[7], wide; NSPoint hand, grip; BOOL placed, moved; NSTimer *clock; } @end
@implementation Arrange
- (int)slot:(char)c { const char *k = "ptcmbqd"; int i = 0; while (i < 6 && k[i] != c) i++; return i; }
- (double)widthOf:(const char*)l { double w = 36; for (; *l; l++) w += [owner wide:*l] + 8; return w; }
- (double)gap:(int)n { return n > 5 ? 74 : 78; }
- (NSPoint)goal:(char)c {
    NSSize s = [self bounds].size; int n = (int)strlen(vis); NSPoint p = { 0, 0 };
    double x = (s.width - [self widthOf:vis]) / 2 + 22; for (int i = 0; i < n; i++) { double w = [owner wide:vis[i]]; if (vis[i] == c) { p.x = x + w / 2; p.y = s.height - 32; return p; } x += w + 8; }
    for (int i = 0; i < (int)strlen(out); i++) if (out[i] == c) { p.x = s.width / 2 + (i - (strlen(out) - 1) / 2.0) * [self gap:(int)strlen(out)]; p.y = 46; }
    return p;
}
- (void)load:(const char*)v {
    int a = 0, b = 0; for (; v[a] && a < 7; a++) vis[a] = v[a]; vis[a] = 0; for (const char *c = [owner kinds]; *c; c++) if (!strchr(vis, *c)) out[b++] = *c; out[b] = 0;
    if (!placed) { placed = YES; wide = [self widthOf:vis]; for (const char *c = [owner kinds]; *c; c++) { NSPoint p = [self goal:*c]; int i = [self slot:*c]; px[i] = p.x; py[i] = p.y; } } else [self stir];
    [self setNeedsDisplay:YES];
}
- (void)stir { if (clock) return; clock = [NSTimer timerWithTimeInterval:1 / 60.0 target:self selector:@selector(glide) userInfo:nil repeats:YES]; [[NSRunLoop mainRunLoop] addTimer:clock forMode:kCFRunLoopCommonModes]; }
- (void)glide {
    BOOL busy = held != 0; double w = [self widthOf:vis]; if (w - wide > .3 || wide - w > .3) { wide += (w - wide) * .28; busy = YES; } else wide = w;
    for (const char *c = [owner kinds]; *c; c++) { int i = [self slot:*c]; NSPoint p = [self goal:*c]; if (*c == held) { p.x = hand.x - grip.x; p.y = hand.y - grip.y; } double k = *c == held ? .75 : .28, dx = p.x - px[i], dy = p.y - py[i]; if (dx * dx + dy * dy > .1) { px[i] += dx * k; py[i] += dy * k; busy = YES; } else { px[i] = p.x; py[i] = p.y; } }
    [self setNeedsDisplay:YES]; if (!busy || ![self window]) { [clock invalidate]; clock = nil; }
}
- (void)drawRect:(NSRect)r {
    NSSize s = [self bounds].size; double x = (s.width - wide) / 2; NSColor *w = [NSColor whiteColor];
    [RGB(0, 0, 0, 1) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(x, s.height - 64, wide, 64) xRadius:32 yRadius:32] fill];
    [RGB(128, 128, 128, strchr(out, held ? held : '.') ? .3 : .16) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(0, 0, s.width, 100) xRadius:22 yRadius:22] fill];
    text(T(@"Fuori dall’isola", @"Off the island"), font(11, .23), [NSColor secondaryLabelColor], s.width / 2, 86, 1); if (!out[0]) text(T(@"Trascina qui le icone che non usi", @"Drag icons you don’t use here"), font(12, 0), [NSColor secondaryLabelColor], s.width / 2, 44, 1);
    NSArray *names = @[ T(@"Batteria", @"Battery"), @"Timer", T(@"Calcolatrice", @"Calculator"), @"Screenshot", T(@"Bottiglia", @"Bottle"), @"QR code", @"Design" ];
    for (int pass = 0; pass < 2; pass++) for (const char *c = [owner kinds]; *c; c++) {
        if ((*c == held) != pass) continue;
        int i = [self slot:*c]; double z = *c == held ? 21 : 18; double h = [owner wide:*c] / 2 + z - 18; [RGB(50, 50, 53, 1) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(px[i] - h, py[i] - z, h * 2, z * 2) xRadius:z yRadius:z] fill]; if (*c == 'p') pill(px[i] - h + z - 18, py[i], owner->bat); else glyphIn(*c, px[i], py[i], 1, w);
        if (*c != held && strchr(out, *c)) text([names objectAtIndex:i], font(10.5, 0), [NSColor secondaryLabelColor], px[i], py[i] - 29, 1);
    }
}
- (BOOL)acceptsFirstMouse:(id)e { return YES; }
- (void)take:(char)c { char *l[] = { vis, out }; for (int k = 0; k < 2; k++) { char *p = strchr(l[k], c); if (p) while ((p[0] = p[1])) p++; } }
- (void)put:(char)c in:(char*)l at:(int)i { int n = (int)strlen(l); if (i < 0) i = 0; if (i > n) i = n; for (int k = n; k >= i; k--) l[k + 1] = l[k]; l[i] = c; }
- (void)mouseDown:(NSEvent*)e {
    hand = [self convertPoint:[e locationInWindow] fromView:nil]; held = 0; moved = NO;
    for (const char *c = [owner kinds]; *c; c++) { int i = [self slot:*c]; double x = hand.x - px[i], y = hand.y - py[i]; if (x * x < [owner wide:*c] * [owner wide:*c] / 4 + 20 && y * y < 400) { held = *c; grip.x = x; grip.y = y; } }
    if (!held) return;
    if ([e clickCount] == 2) { char c = held; held = 0; BOOL on = strchr(vis, c) != 0; if (on && strlen(vis) < 2) return; [self take:c]; [self put:c in:on ? out : vis at:9]; [owner setOrder:vis]; }
    [self stir];
}
- (void)mouseDragged:(NSEvent*)e {
    if (!held) return;
    hand = [self convertPoint:[e locationInWindow] fromView:nil]; moved = YES; NSSize s = [self bounds].size; BOOL on = strchr(vis, held) != 0, up = hand.y > 112;
    if (!up && on && strlen(vis) < 2) { [self setNeedsDisplay:YES]; return; }
    [self take:held]; int n = (int)strlen(up ? vis : out); double x = hand.x - grip.x;
    if (up) {
        double w = [owner wide:held], a = (s.width - [self widthOf:vis] - w - 8) / 2 + 22 + w / 2, best = 1e9; int at = 0;
        for (int i = 0; i <= n; i++) { double d = x > a ? x - a : a - x; if (d < best) { best = d; at = i; } if (i < n) a += [owner wide:vis[i]] + 8; }
        [self put:held in:vis at:at];
    }
    else { double a = s.width / 2 - (n + 1) * [self gap:n + 1] / 2; [self put:held in:out at:x < a ? 0 : (int)((x - a) / [self gap:n + 1])]; }
    [self stir];
}
- (void)mouseUp:(NSEvent*)e { if (!held) return; held = 0; if (moved) [owner setOrder:vis]; [self stir]; }
@end

