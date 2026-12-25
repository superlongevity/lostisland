extern double sin(double x); extern double cos(double x); extern unsigned arc4random_uniform(unsigned n); extern long time(long *t);
struct tm { int sec, min, hour, mday, mon, year, wday, yday, isdst; long off; char *zone; };
extern struct tm *localtime_r(const long *t, struct tm *o); extern long mktime(struct tm *t);
static int bottleHour(void) { id h = [[NSUserDefaults standardUserDefaults] objectForKey:@"hour"]; return h ? [h intValue] : 9; }
static double nextMorning(void) { long n = time(0); struct tm t; localtime_r(&n, &t); if (t.hour >= 6) t.mday++; t.hour = bottleHour(); t.min = t.sec = 0; t.isdst = -1; return (double)mktime(&t); }
static int dayOf(double v) { long n = (long)v; struct tm t; localtime_r(&n, &t); return t.year * 400 + t.yday; }
static NSString *backWhen(double due, BOOL low) {
    int d = dayOf(due) - dayOf(time(0)); long n = (long)due; struct tm t; localtime_r(&n, &t); NSString *s = due <= time(0) ? T(@"Sta tornando", @"On its way back") : d == 0 && t.hour == bottleHour() && !t.min ? [NSString stringWithFormat:T(@"Torna oggi, dalle %d", @"Back today, from %d"), t.hour] : d == 0 ? [NSString stringWithFormat:T(@"Torna oggi alle %d:%02d", @"Back today at %d:%02d"), t.hour, t.min] : [NSString stringWithFormat:T(@"Torna domani, dalle %d", @"Back tomorrow, from %d"), t.hour];
    return low ? [s lowercaseString] : s;
}
static int hourNow(void) { long n = time(0); struct tm t; localtime_r(&n, &t); return t.hour; }
static void bottle(CGFloat x, CGFloat y, CGFloat k, double a, NSColor *c, NSColor *note) {
    static const CGFloat v[] = { -4, -8, 4, -8, 4, 1.5, 1.8, 4.5, 1.8, 7, -1.8, 7, -1.8, 4.5, -4, 1.5 }; double s = sin(a) * k, o = cos(a) * k;
    NSBezierPath *b = [NSBezierPath bezierPath]; for (int i = 0; i < 8; i++) { NSPoint p = { x + v[i * 2] * o - v[i * 2 + 1] * s, y + v[i * 2] * s + v[i * 2 + 1] * o }; if (i) [b lineToPoint:p]; else [b moveToPoint:p]; }
    [b closePath]; [b setLineJoinStyle:1]; [b setLineWidth:1.4 * k]; [ink() setFill]; [b fill]; [c setStroke]; [b stroke];
    b = [NSBezierPath bezierPath]; NSPoint p = { x - 1.4 * o - 9.2 * s, y - 1.4 * s + 9.2 * o }, q = { x + 1.4 * o - 9.2 * s, y + 1.4 * s + 9.2 * o }; [b moveToPoint:p]; [b lineToPoint:q]; [b setLineCapStyle:1]; [b setLineWidth:1.6 * k]; [b stroke];
    b = [NSBezierPath bezierPath]; NSPoint d = { x - 1.2 * o + 5 * s, y - 1.2 * s - 5 * o }, e = { x + 1.2 * o + 1.2 * s, y + 1.2 * s - 1.2 * o }; [b moveToPoint:d]; [b lineToPoint:e]; [b setLineCapStyle:1]; [b setLineWidth:1.5 * k]; [note setStroke]; [b stroke];
}
static NSString *sizeText(double v) {
    NSString *t = v >= 1e12 ? [NSString stringWithFormat:@"%.1f TB", v / 1e12] : v >= 1e11 ? [NSString stringWithFormat:@"%.0f GB", v / 1e9] : v >= 1e9 ? [NSString stringWithFormat:@"%.1f GB", v / 1e9] : [NSString stringWithFormat:@"%.0f MB", v / 1e6];
    return gIt ? [t stringByReplacingOccurrencesOfString:@"." withString:@","] : t;
}
static NSString *clipped(NSString *t, id f, CGFloat max) {
    if ([t sizeWithAttributes:@{ @"NSFont": f }].width <= max) return t;
    while ([t length] > 1 && [[t stringByAppendingString:@"…"] sizeWithAttributes:@{ @"NSFont": f }].width > max) t = [t substringToIndex:[t rangeOfComposedCharacterSequenceAtIndex:[t length] - 1].location];
    return [t stringByAppendingString:@"…"];
}
static BOOL diskImage(NSURL *u) {
    [[NSBundle bundleWithPath:@"/System/Library/Frameworks/DiskArbitration.framework"] load];
    void *(*open)(void*) = (void *(*)(void*))dlsym((void*)-2, "DASessionCreate"); void *(*disk)(void*, void*, void*) = (void *(*)(void*, void*, void*))dlsym((void*)-2, "DADiskCreateFromVolumePath"); void *(*about)(void*) = (void *(*)(void*))dlsym((void*)-2, "DADiskCopyDescription");
    void *s = open && disk && about ? open(0) : 0, *d = s ? disk(0, s, (__bridge void*)u) : 0; NSDictionary *i = d ? (__bridge_transfer NSDictionary*)about(d) : nil; if (d) CFRelease(d); if (s) CFRelease(s);
    return [[i objectForKey:@"DADeviceProtocol"] isEqualToString:@"Virtual Interface"];
}
static NSDictionary *driveInfo(NSURL *u) {
    NSDictionary *d = [u resourceValuesForKeys:@[ @"NSURLVolumeIsInternalKey", @"NSURLVolumeIsRemovableKey", @"NSURLVolumeIsEjectableKey", @"NSURLVolumeIsLocalKey", @"NSURLVolumeIsBrowsableKey", @"NSURLVolumeTotalCapacityKey", @"NSURLVolumeAvailableCapacityKey", @"NSURLVolumeNameKey" ] error:0];
    if (!d || ![[d objectForKey:@"NSURLVolumeIsLocalKey"] boolValue] || ![[d objectForKey:@"NSURLVolumeIsBrowsableKey"] boolValue] || [[u path] isEqualToString:@"/"]) return nil;
    if ([[d objectForKey:@"NSURLVolumeIsInternalKey"] boolValue] && ![[d objectForKey:@"NSURLVolumeIsRemovableKey"] boolValue] && ![[d objectForKey:@"NSURLVolumeIsEjectableKey"] boolValue]) return nil;
    double all = [[d objectForKey:@"NSURLVolumeTotalCapacityKey"] doubleValue]; if (all <= 0 || diskImage(u)) return nil;
    NSString *n = [d objectForKey:@"NSURLVolumeNameKey"]; return @{ @"path": [u path], @"name": n ? n : [[u path] lastPathComponent], @"free": [NSNumber numberWithDouble:[[d objectForKey:@"NSURLVolumeAvailableCapacityKey"] doubleValue]], @"all": [NSNumber numberWithDouble:all] };
}
static NSArray *allDrives(void) {
    NSMutableArray *o = [NSMutableArray new]; NSArray *l = [FM mountedVolumeURLsIncludingResourceValuesForKeys:nil options:2];
    for (NSUInteger i = 0; i < [l count]; i++) { NSDictionary *d = driveInfo([l objectAtIndex:i]); if (d) [o addObject:d]; } return o;
}
static void driveRow(NSDictionary *d, CGFloat x, CGFloat y, CGFloat max) {
    [[NSColor whiteColor] setStroke]; [[NSColor whiteColor] setFill]; NSBezierPath *o = [NSBezierPath bezierPathWithRoundedRect:R(x, y - 6, 18, 12) xRadius:3 yRadius:3]; [o setLineWidth:1.3]; [o stroke]; [[NSBezierPath bezierPathWithRoundedRect:R(x + 12, y - 1.2, 2.4, 2.4) xRadius:1.2 yRadius:1.2] fill];
    double f = [[d objectForKey:@"free"] doubleValue], a = [[d objectForKey:@"all"] doubleValue], u = 1 - f / a; if (u < 0) u = 0; if (u > 1) u = 1;
    text(clipped([d objectForKey:@"name"], font(13, .3), max), font(13, .3), [NSColor whiteColor], x + 30, y + 8, 0); text([NSString stringWithFormat:T(@"%@ liberi di %@", @"%@ free of %@"), sizeText(f), sizeText(a)], font(11, 0), soft(), x + 30, y - 9, 0);
    CGFloat b = x + 30 + max + 14; [RGB(255, 255, 255, .2) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(b, y - 3, 70, 6) xRadius:3 yRadius:3] fill]; [(u > .9 ? orange() : green()) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(b, y - 3, 6 + 64 * u, 6) xRadius:3 yRadius:3] fill];
}
