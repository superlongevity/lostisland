extern double fmod(double a, double b);
static id artFile(NSString *n) { return (__bridge_transfer id)upright([[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:[NSString stringWithFormat:@"Contents/Resources/%@.png", n]], 1000, 0, 0); }
static id art(NSString *n) { NSString *k = [@"art " stringByAppendingString:n]; id i = [store() objectForKey:k]; if (!i) { i = artFile(n); if (i) [store() setObject:i forKey:k]; } return i; }
static void sway(CALayer *l, NSString *path, double a, double b, double time, BOOL back) {
    id m = [CABasicAnimation animationWithKeyPath:path]; [m setFromValue:[NSNumber numberWithDouble:a]]; [m setToValue:[NSNumber numberWithDouble:b]]; [m setDuration:time]; [m setAutoreverses:back]; [m setRepeatCount:1e9]; [m setTimeOffset:fmod(CACurrentMediaTime(), back ? time * 2 : time)];
    if (back) [m setTimingFunction:[CAMediaTimingFunction functionWithName:@"easeInEaseOut"]]; [l addAnimation:m forKey:path];
}
static void once(CALayer *l, NSString *path, double a, double b, double time, NSString *curve) {
    id m = [CABasicAnimation animationWithKeyPath:path]; [m setFromValue:[NSNumber numberWithDouble:a]]; [m setToValue:[NSNumber numberWithDouble:b]]; [m setDuration:time]; [m setFillMode:@"both"]; [m setRemovedOnCompletion:NO]; [m setTimingFunction:[CAMediaTimingFunction functionWithName:curve]]; [l addAnimation:m forKey:[@"once " stringByAppendingString:path]];
}
static CALayer *haze(int r, int g, int b, CGFloat x, CGFloat y, CGFloat w, CGFloat h, CGFloat a) {
    CAGradientLayer *l = [CAGradientLayer layer]; [l setType:@"radial"]; NSPoint c = { .5, .5 }, e = { 1, 1 }; [l setStartPoint:c]; [l setEndPoint:e]; [l setFrame:R(x - w / 2, y - h / 2, w, h)];
    [l setColors:@[ (id)[RGB(r, g, b, a) CGColor], (id)[RGB(r, g, b, a * .42) CGColor], (id)[RGB(r, g, b, a * .1) CGColor], (id)[RGB(r, g, b, 0) CGColor] ]]; [l setLocations:@[ @0, [NSNumber numberWithDouble:.35], [NSNumber numberWithDouble:.7], @1 ]]; return l;
}
static CALayer *sprite(NSString *n, NSRect f) { CALayer *l = [CALayer layer]; [l setContents:art(n)]; [l setFrame:f]; return l; }
static CALayer *dream(NSSize s, int step, BOOL still) {
    CALayer *all = [CALayer layer]; [all setFrame:R(0, 0, s.width, s.height)]; [all setCornerRadius:43]; [all setMasksToBounds:YES]; double w = s.width, k = w / 500;
    CALayer *h[] = { haze(60, 70, 255, 90 * k, 60, 400, 240, .5), haze(210, 60, 255, 250 * k, 86, 360, 210, .45), haze(255, 90, 70, 410 * k, 60, 380, 230, .45), haze(0, 210, 210, 330 * k, 20, 420, 170, .4) };
    for (int i = 0; i < 4; i++) { [all addSublayer:h[i]]; if (!still) { double x = (i == 0 ? 90 : i == 1 ? 250 : i == 2 ? 410 : 330) * k; sway(h[i], @"position.x", x - 45, x + 45, 7 + i * 2.3, YES); sway(h[i], @"opacity", .65, 1, 4.1 + i * 1.3, YES); } }
    CALayer *deep = sprite(@"deep", R(0, 20, 1000, 130)), *mid = sprite(@"mid", R(0, -14, 1000, 130)), *near = sprite(@"near", R(0, -46, 1000, 130));
    [all addSublayer:deep]; if (!still) { sway(deep, @"position.x", 500, 0, 38, NO); sway(deep, @"position.y", 82, 89, 4.7, YES); }
    CALayer *b = [CALayer layer]; double by = step == 1 ? 34 : 82; NSPoint at = { w / 2, by }; [b setBounds:R(0, 0, 188, 242)]; [b setPosition:at]; [b addSublayer:sprite(@"glow", R(0, 0, 188, 242))]; [b addSublayer:sprite(@"bottle", R(47, 47, 94, 148))];
    [b setValue:[NSNumber numberWithDouble:1.08] forKeyPath:@"transform.rotation.z"]; if (step == 1) [b setOpacity:.35]; [all addSublayer:b];
    if (!still) {
        if (step == 3) { once(b, @"position.y", by, -40, 2.1, @"easeIn"); once(b, @"opacity", 1, 0, 2.1, @"easeIn"); once(b, @"transform.rotation.z", 1.08, .45, 2.1, @"easeInEaseOut"); once(b, @"transform.scale", 1, .72, 2.1, @"easeIn"); }
        else {
            sway(b, @"transform.rotation.z", 1.01, 1.15, 3.7, YES);
            if (step == 2) { once(b, @"position.y", -40, by, 1.8, @"easeOut"); once(b, @"opacity", 0, 1, 1.4, @"easeOut"); } else sway(b, @"position.y", by - 5, by + 6, 2.9, YES);
        }
    }
    for (int i = 0; i < 7 && !still; i++) { double x = w / 2 + (i * 53 % 190) - 95, z = 5 + i * 3 % 7; CALayer *o = haze(190, 225, 255, x, 0, z * 2, z * 2, .8); [all addSublayer:o]; double d = step == 3 ? 1.6 + i * .22 : 6 + i * 1.1; sway(o, @"position.y", 6, 128, d, NO); sway(o, @"opacity", .75, 0, d, NO); sway(o, @"position.x", x - 5, x + 5, 1.6 + i * .3, YES); }
    [all addSublayer:mid]; [all addSublayer:near]; if (!still) { sway(mid, @"position.x", 500, 0, 27, NO); sway(mid, @"position.y", 48, 54, 3.9, YES); sway(near, @"position.x", 500, 0, 19, NO); sway(near, @"position.y", 16, 22, 3.1, YES); }
    if (step == 3 && !still) { CALayer *f = haze(255, 190, 230, w / 2, 74, 340, 150, .85); [all addSublayer:f]; once(f, @"transform.scale", .2, 1.7, 1.9, @"easeOut"); once(f, @"opacity", .9, 0, 1.9, @"easeOut"); }
    return all;
}
