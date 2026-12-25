static void brief(CALayer *l, NSString *path, double a, double b, double time, NSString *curve) {
    id m = [CABasicAnimation animationWithKeyPath:path]; [m setFromValue:[NSNumber numberWithDouble:a]]; [m setToValue:[NSNumber numberWithDouble:b]]; [m setDuration:time]; [m setTimingFunction:[CAMediaTimingFunction functionWithName:curve]]; [l addAnimation:m forKey:[@"brief " stringByAppendingString:path]];
}
static CALayer *reef(NSSize s, CGFloat top, int crowd, BOOL still) {
    CALayer *all = [CALayer layer], *sea = [CALayer layer]; [all setFrame:R(0, 0, s.width, s.height)]; [all setCornerRadius:43]; [all setMasksToBounds:YES]; [sea setFrame:R(0, 0, s.width, top)]; [sea setMasksToBounds:YES]; [all addSublayer:sea];
    CAGradientLayer *g = [CAGradientLayer layer]; NSPoint a = { .5, 0 }, b = { .5, 1 }; [g setFrame:R(0, 0, s.width, top - 12)]; [g setStartPoint:a]; [g setEndPoint:b]; [g setColors:@[ (id)[RGB(70, 34, 170, .5) CGColor], (id)[RGB(24, 40, 150, .34) CGColor], (id)[RGB(0, 60, 120, 0) CGColor] ]]; [sea addSublayer:g];
    double w = s.width, h = top * 1.5; CALayer *z[] = { haze(200, 50, 255, w * .22, top * .22, w * .7, h, .42), haze(0, 190, 220, w * .8, top * .25, w * .7, h, .34), haze(255, 70, 130, w * .52, 0, w * .6, h * .8, .3) };
    for (int i = 0; i < 3; i++) { [sea addSublayer:z[i]]; if (!still) { double x = w * (i == 0 ? .22 : i == 1 ? .8 : .52); sway(z[i], @"position.x", x - 34, x + 34, 7 + i * 2.1, YES); } }
    CALayer *deep = sprite(@"deep", R(0, top - 108, 1400, 130)), *mid = sprite(@"mid", R(0, top - 116, 1400, 130)); [sea addSublayer:deep]; [sea addSublayer:mid]; [mid setOpacity:.7];
    if (!still) { sway(deep, @"position.x", 700, 0, 44, NO); sway(deep, @"position.y", top - 45, top - 41, 4.7, YES); sway(mid, @"position.x", 0, 700, 58, NO); }
    for (int i = 0; i < 6 && !still && crowd < 9; i++) { double x = w * (.08 + (i * 37 % 100) * .0088), k = 4 + i * 3 % 5, d = 5 + i * 1.3; CALayer *o = haze(190, 225, 255, x, 0, k * 2, k * 2, .7); [sea addSublayer:o]; sway(o, @"position.y", -4, top - 20, d, NO); sway(o, @"opacity", .7, 0, d, NO); }
    return all;
}
@interface Cross : NSView @end
@implementation Cross
- (void)drawRect:(NSRect)r { [RGB(255, 255, 255, .92) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(.5, .5, 17, 17) xRadius:8.5 yRadius:8.5] fill]; glyphIn('x', 9, 9, .7, ink()); }
@end
