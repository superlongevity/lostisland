static void brief(CALayer *l, NSString *path, double a, double b, double time, NSString *curve) {
    id m = [CABasicAnimation animationWithKeyPath:path]; [m setFromValue:[NSNumber numberWithDouble:a]]; [m setToValue:[NSNumber numberWithDouble:b]]; [m setDuration:time]; [m setTimingFunction:[CAMediaTimingFunction functionWithName:curve]]; [l addAnimation:m forKey:[@"brief " stringByAppendingString:path]];
}
static CALayer *reef(NSSize s, CGFloat top, int crowd, BOOL still) {
    CALayer *all = [CALayer layer], *sea = [CALayer layer]; [all setFrame:R(0, 0, s.width, s.height)]; [all setCornerRadius:43]; [all setMasksToBounds:YES]; [sea setFrame:R(0, 0, s.width, top + 12)]; [sea setMasksToBounds:YES]; [all addSublayer:sea];
    CAGradientLayer *g = [CAGradientLayer layer]; NSPoint a = { .5, 0 }, b = { .5, 1 }; [g setFrame:R(0, 0, s.width, top - 12)]; [g setStartPoint:a]; [g setEndPoint:b]; [g setColors:@[ (id)[RGB(70, 34, 170, .5) CGColor], (id)[RGB(24, 40, 150, .34) CGColor], (id)[RGB(0, 60, 120, 0) CGColor] ]]; [sea addSublayer:g];
    double w = s.width, h = top * 1.5; CALayer *z[] = { haze(200, 50, 255, w * .22, top * .22, w * .7, h, .42), haze(0, 190, 220, w * .8, top * .25, w * .7, h, .34), haze(255, 70, 130, w * .52, 0, w * .6, h * .8, .3) };
    for (int i = 0; i < 3; i++) { [sea addSublayer:z[i]]; if (!still) { double x = w * (i == 0 ? .22 : i == 1 ? .8 : .52); sway(z[i], @"position.x", x - 34, x + 34, 7 + i * 2.1, YES); } }
    CALayer *deep = sprite(@"deep", R(0, top - 118, 1400, 130)), *mid = sprite(@"mid", R(0, top - 124, 1400, 130)); [sea addSublayer:deep]; [sea addSublayer:mid]; [mid setOpacity:.7];
    if (!still) { sway(deep, @"position.x", 700, 0, 44, NO); sway(deep, @"position.y", top - 55, top - 51, 4.7, YES); sway(mid, @"position.x", 0, 700, 58, NO); }
    for (int i = 0; i < 6 && !still && crowd < 9; i++) { double x = w * (.08 + (i * 37 % 100) * .0088), k = 4 + i * 3 % 5, d = 5 + i * 1.3; CALayer *o = haze(190, 225, 255, x, 0, k * 2, k * 2, .7); [sea addSublayer:o]; sway(o, @"position.y", -4, top - 20, d, NO); sway(o, @"opacity", .7, 0, d, NO); }
    return all;
}
@interface Cross : NSView @end
@implementation Cross
- (void)drawRect:(NSRect)r { [RGB(255, 255, 255, .92) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(.5, .5, 17, 17) xRadius:8.5 yRadius:8.5] fill]; glyphIn('x', 9, 9, .7, ink()); }
@end
#define SKY_H 84
static void drift(CALayer *l, double a, double b, double time) { sway(l, @"position.x", a, b, time, NO); }
static void travel(CALayer *l, NSString *path, double a, double b, double time) {
    id m = [CABasicAnimation animationWithKeyPath:path]; [m setFromValue:[NSNumber numberWithDouble:a]]; [m setToValue:[NSNumber numberWithDouble:b]]; [m setDuration:time]; [m setFillMode:@"both"]; [m setRemovedOnCompletion:NO]; [l addAnimation:m forKey:path];
}
static CALayer *dusk(NSSize s, CGFloat base, CGFloat top, BOOL sea, double part, double rest, BOOL still) {
    CALayer *all = [CALayer layer], *sky = [CALayer layer]; double w = s.width, hz = base + (sea ? 26 : -12), a = top - hz - 22, b = -22; [all setFrame:R(0, 0, w, s.height)]; [all setCornerRadius:43]; [all setMasksToBounds:YES]; [sky setFrame:R(0, hz, w, s.height - hz)]; [sky setMasksToBounds:YES]; [all addSublayer:sky];
    CAGradientLayer *veil = [CAGradientLayer layer]; NSPoint v0 = { .5, 0 }, v1 = { .5, 1 }; [veil setFrame:R(0, 0, w, s.height - hz)]; [veil setStartPoint:v0]; [veil setEndPoint:v1]; [veil setColors:@[ (id)[RGB(0, 0, 0, 0) CGColor], (id)[RGB(0, 0, 0, 1) CGColor] ]]; [veil setLocations:@[ @0, [NSNumber numberWithDouble:16 / (s.height - hz)] ]]; [sky setMask:veil];
    part = part < 0 ? 0 : part > 1 ? 1 : part; BOOL go = rest > 0 && !still; double y = a + (b - a) * part, dark = part * part;
    CALayer *night = haze(70, 60, 255, w / 2, 0, w * 1.3, 170, .62), *warm = haze(255, 60, 120, w / 2, 0, w * .95, 120, .6); [sky addSublayer:night]; [sky addSublayer:warm];
    [night setOpacity:.3 + .7 * part]; [warm setOpacity:1 - .55 * dark]; if (go) { travel(night, @"opacity", .3 + .7 * part, 1, rest); travel(warm, @"opacity", 1 - .55 * dark, .45, rest); }
    for (int i = 0; i < 11; i++) { double z = 3 + i * 5 % 4, x = w * (.05 + (i * 41 % 100) * .0092), h = 14 + i * 29 % 44; CALayer *star = haze(225, 230, 255, x, h, z * 1.6, z * 1.6, 1); [star setOpacity:dark * .95]; [sky addSublayer:star]; if (go) travel(star, @"opacity", dark * .95, .95, rest); else if (!still && part >= 1) sway(star, @"opacity", .35, 1, 1.3 + i * .27, YES); }
    CALayer *sun = [CALayer layer]; NSPoint c = { w / 2, y }, p = { .5, 0 }, q = { .5, 1 }; [sun setBounds:R(0, 0, 260, 130)]; [sun setPosition:c]; [sun addSublayer:haze(255, 130, 70, 130, 65, 260, 130, .75)];
    CAGradientLayer *disc = [CAGradientLayer layer]; [disc setFrame:R(112, 47, 36, 36)]; [disc setCornerRadius:18]; [disc setMasksToBounds:YES]; [disc setStartPoint:p]; [disc setEndPoint:q]; [disc setColors:@[ (id)[RGB(255, 62, 128, 1) CGColor], (id)[RGB(255, 150, 80, 1) CGColor], (id)[RGB(255, 222, 130, 1) CGColor] ]]; [sun addSublayer:disc]; [sky addSublayer:sun]; if (go) travel(sun, @"position.y", y, b, rest);
    if (!sea) return all;
    CALayer *deep = sprite(@"deep", R(0, hz - 92, 1400, 130)), *glint = haze(255, 120, 110, w / 2, hz - 12, 190, 44, .7), *mid = sprite(@"mid", R(0, hz - 101, 1400, 130)), *near = sprite(@"near", R(0, hz - 111, 1400, 130)); [all addSublayer:deep]; [all addSublayer:glint]; [all addSublayer:mid]; [all addSublayer:near]; [glint setOpacity:1 - .7 * part];
    if (!still) { drift(deep, 700, 0, 46); drift(mid, 0, 700, 37); drift(near, 700, 0, 25); sway(deep, @"position.y", hz - 28, hz - 24, 4.7, YES); sway(near, @"position.y", hz - 48, hz - 43, 3.3, YES); if (go) travel(glint, @"opacity", 1 - .7 * part, .3, rest); sway(glint, @"transform.scale.x", .8, 1.15, 2.3, YES); }
    return all;
}
static CALayer *pool(NSSize s, BOOL still) {
    CALayer *all = reef(s, s.height - 14, 9, still); double w = s.width;
    for (int i = 0; i < 9; i++) {
        double z = 12 + i * 7 % 5 * 5, x = i % 2 ? w - 5 - i * 11 % 26 : 5 + i * 13 % 26, d = 7 + i * 5 % 7 * 1.1, y = s.height * (.08 + i * 37 % 100 * .0085); CALayer *o = sprite(@"bubble", R(x - z / 2, y - z / 2, z, z)); [all addSublayer:o]; if (still) continue;
        id m = [CABasicAnimation animationWithKeyPath:@"position.y"]; [m setFromValue:[NSNumber numberWithDouble:-z]]; [m setToValue:[NSNumber numberWithDouble:s.height + z]]; [m setDuration:d]; [m setRepeatCount:1e9]; [m setTimeOffset:fmod(CACurrentMediaTime() + i * 1.7, d)]; [o addAnimation:m forKey:@"rise"]; sway(o, @"position.x", x - 4, x + 4, 1.7 + i * .23, YES);
    }
    return all;
}
@interface Pearl : Chip { @public CALayer *skin; } @end
@implementation Pearl
- (void)drawRect:(NSRect)r {}
- (NSView*)hitTest:(NSPoint)p { return [super hitTest:p] ? self : nil; }
- (void)build:(NSColor*)c at:(int)i still:(BOOL)still {
    NSSize s = [self bounds].size; double z = s.width, e = z * .1; NSView *h = [[NSView alloc] initWithFrame:R(0, 0, z, s.height)]; CALayer *base = [CALayer layer], *dye = [CALayer layer]; NSPoint m = { z / 2, s.height / 2 };
    skin = [CALayer layer]; [skin setBounds:R(0, 0, z, z)]; [skin setPosition:m]; [dye setFrame:R(e, e, z - e * 2, z - e * 2)]; [dye setCornerRadius:(z - e * 2) / 2]; [dye setBackgroundColor:[c CGColor]]; [skin addSublayer:dye]; [skin addSublayer:sprite(@"bubble", R(0, 0, z, z))]; [base addSublayer:skin]; [h setLayer:base]; [h setWantsLayer:YES]; [self addSubview:h];
    if (!still) sway(skin, @"position.y", s.height / 2 - 1.8, s.height / 2 + 1.8, 2.3 + i * .29, YES);
}
- (void)mouseEntered:(id)e { [skin setValue:@1.07 forKeyPath:@"transform.scale"]; }
- (void)mouseExited:(id)e { [skin setValue:@1 forKeyPath:@"transform.scale"]; }
@end
