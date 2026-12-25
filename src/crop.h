extern void *CGImageSourceCreateWithURL(void *u, void *o); extern void *CGImageSourceCopyPropertiesAtIndex(void *s, unsigned long i, void *o); extern void *CGImageSourceCreateThumbnailAtIndex(void *s, unsigned long i, void *o);
extern void *CGImageDestinationCreateWithURL(void *u, void *type, unsigned long n, void *o); extern void CGImageDestinationAddImage(void *d, void *i, void *p); extern _Bool CGImageDestinationFinalize(void *d);
extern void *CGImageCreateWithImageInRect(void *i, NSRect r); extern unsigned long CGImageGetWidth(void *i); extern unsigned long CGImageGetHeight(void *i); extern void CFRelease(void *o);
static void *upright(NSString *p, int max, double *w, double *h) {
    void *s = CGImageSourceCreateWithURL((__bridge void*)[NSURL fileURLWithPath:p], 0); if (!s) return 0;
    if (w) {
        NSDictionary *d = (__bridge_transfer NSDictionary*)CGImageSourceCopyPropertiesAtIndex(s, 0, 0); double a = [[d objectForKey:@"PixelWidth"] doubleValue], b = [[d objectForKey:@"PixelHeight"] doubleValue];
        BOOL turn = [[d objectForKey:@"Orientation"] intValue] >= 5; *w = turn ? b : a; *h = turn ? a : b;
    }
    void *i = CGImageSourceCreateThumbnailAtIndex(s, 0, (__bridge void*)@{ @"kCGImageSourceCreateThumbnailFromImageAlways": @YES, @"kCGImageSourceCreateThumbnailWithTransform": @YES, @"kCGImageSourceThumbnailMaxPixelSize": [NSNumber numberWithInt:max] });
    CFRelease(s); return i;
}
static double atMost(double a, double b) { return a < b ? a : b; }
static double atLeast(double a, double b) { return a > b ? a : b; }

@interface Crop : NSView { @public NSString *path; NSImage *pic; double iw, ih, ratio; NSRect f, sel, old; NSPoint from, pin; int grab; } @end
@implementation Crop
- (BOOL)load:(NSString*)p {
    void *i = upright(p, 1200, &iw, &ih); if (!i) return NO;
    if (iw < 1 || ih < 1) { iw = CGImageGetWidth(i); ih = CGImageGetHeight(i); }
    path = p; pic = [[NSImage alloc] initWithCGImage:i size:S(iw, ih)]; CFRelease(i);
    NSSize s = [self bounds].size; double k = atMost((s.width - 16) / iw, (s.height - 40) / ih); f = R((s.width - iw * k) / 2, 32 + (s.height - 40 - ih * k) / 2, iw * k, ih * k); sel = f; return YES;
}
- (void)fit:(double)q {
    ratio = q; if (q > 0) { double w = atMost(f.size.width, f.size.height * q), h = w / q; sel = R(f.origin.x + (f.size.width - w) / 2, f.origin.y + (f.size.height - h) / 2, w, h); }
    [self setNeedsDisplay:YES];
}
- (NSRect)pixels {
    double k = iw / f.size.width; long w = (long)(sel.size.width * k + .5), h = ratio > 0 ? (long)(w / ratio + .5) : (long)(sel.size.height * k + .5); if (w > iw) w = (long)iw; if (h > ih) h = (long)ih; if (w < 1) w = 1; if (h < 1) h = 1;
    long x = (long)((sel.origin.x - f.origin.x) * k + .5), y = (long)((f.origin.y + f.size.height - sel.origin.y - sel.size.height) * k + .5); if (x + w > iw) x = (long)iw - w; if (y + h > ih) y = (long)ih - h; return R(x < 0 ? 0 : x, y < 0 ? 0 : y, w, h);
}
- (void)drawRect:(NSRect)r {
    [pic drawInRect:f]; double x = sel.origin.x, y = sel.origin.y, w = sel.size.width, h = sel.size.height, X = f.origin.x, Y = f.origin.y, W = f.size.width, H = f.size.height;
    [RGB(0, 0, 0, .62) setFill]; NSRectFillUsingOperation(R(X, Y, W, y - Y), 2); NSRectFillUsingOperation(R(X, y + h, W, Y + H - y - h), 2); NSRectFillUsingOperation(R(X, y, x - X, h), 2); NSRectFillUsingOperation(R(x + w, y, X + W - x - w, h), 2);
    [RGB(255, 255, 255, .35) setFill]; for (int i = 1; i < 3; i++) { NSRectFillUsingOperation(R(x + w * i / 3, y, .5, h), 2); NSRectFillUsingOperation(R(x, y + h * i / 3, w, .5), 2); }
    [[NSColor whiteColor] setStroke]; NSBezierPath *b = [NSBezierPath bezierPathWithRoundedRect:R(x, y, w, h) xRadius:0 yRadius:0]; [b setLineWidth:1.5]; [b stroke];
    [[NSColor whiteColor] setFill]; for (int i = 0; i < 4; i++) [[NSBezierPath bezierPathWithRoundedRect:R(x + (i & 1 ? w : 0) - 5, y + (i & 2 ? h : 0) - 5, 10, 10) xRadius:5 yRadius:5] fill];
    NSRect p = [self pixels]; text([NSString stringWithFormat:@"%d × %d px", (int)p.size.width, (int)p.size.height], digits(12, .23), soft(), [self bounds].size.width / 2, 12, 1);
}
- (BOOL)acceptsFirstMouse:(id)e { return YES; }
- (void)mouseDown:(NSEvent*)e {
    NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil]; from = p; old = sel; grab = 0; double x = sel.origin.x, y = sel.origin.y, w = sel.size.width, h = sel.size.height;
    for (int i = 0; i < 4 && !grab; i++) { double a = p.x - x - (i & 1 ? w : 0), b = p.y - y - (i & 2 ? h : 0); if (a > -13 && a < 13 && b > -13 && b < 13) { grab = 1; pin.x = i & 1 ? x : x + w; pin.y = i & 2 ? y : y + h; } }
    if (grab) return;
    BOOL ix = p.x > x && p.x < x + w, iy = p.y > y && p.y < y + h;
    if (ratio <= 0 && iy && p.x > x - 9 && p.x < x + 9) grab = 2; else if (ratio <= 0 && iy && p.x > x + w - 9 && p.x < x + w + 9) grab = 3;
    else if (ratio <= 0 && ix && p.y > y - 9 && p.y < y + 9) grab = 4; else if (ratio <= 0 && ix && p.y > y + h - 9 && p.y < y + h + 9) grab = 5;
    else if (ix && iy) grab = 6; else if (p.x >= f.origin.x && p.x <= f.origin.x + f.size.width && p.y >= f.origin.y && p.y <= f.origin.y + f.size.height) { grab = 1; pin = p; }
}
- (void)mouseDragged:(NSEvent*)e {
    if (!grab) return;
    double X = f.origin.x, Y = f.origin.y, XX = X + f.size.width, YY = Y + f.size.height; NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil]; double dx = p.x - from.x, dy = p.y - from.y; p.x = atLeast(X, atMost(XX, p.x)); p.y = atLeast(Y, atMost(YY, p.y));
    double l = old.origin.x, b = old.origin.y, r = l + old.size.width, t = b + old.size.height;
    if (grab == 6) { sel.origin.x = atLeast(X, atMost(XX - old.size.width, l + dx)); sel.origin.y = atLeast(Y, atMost(YY - old.size.height, b + dy)); }
    else if (grab == 1) {
        double w = p.x - pin.x, h = p.y - pin.y; BOOL right = w >= 0, up = h >= 0; if (!right) w = -w; if (!up) h = -h;
        if (ratio > 0) { w = atMost(atLeast(w, h * ratio), atMost(right ? XX - pin.x : pin.x - X, (up ? YY - pin.y : pin.y - Y) * ratio)); h = w / ratio; }
        if (w < 12 || h < 12) return;
        sel = R(right ? pin.x : pin.x - w, up ? pin.y : pin.y - h, w, h);
    } else {
        if (grab == 2) l = atMost(p.x, r - 12); else if (grab == 3) r = atLeast(p.x, l + 12); else if (grab == 4) b = atMost(p.y, t - 12); else t = atLeast(p.y, b + 12);
        sel = R(l, b, r - l, t - b);
    }
    [self setNeedsDisplay:YES];
}
@end
static NSString *cropped(NSString *p, NSRect r, double iw, double ih) {
    void *i = upright(p, 40000, 0, 0); if (!i) return nil;
    double a = CGImageGetWidth(i) / iw, b = CGImageGetHeight(i) / ih; if (a < .999 || b < .999 || a > 1.001 || b > 1.001) r = R((long)(r.origin.x * a), (long)(r.origin.y * b), (long)(r.size.width * a), (long)(r.size.height * b));
    NSString *e = [[p pathExtension] lowercaseString]; BOOL jpg = [@[ @"jpg", @"jpeg", @"heic", @"heif" ] containsObject:e], tif = [e hasPrefix:@"tif"];
    NSString *out = outputFor(p, T(@" ritagliato", @" cropped"), jpg ? @"jpg" : tif ? @"tiff" : @"png"); void *c = CGImageCreateWithImageInRect(i, r); CFRelease(i); if (!c) return nil;
    void *d = CGImageDestinationCreateWithURL((__bridge void*)[NSURL fileURLWithPath:out], (__bridge void*)(jpg ? @"public.jpeg" : tif ? @"public.tiff" : @"public.png"), 1, 0); BOOL ok = NO;
    if (d) { CGImageDestinationAddImage(d, c, (__bridge void*)@{ @"kCGImageDestinationLossyCompressionQuality": [NSNumber numberWithDouble:.95] }); ok = CGImageDestinationFinalize(d); CFRelease(d); }
    CFRelease(c); return ok ? out : nil;
}
