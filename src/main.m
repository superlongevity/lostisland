#include "mac.h"
#include "calc.h"
#include "news.h"
#include "tint.h"
#define BUSY(m) ((m) == DONE || (m) == CALC || (m) == PICK || (m) == CROP || (m) == SEA || (m) == QR || (m) == HUNG || (m) == DESIGN)

#define VERSION @"0.31.0"
#define APP [NSApplication sharedApplication]
#define FM [NSFileManager defaultManager]
#define T(a, b) (gIt ? (a) : (b))
#define RGB(r, g, b, a) [NSColor colorWithSRGBRed:(r)/255.0 green:(g)/255.0 blue:(b)/255.0 alpha:(a)]
#define PANEL_W 760
#define PANEL_H 640
#define CELL_W 82
#define CELL_H 92

extern id IOPSCopyPowerSourcesInfo(void) __attribute__((ns_returns_retained));
extern id IOPSCopyPowerSourcesList(id info) __attribute__((ns_returns_retained));
extern id IOPSGetPowerSourceDescription(id info, id source);
extern void *IOPSNotificationCreateRunLoopSource(void (*cb)(void*), void *ctx);
extern void *CFRunLoopGetMain(void);
extern void CFRunLoopAddSource(void *loop, void *src, id mode);
extern NSString *NSHomeDirectory(void);
extern double CACurrentMediaTime(void);
extern const id kCFRunLoopCommonModes, kCFRunLoopDefaultMode;
extern int getpid(void);
extern void *dlsym(void *h, const char *n);
extern unsigned long long CGEventGetFlags(void *e);
extern long long CGEventGetIntegerValueField(void *e, unsigned f);
extern void *CGEventTapCreate(unsigned loc, unsigned place, unsigned opt, unsigned long long mask, void *(*cb)(void*, unsigned, void*, void*), void *ctx);
extern void CGEventTapEnable(void *tap, _Bool on);
extern void *CFMachPortCreateRunLoopSource(void *a, void *port, long order);
extern void NSRectFillUsingOperation(NSRect r, NSUInteger op);

typedef enum { HIDDEN, NOTE, HOME, DONE, DROP, CALC, CLIP, PICK, WORK, CROP, SEA, DISK, QR, HUNG, LOAD, DESIGN } Mode;
typedef struct { BOOL present, plugged, charging, full, service; int level, minutes; } Battery;

static BOOL gIt;
static id gDelegate;

static id apple(NSFont *f, CGFloat s) {
    NSFontDescriptor *d = [f fontDescriptor]; if ([d respondsToSelector:@selector(fontDescriptorWithDesign:)]) d = [d fontDescriptorWithDesign:@"NSCTFontUIFontDesignRounded"];
    id r = d ? [NSFont fontWithDescriptor:d size:s] : nil; return r ? r : f;
}
static NSMutableDictionary *store(void) { static NSMutableDictionary *d; if (!d) d = [NSMutableDictionary new]; return d; }
static id font(CGFloat s, CGFloat w) { NSString *k = [NSString stringWithFormat:@"f%g %g", s, w]; id f = [store() objectForKey:k]; if (!f) { f = apple([NSFont systemFontOfSize:s weight:w], s); [store() setObject:f forKey:k]; } return f; }
static id digits(CGFloat s, CGFloat w) { NSString *k = [NSString stringWithFormat:@"d%g %g", s, w]; id f = [store() objectForKey:k]; if (!f) { f = apple([NSFont monospacedDigitSystemFontOfSize:s weight:w], s); [store() setObject:f forKey:k]; } return f; }
static NSColor *ink(void) { return RGB(0, 0, 0, 1); }
static NSColor *soft(void) { return RGB(255, 255, 255, .64); }
static NSColor *green(void) { return RGB(91, 227, 160, 1); }
static NSColor *orange(void) { return RGB(255, 138, 80, 1); }

#include "work.h"
#include "qr.h"

static Battery readBattery(void) {
    Battery b = {0};
    id info = IOPSCopyPowerSourcesInfo(); if (!info) return b;
    NSArray *list = IOPSCopyPowerSourcesList(info);
    for (NSUInteger i = 0; i < [list count]; i++) {
        NSDictionary *d = IOPSGetPowerSourceDescription(info, [list objectAtIndex:i]);
        if (![[d objectForKey:@"Type"] isEqualToString:@"InternalBattery"]) continue;
        int max = [[d objectForKey:@"Max Capacity"] intValue]; if (max <= 0) continue;
        b.present = YES; b.level = (int)(100.0 * [[d objectForKey:@"Current Capacity"] intValue] / max + .5);
        b.plugged = [[d objectForKey:@"Power Source State"] isEqualToString:@"AC Power"];
        b.charging = [[d objectForKey:@"Is Charging"] boolValue]; b.full = [[d objectForKey:@"Is Charged"] boolValue];
        NSString *h = [d objectForKey:@"BatteryHealthCondition"]; b.service = [h length] > 0;
        b.minutes = [[d objectForKey:b.plugged ? @"Time to Full Charge" : @"Time to Empty"] intValue];
        break;
    }
    return b;
}
static NSString *duration(int m) {
    if (m < 60) return [NSString stringWithFormat:@"%d min", m];
    return m % 60 ? [NSString stringWithFormat:@"%d h %d min", m / 60, m % 60] : [NSString stringWithFormat:@"%d h", m / 60];
}
static NSString *batteryState(Battery b) {
    if (b.plugged) {
        if (b.full || b.level >= 100) return T(@"Carica", @"Charged");
        if (!b.charging) return T(@"Collegata, non in carica", @"Plugged in, not charging");
        return b.minutes > 0 ? [NSString stringWithFormat:T(@"Piena tra %@", @"Full in %@"), duration(b.minutes)] : T(@"In carica", @"Charging");
    }
    return b.minutes > 0 ? [NSString stringWithFormat:T(@"%@ rimasti", @"%@ left"), duration(b.minutes)] : T(@"A batteria", @"On battery");
}
static void text(NSString *s, id font, NSColor *c, CGFloat x, CGFloat y, int align) {
    NSDictionary *a = @{ @"NSFont": font, @"NSColor": c }; NSSize z = [s sizeWithAttributes:a];
    NSPoint p = { align == 0 ? x : align == 1 ? x - z.width / 2 : x - z.width, y - z.height / 2 }; [s drawAtPoint:p withAttributes:a];
}
static void batteryGlyph(CGFloat x, CGFloat y, Battery b) {
    NSColor *c = b.plugged ? green() : b.level <= 20 ? orange() : [NSColor whiteColor];
    [soft() setStroke]; NSBezierPath *o = [NSBezierPath bezierPathWithRoundedRect:R(x + .5, y - 6.5, 25, 13) xRadius:4 yRadius:4]; [o setLineWidth:1]; [o stroke];
    [soft() setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(x + 27, y - 2.5, 2, 5) xRadius:1 yRadius:1] fill];
    CGFloat w = 21.0 * b.level / 100; if (w < 2) w = 2;
    [c setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(x + 2.5, y - 4.5, w, 9) xRadius:2.5 yRadius:2.5] fill];
    if (!b.plugged) return;
    static const CGFloat v[] = { 2, 8, -4.5, -1, -.4, -1, -2, -8, 4.5, 1, .4, 1 }; NSBezierPath *z = [NSBezierPath bezierPath]; for (int i = 0; i < 6; i++) { NSPoint p = { x + 13 + v[i * 2], y + v[i * 2 + 1] }; if (i) [z lineToPoint:p]; else [z moveToPoint:p]; }
    [z closePath]; [z setLineJoinStyle:1]; [z setLineWidth:3]; [ink() setStroke]; [z stroke]; [[NSColor whiteColor] setFill]; [z fill];
}

static NSImage *symbol(NSString *n) {
    NSImage *had = [store() objectForKey:n]; if (had) return had;
    if (![NSImage respondsToSelector:@selector(imageWithSystemSymbolName:accessibilityDescription:)]) return nil;
    NSImage *g = [NSImage imageWithSystemSymbolName:n accessibilityDescription:nil]; if (!g) return nil;
    NSSize z = [g size]; CGFloat k = 16 / (z.width > z.height ? z.width : z.height); NSImage *o = [[NSImage alloc] initWithSize:S(18, 18)];
    [o lockFocus]; [g drawInRect:R(9 - z.width * k / 2, 9 - z.height * k / 2, z.width * k, z.height * k)]; [[NSColor whiteColor] setFill]; NSRectFillUsingOperation(R(0, 0, 18, 18), 5); [o unlockFocus]; [store() setObject:o forKey:n]; return o;
}
static void calcGlyph(CGFloat x, CGFloat y) {
    [[NSColor whiteColor] setStroke]; [[NSColor whiteColor] setFill];
    NSBezierPath *o = [NSBezierPath bezierPathWithRoundedRect:R(x - 6, y - 7.5, 12, 15) xRadius:3 yRadius:3]; [o setLineWidth:1.3]; [o stroke];
    [[NSBezierPath bezierPathWithRoundedRect:R(x - 3.5, y + 2, 7, 3) xRadius:1 yRadius:1] fill];
    for (int i = 0; i < 6; i++) [[NSBezierPath bezierPathWithRoundedRect:R(x - 3.7 + i % 3 * 2.8, y - 1.6 - i / 3 * 3, 1.8, 1.8) xRadius:.9 yRadius:.9] fill];
}

static void camGlyph(CGFloat x, CGFloat y) {
    [[NSColor whiteColor] setStroke]; [[NSColor whiteColor] setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(x - 3, y + 2.75, 6, 4) xRadius:1.5 yRadius:1.5] fill];
    NSBezierPath *o = [NSBezierPath bezierPathWithRoundedRect:R(x - 8, y - 6.75, 16, 11.5) xRadius:3 yRadius:3]; [o setLineWidth:1.3]; [o stroke];
    o = [NSBezierPath bezierPathWithRoundedRect:R(x - 3, y - 4, 6, 6) xRadius:3 yRadius:3]; [o setLineWidth:1.3]; [o stroke];
}
static void lines(const CGFloat *v, int n, CGFloat x, CGFloat y, CGFloat k, CGFloat w) {
    NSBezierPath *b = [NSBezierPath bezierPath]; for (int i = 0; i < n; i++) { NSPoint p = { x + v[i * 4] * k, y + v[i * 4 + 1] * k }, q = { x + v[i * 4 + 2] * k, y + v[i * 4 + 3] * k }; [b moveToPoint:p]; [b lineToPoint:q]; }
    [b setLineWidth:w]; [b setLineCapStyle:1]; [b setLineJoinStyle:1]; [b stroke];
}
static void bottle(CGFloat x, CGFloat y, CGFloat k, double a, NSColor *c, NSColor *note);
static void glyphIn(char g, CGFloat x, CGFloat y, CGFloat k, NSColor *c) {
    static const CGFloat X[] = { -4, -4, 4, 4, -4, 4, 4, -4 }, P[] = { -5, 0, 5, 0, 0, -5, 0, 5 }, E[] = { -5, 2.6, 5, 2.6, -5, -2.6, 5, -2.6 };
    static const CGFloat W[] = { -5.5, 3, 5.5, 3, 5.5, 3, 2.8, 5.7, 5.5, 3, 2.8, .3, 5.5, -3, -5.5, -3, -5.5, -3, -2.8, -.3, -5.5, -3, -2.8, -5.7 };
    static const CGFloat B[] = { -8, 0, -3.5, 5.5, -3.5, 5.5, 7.5, 5.5, 7.5, 5.5, 7.5, -5.5, 7.5, -5.5, -3.5, -5.5, -3.5, -5.5, -8, 0, -.4, -2.4, 4.4, 2.4, -.4, 2.4, 4.4, -2.4 };
    static const CGFloat C[] = { 0, 5.4, 0, 7.4, -2, 7.4, 2, 7.4, 0, -1, 2.4, 1.6 };
    [c setStroke]; [c setFill];
    if (g == 'c') calcGlyph(x, y); else if (g == 'm') camGlyph(x, y);
    else if (g == 'q') { for (int i = 0; i < 3; i++) { CGFloat a = x + (i == 1 ? .8 : -6.4), b = y + (i == 2 ? -6.4 : .8); NSBezierPath *o = [NSBezierPath bezierPathWithRoundedRect:R(a, b, 5.6, 5.6) xRadius:1.5 yRadius:1.5]; [o setLineWidth:1.3]; [o stroke]; NSRectFillUsingOperation(R(a + 2, b + 2, 1.6, 1.6), 2); } for (int i = 0; i < 4; i++) NSRectFillUsingOperation(R(x + .6 + (i % 2) * 4, y - 2.6 - (i / 2) * 4, 2.2, 2.2), 2); NSRectFillUsingOperation(R(x + 2.6, y - 4.6, 2.2, 2.2), 2); }
    else if (g == 'd') { for (int i = 0; i < 3; i++) { NSBezierPath *o = [NSBezierPath bezierPathWithRoundedRect:R(x - 4.4 + (i ? i == 1 ? -3.3 : 3.3 : 0), y - 4.4 + (i ? -2.6 : 3), 8.8, 8.8) xRadius:4.4 yRadius:4.4]; [o setLineWidth:1.3]; [o stroke]; } }
    else if (g == 'e') { static const CGFloat D[] = { -6.6, -6.6, -5.6, -3.4, -5.6, -3.4, .6, 2.8, -6.6, -6.6, -3.4, -5.6, -3.4, -5.6, 2.8, .6, -1, 4.6, 4.6, -1 }, U[] = { 3, 3, 5.2, 5.2 }; lines(D, 5, x, y, 1, 1.4); lines(U, 1, x, y, 1, 4.6); }
    else if (g == 'b') bottle(x, y - .8, .82, 0, c, c);
    else if (g == 't') { NSBezierPath *o = [NSBezierPath bezierPathWithRoundedRect:R(x - 6.4, y - 7.4, 12.8, 12.8) xRadius:6.4 yRadius:6.4]; [o setLineWidth:1.3]; [o stroke]; lines(C, 3, x, y, 1, 1.4); }
    else if (g == 'x' || g == '*') lines(X, 2, x, y, k, 1.7 * k); else if (g == '-') lines(P, 1, x, y, k, 1.7 * k); else if (g == '+') lines(P, 2, x, y, k, 1.7 * k); else if (g == '=') lines(E, 2, x, y, k, 1.7 * k);
    else if (g == 's') lines(W, 6, x, y, k, 1.4 * k); else if (g == '<') lines(B, 7, x, y, k, 1.4);
    else if (g == '/') { lines(P, 1, x, y, k, 1.7 * k); for (int i = -1; i < 2; i += 2) [[NSBezierPath bezierPathWithRoundedRect:R(x - 1.2 * k, y + i * 4 * k - 1.2 * k, 2.4 * k, 2.4 * k) xRadius:1.2 * k yRadius:1.2 * k] fill]; }
}

#include "crop.h"
#include "dream.h"
#include "sea.h"
#include "share.h"
#include "hung.h"

static NSString *charge(Battery b) { return [NSString stringWithFormat:@"%d%%", b.level]; }
static CGFloat pillWidth(Battery b) { return (int)([charge(b) sizeWithAttributes:@{ @"NSFont": digits(14, .3) }].width + 60.99); }
static void pill(CGFloat x, CGFloat y, Battery b) { batteryGlyph(x + 12, y, b); text(charge(b), digits(14, .3), [NSColor whiteColor], x + 47, y, 0); }
@interface Chip : NSView { @public Battery bat; NSString *title; CGFloat big; char icon; BOOL tint, red; void (^act)(void); BOOL strong, over, down; void (^draw)(NSSize); } @end
@implementation Chip
- (instancetype)initWithFrame:(NSRect)r {
    if ((self = [super initWithFrame:r])) {
        [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:R(0, 0, r.size.width, r.size.height) options:1 | 128 owner:self userInfo:nil]];
        [self setAccessibilityElement:YES]; [self setAccessibilityRole:@"AXButton"];
    }
    return self;
}
- (void)drawRect:(NSRect)r {
    NSSize s = [self bounds].size; CGFloat a = down ? .30 : over ? .22 : .13;
    [(red ? RGB(255, down ? 40 : over ? 90 : 69, down ? 30 : over ? 80 : 58, 1) : tint ? RGB(91, 227, 160, down ? .45 : over ? .36 : .24) : strong ? RGB(255, 255, 255, down ? .75 : over ? 1 : .92) : RGB(255, 255, 255, a)) setFill];
    [[NSBezierPath bezierPathWithRoundedRect:R(0, 0, s.width, s.height) xRadius:s.height / 2 yRadius:s.height / 2] fill];
    if (draw) draw(s); else if (icon == 'p') pill(0, s.height / 2, bat); else if (icon) glyphIn(icon, s.width / 2, s.height / 2, big ? big / 13 : 1, strong ? ink() : [NSColor whiteColor]); else text(title, font(big ? big : 12, .3), strong ? ink() : [NSColor whiteColor], s.width / 2, s.height / 2, 1);
}
- (BOOL)acceptsFirstMouse:(id)e { return YES; }
- (void)mouseEntered:(id)e { over = YES; [self setNeedsDisplay:YES]; }
- (void)mouseExited:(id)e { over = NO; [self setNeedsDisplay:YES]; }
- (void)mouseDown:(id)e { down = YES; [self setNeedsDisplay:YES]; }
- (void)mouseUp:(NSEvent*)e {
    down = NO; [self setNeedsDisplay:YES]; NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil]; NSSize s = [self bounds].size;
    if (p.x >= 0 && p.y >= 0 && p.x <= s.width && p.y <= s.height && act) [self performSelector:@selector(fire) withObject:nil afterDelay:0];
}
- (void)fire { if (act) act(); }
- (BOOL)accessibilityPerformPress { [self performSelector:@selector(fire) withObject:nil afterDelay:0]; return YES; }
@end

@class Island, Sheet, Arrange;
@interface Face : NSView { @public __unsafe_unretained Island *owner; } @end

@interface Island : NSObject {
    @public Mode mode; Battery bat; double end, left; BOOL running, paused;
    NSString *noteTitle, *noteValue; NSColor *noteColor;
    NSPanel *panel; NSView *root; Face *face; CALayer *shape; NSStatusItem *item; NSTimer *ticker; NSButton *loginItem;
    NSRect area; int warned; double openedAt, quiet; BOOL wasInside; NSButton *edgeItem; NSMutableArray *files; NSArray *born, *palette; Face *paint; NSData *inkTable; id sampler; double span; int kit, copied, ratio, root0, loremKind, amount[2], tint[3], inks[4]; BOOL pinned, toolReady, skipFolders; NSView *carry; NSMutableDictionary *spots, *thumbs; NSInteger dragCount;
    BOOL picking, typed, calcCopied, cutWait; int custom, calcDone, beat; char calc[80]; Chip *copyChip; NSTimer *watcher; NSInteger clipCount; double cutAt, cmdAt; NSString *clipTitle, *clipText; NSImage *clipIcon; NSButton *clipItem, *keyItem, *peekItem; Sheet *sheet;
    int zone, dropped, jobKind; Kind dropKind; NSArray *dropPaths, *jobIn; NSString *jobFormat, *workTitle; NSTimer *workTimer; double workPart, jobStart; volatile double jobPart; volatile BOOL jobStop; BOOL jobBusy, workAway, edgeWait, shooting, cropFlip, timing, powering, framing, guiding, probing, fromTop; NSRect nearScreen; double nearUntil; int warmAt, shotKind, shotWait; int pageKind, tab, speed; id hungApp; NSImage *hungIcon; NSMutableDictionary *hungSince; double hungPoll, hungShown; NSTimer *hungTimer; NSButton *hungItem, *updItem; BOOL checking, loading; volatile double loadPart; double loadSeen; NSString *loadName; NSTimer *loadTimer; void *hot, *hotOptions; NSTimer *activeTimer; NSPoint lastMouse; BOOL recording; NSString *hotHint; NSButton *hotButton; NSPopUpButton *speedMenu, *shotMenu; NSSlider *hourBar; Arrange *arrange; int rights, guideStep; NSTimer *guideTimer; NSView *rightsView; int seaStep, seaLuck; BOOL ejecting; NSString *draft, *seaText; NSTextField *field; NSTimer *tideTimer; NSString *qrText, *qrNet; NSImage *qrPic; BOOL qrWifi; NSArray *sharing; NSString *shareTmp; NSTimer *shareTimer; double shareAt; NSArray *drives; NSDictionary *drive; id activity; Crop *crop; int cropPick, dropCount;
    void *stream; NSArray *trackSrc; NSMutableDictionary *trackRoots, *trackSizes; NSMutableArray *trackLive; double trackTotal, trackDone, trackStart, trackMoved; BOOL trackShown;
}
- (void)drop:(NSArray*)u;
- (void)cropPath:(NSString*)p;
- (NSString*)wordsOn:(NSPasteboard*)b;
- (void)qr:(NSString*)t;
- (void)detach:(void(^)(void))b;
- (int)zones:(int*)l;
- (CGFloat)rowWidth;
- (void)drawDesign:(NSSize)s;
- (CGFloat)wide:(char)c;
- (const char*)kinds;
- (NSArray*)pathsOn:(NSPasteboard*)b save:(BOOL)save;
- (void)file:(NSString*)p flags:(unsigned)f;
- (void)pressed:(int)k;
- (BOOL)key:(NSEvent*)e;
- (BOOL)command:(NSEvent*)e;
- (void)escape;
- (void)openOptions;
- (void)sheetGone;
- (BOOL)record:(NSEvent*)e;
- (void)stopRecord;
- (NSString*)hotLabel;
- (void)setOrder:(const char*)o;
- (int)seconds;
- (void)show:(Mode)m;
- (void)hide;
- (void)note:(NSString*)t value:(NSString*)v color:(NSColor*)c seconds:(double)s;
- (void)leaveCheck;
- (void)dropFiles:(NSArray*)u;
- (void)dropURLs:(NSArray*)u;
- (void)removeFiles:(NSArray*)p;
- (void)hot:(BOOL)h;
- (BOOL)accepts:(id)s;
@end

@interface Bar : NSPanel { @public __unsafe_unretained Island *owner; } @end
@implementation Bar
- (BOOL)canBecomeKeyWindow { return YES; }
- (void)keyDown:(NSEvent*)e { [owner key:e]; }
- (BOOL)performKeyEquivalent:(NSEvent*)e { return [owner command:e]; }
- (void)cancelOperation:(id)s { [owner escape]; }
@end

@interface Sheet : NSWindow { @public __unsafe_unretained Island *owner; } @end
@implementation Sheet
- (void)resignKeyWindow { [super resignKeyWindow]; [owner stopRecord]; }
- (void)orderOut:(id)s { [super orderOut:s]; [owner sheetGone]; }
- (void)close { [super close]; [owner sheetGone]; }
- (void)keyDown:(NSEvent*)e { if ([owner record:e]) return; int k = [e keyCode]; if (k == 53 || k == 36 || k == 76) [self orderOut:nil]; }
- (BOOL)performKeyEquivalent:(NSEvent*)e { if ([owner record:e]) return YES; if (!([e modifierFlags] & (1 << 20)) || [e keyCode] != 13) return NO; [self orderOut:nil]; return YES; }
@end

@interface Page : NSView { @public BOOL news; } @end
@implementation Page
- (void)drawRect:(NSRect)r {
    NSSize s = [self bounds].size; NSColor *a = [NSColor labelColor], *b = [NSColor secondaryLabelColor]; CGFloat c = s.width / 2, y = s.height - 158;
    [(NSImage*)[NSImage imageNamed:@"NSApplicationIcon"] drawInRect:R(c - 40, s.height - 92, 80, 80)];
    text(@"Lost Island", font(18, .4), a, c, s.height - 106, 1);
    text([NSString stringWithFormat:T(@"Versione %@", @"Version %@"), VERSION], font(12, 0), b, c, s.height - 127, 1);
    if (news) for (int i = 0; i < NEWS_N; i++, y -= 26) {
        int k = updates[i].kind;
        text(k == 0 ? T(@"Aggiunto", @"Added") : k == 1 ? T(@"Corretto", @"Fixed") : T(@"Modificato", @"Changed"), font(12, .3), b, 28, y, 0);
        text(gIt ? updates[i].it : updates[i].en, font(13, 0), a, 106, y, 0);
    } else {
        text([NSString stringWithFormat:T(@"Ferma il puntatore sul bordo alto, o premi %@.", @"Rest the pointer on the top edge, or press %@."), [(Island*)gDelegate hotLabel]], font(13, 0), a, c, y, 1);
        text(T(@"Trascina i file verso l’alto per appoggiarli.", @"Drag files to the top to keep them handy."), font(13, 0), a, c, y - 22, 1);
    }
    text(@"© 2026 Superlongevity", font(11, 0), b, c, 22, 1);
}
@end

static NSString *formatted(double v, BOOL grouped) {
    if (v - v != 0) return T(@"Non definito", @"Undefined");
    char b[80]; calcFormat(v, b, gIt ? ',' : '.', grouped ? (gIt ? '.' : ',') : 0); return [NSString stringWithUTF8String:b];
}
static NSString *expression(const char *e) {
    NSString *x = [NSString stringWithUTF8String:e];
    if (gIt) x = [x stringByReplacingOccurrencesOfString:@"." withString:@","];
    x = [x stringByReplacingOccurrencesOfString:@"-" withString:@" − "]; x = [x stringByReplacingOccurrencesOfString:@"+" withString:@" + "];
    x = [x stringByReplacingOccurrencesOfString:@"*" withString:@" × "]; x = [x stringByReplacingOccurrencesOfString:@"/" withString:@" ÷ "];
    return [x stringByReplacingOccurrencesOfString:@"A" withString:formatted(calcIn, YES)];
}
static void fitted(NSString *t, CGFloat big, CGFloat small, CGFloat weight, NSColor *c, CGFloat right, CGFloat y, CGFloat max) {
    CGFloat z = big; while (z > small && [t sizeWithAttributes:@{ @"NSFont": digits(z, weight) }].width > max) z -= 1;
    while ([t length] > 1 && [t sizeWithAttributes:@{ @"NSFont": digits(z, weight) }].width > max) t = [t substringFromIndex:1];
    text(t, digits(z, weight), c, right, y, 2);
}

@interface Rights : NSView { @public __unsafe_unretained Island *owner; } @end

@interface Root : NSView { @public __unsafe_unretained Island *owner; } @end
@implementation Root
- (NSView*)hitTest:(NSPoint)p { return owner->mode == HIDDEN ? nil : [super hitTest:p]; }
- (NSUInteger)draggingEntered:(id)s { return [self draggingUpdated:s]; }
- (NSUInteger)draggingUpdated:(id)s {
    BOOL ok = [owner accepts:s]; [owner hot:ok]; if (!ok) return 0;
    NSUInteger m = [s draggingSourceOperationMask]; return m & 4 ? 4 : m & 1 ? 1 : m & 2;
}
- (void)draggingExited:(id)s { [owner hot:NO]; }
- (BOOL)prepareForDragOperation:(id)s { return [owner accepts:s]; }
- (BOOL)performDragOperation:(id)s {
    NSPasteboard *b = [s draggingPasteboard]; NSString *w = [b availableTypeFromArray:@[ @"public.file-url", @"public.png", @"public.tiff" ]] ? nil : [owner wordsOn:b];
    if (w) { [owner hot:NO]; [owner performSelector:@selector(qr:) withObject:w afterDelay:0]; return YES; }
    owner->dropped = owner->mode == DROP ? owner->zone : owner->mode == DESIGN ? 6 : 0; NSArray *u = [owner pathsOn:[s draggingPasteboard] save:YES];
    [owner hot:NO]; if (![u count]) return NO;
    [owner performSelector:@selector(drop:) withObject:u afterDelay:0]; return YES;
}
@end

#include "reef.h"
@interface Tile : NSView { @public __unsafe_unretained Island *owner; NSArray *paths; NSString *title; BOOL over, closing, dragging; NSEvent *press; CALayer *skin, *photo; NSView *cross; BOOL burst; } @end
@implementation Tile
- (instancetype)initWithFrame:(NSRect)r {
    if ((self = [super initWithFrame:r])) {
        [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:R(0, 0, r.size.width, r.size.height) options:1 | 128 owner:self userInfo:nil]];
        [self setAccessibilityElement:YES]; [self setAccessibilityRole:@"AXImage"];
    }
    return self;
}
- (void)drawRect:(NSRect)r {
    NSSize s = [self bounds].size; NSMutableParagraphStyle *g = [NSMutableParagraphStyle new]; [g setLineBreakMode:5];
#if __arm64__
    [g setAlignment:1];
#else
    [g setAlignment:2];
#endif
    [title drawInRect:R(5, 3, s.width - 10, 15) withAttributes:@{ @"NSFont": font(10.5, .23), @"NSColor": [NSColor whiteColor], @"NSParagraphStyle": g }];
}
- (NSView*)hitTest:(NSPoint)p { return [super hitTest:p] ? self : nil; }
- (void)fill:(id)i { [CATransaction begin]; [CATransaction setDisableActions:YES]; [photo setContents:i]; [photo setContentsGravity:@"resizeAspectFill"]; [photo setMasksToBounds:YES]; [photo setCornerRadius:29]; [photo setFrame:R(11, 11, 58, 58)]; [CATransaction commit]; }
- (void)swell { brief(skin, @"transform.scale", .2, 1, .5, @"easeOut"); brief(skin, @"opacity", 0, 1, .25, @"easeOut"); brief(skin, @"position.y", 8, 40, .6, @"easeOut"); }
- (void)build:(id)picture at:(int)i born:(BOOL)born still:(BOOL)still {
    NSSize s = [self bounds].size; NSView *h = [[NSView alloc] initWithFrame:R(0, 0, s.width, s.height)]; CALayer *base = [CALayer layer], *orb = [CALayer layer], *film = sprite(@"bubble", R(0, 0, 80, 80)); NSPoint c = { s.width / 2, 56 }, m = { 40, 40 };
    [orb setBounds:R(0, 0, 80, 80)]; [orb setPosition:c]; skin = [CALayer layer]; [skin setBounds:R(0, 0, 80, 80)]; [skin setPosition:m]; [base addSublayer:orb]; [orb addSublayer:skin];
    int n = (int)[paths count]; if (n > 3) n = 3; double z = n > 1 ? 32 : 38;
    for (int k = n - 1; k >= 0; k--) { photo = [CALayer layer]; [photo setContents:[[[NSWorkspace sharedWorkspace] iconForFile:[paths objectAtIndex:k]] layerContentsForContentsScale:2]]; [photo setFrame:R(40 - z / 2 + k * 6 - (n - 1) * 3, 40 - z / 2 + k * 3 - (n - 1) * 1.5, z, z)]; [skin addSublayer:photo]; }
    if (picture) [self fill:picture]; [skin addSublayer:film]; [h setLayer:base]; [h setWantsLayer:YES]; [self addSubview:h];
    cross = [[Cross alloc] initWithFrame:R(c.x + 16, 72, 18, 18)]; [cross setHidden:YES]; [self addSubview:cross];
    if (still) return;
    double t = 2.4 + i * 7 % 5 * .31; sway(orb, @"position.y", 53.6, 58, t, YES); sway(orb, @"position.x", c.x - 1.6, c.x + 1.6, t * 1.37, YES); sway(film, @"transform.scale.x", .985, 1.015, t * .71, YES); sway(film, @"transform.scale.y", 1.015, .985, t * .71, YES);
    if (born) [self swell];
}
- (void)hover:(BOOL)o { over = o; [cross setHidden:!o || burst]; [skin setValue:[NSNumber numberWithDouble:o ? 1.07 : 1] forKeyPath:@"transform.scale"]; }
- (void)pop {
    if (burst) return; burst = YES; [cross setHidden:YES]; [CATransaction begin]; [CATransaction setDisableActions:YES]; [skin setOpacity:0];
    brief(skin, @"opacity", 1, 0, .16, @"easeOut"); BOOL still = [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion];
    if (!still) {
        brief(skin, @"transform.scale", 1, 1.3, .16, @"easeOut"); static const int c[] = { 90, 220, 255, 190, 110, 255, 255, 110, 180, 255, 255, 255 }; CALayer *o = [(CALayer*)skin superlayer];
        for (int i = 0; i < 12; i++) { double a = i * .5236 + (i % 3) * .14, d = 26 + i * 5 % 4 * 3.2, k = 5 + i % 3 * 2; const int *q = c + i % 4 * 3; CALayer *p = haze(q[0], q[1], q[2], 40, 40, k * 2, k * 2, 1); [p setOpacity:0]; [o addSublayer:p]; brief(p, @"position.x", 40 + cos(a) * 20, 40 + cos(a) * (d + 10), .42, @"easeOut"); brief(p, @"position.y", 40 + sin(a) * 20, 40 + sin(a) * (d + 10), .42, @"easeOut"); brief(p, @"opacity", 1, 0, .42, @"easeIn"); }
    }
    [CATransaction commit];
}
- (void)heal { if (!burst) return; burst = NO; [CATransaction begin]; [CATransaction setDisableActions:YES]; [skin setOpacity:1]; [CATransaction commit]; if (![[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion]) [self swell]; }
- (BOOL)onClose:(NSEvent*)e { NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil]; NSSize s = [self bounds].size; return p.x >= s.width / 2 + 13 && p.x <= s.width && p.y >= 69 && p.y <= s.height; }
- (BOOL)acceptsFirstMouse:(id)e { return YES; }
- (void)mouseEntered:(id)e { [self hover:YES]; }
- (void)mouseExited:(id)e { [self hover:NO]; }
- (void)mouseDown:(NSEvent*)e { if (burst) return; press = e; closing = [self onClose:e]; dragging = NO; }
- (void)mouseUp:(NSEvent*)e { if (burst) return; if (closing && [self onClose:e]) { [self pop]; [owner performSelector:@selector(removeFiles:) withObject:paths afterDelay:.34]; } else if ([e clickCount] == 2 && [paths count] == 1 && kindOf([paths firstObject]) == IMAGE) [owner performSelector:@selector(cropPath:) withObject:[paths firstObject] afterDelay:0]; closing = NO; press = nil; }
- (void)mouseDragged:(NSEvent*)e {
    if (closing || dragging || !press) return;
    NSPoint a = [press locationInWindow], b = [e locationInWindow]; CGFloat dx = b.x - a.x, dy = b.y - a.y; if (dx * dx + dy * dy < 16) return;
    dragging = YES; NSMutableArray *l = [NSMutableArray new]; NSSize s = [self bounds].size;
    for (NSUInteger i = 0; i < [paths count]; i++) {
        NSString *p = [paths objectAtIndex:i]; NSDraggingItem *d = [[NSDraggingItem alloc] initWithPasteboardWriter:[NSURL fileURLWithPath:p]];
        CGFloat o = i < 4 ? i * 4 : 12; [d setDraggingFrame:R(s.width / 2 - 20 + o, 36 - o, 40, 40) contents:[[NSWorkspace sharedWorkspace] iconForFile:p]]; [l addObject:d];
    }
    [self beginDraggingSessionWithItems:l event:press source:self]; [self pop];
}
- (NSUInteger)draggingSession:(id)s sourceOperationMaskForDraggingContext:(NSInteger)c { return c == 0 ? ~0ul : 0; }
- (void)draggingSession:(id)s endedAtPoint:(NSPoint)p operation:(NSUInteger)o {
    dragging = NO; press = nil;
    if (!o) [self heal]; if (o) [owner performSelector:@selector(removeFiles:) withObject:paths afterDelay:0]; else [owner performSelector:@selector(leaveCheck) withObject:nil afterDelay:1];
}
@end

@implementation Face
- (BOOL)acceptsFirstMouse:(id)e { return YES; }
- (void)setNeedsDisplay:(BOOL)b { [super setNeedsDisplay:b]; if (owner && owner->paint && owner->paint != self) [owner->paint setNeedsDisplay:b]; }
- (void)drawRect:(NSRect)r {
    NSSize s = [self bounds].size; Island *o = owner; if (o->paint && o->paint != self) return; NSColor *w = [NSColor whiteColor];
    if (o->mode == NOTE) {
        batteryGlyph(20, s.height / 2, o->bat);
        text(o->noteTitle, font(14, .3), w, 62, s.height / 2, 0);
        text(o->noteValue, digits(14, .3), o->noteColor, s.width - 22, s.height / 2, 2);
    } else if (o->mode == DONE) {
        text(T(@"Tempo scaduto", @"Time’s up"), font(15, .3), w, 26, s.height - 30, 0);
    } else if (o->mode == DESIGN) {
        [o drawDesign:s];
    } else if (o->mode == CLIP) {
        CGFloat x = 18; if (o->clipIcon) { [o->clipIcon drawInRect:R(15, s.height / 2 - 9, 18, 18)]; x = 41; }
        text(o->clipTitle, font(13, .3), w, x, s.height / 2, 0);
        if ([o->clipText length]) text(o->clipText, font(13, 0), soft(), s.width - 18, s.height / 2, 2);
    } else if (o->mode == CALC) {
        NSString *e = expression(o->calc); BOOL op = NO; for (char *c = o->calc; *c; c++) if (c > o->calc && (*c == '+' || *c == '-' || *c == '*' || *c == '/' || *c == '%')) op = YES;
        fitted(o->calcDone ? formatted(calcAns, YES) : [e length] ? e : @"0", 30, 16, .23, w, s.width - 22, s.height - 74, s.width - 44);
        NSString *t = o->calcDone ? e : op ? [@"= " stringByAppendingString:formatted(calcEval(o->calc), YES)] : @"";
        if (!o->calcDone || op) fitted(t, 13, 11, 0, soft(), s.width - 58, s.height - 30, 118);
    } else if (o->mode == DROP) {
        int l[6], n = [o zones:l]; CGFloat z = (s.width - 20) / n;
        for (int i = 0; i < n; i++) {
            int k = l[i]; CGFloat x = 10 + i * z; BOOL on = o->zone == k;
            [(on ? RGB(91, 227, 160, .26) : RGB(255, 255, 255, .08)) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(x + 3, 10, z - 6, s.height - 20) xRadius:36 yRadius:36] fill];
            [symbol(k == 0 ? @"tray.and.arrow.down" : k == 1 ? @"arrow.triangle.2.circlepath" : k == 3 ? @"crop" : k == 6 ? @"paintpalette" : k >= 4 ? @"qrcode" : @"arrow.down.right.and.arrow.up.left") drawInRect:R(x + z / 2 - 9, s.height - 38, 18, 18)];
            text(k == 0 ? T(@"Appoggia", @"Keep") : k == 1 ? T(@"Converti", @"Convert") : k == 3 ? T(@"Ritaglia", @"Crop") : k == 6 ? @"Palette" : k >= 4 ? @"QR code" : T(@"Comprimi", @"Compress"), font(14, .3), w, x + z / 2, s.height / 2 - 4, 1);
            NSString *t = k == 0 ? T(@"per dopo", @"for later") : k == 1 ? [formatsFor(o->dropKind) componentsJoinedByString:@", "] : k == 3 ? T(@"1:1, 4:5, 9:16…", @"1:1, 4:5, 9:16…") : k == 6 ? T(@"5 colori", @"5 colors") : k == 5 ? T(@"invia all’iPhone", @"send to iPhone") : k == 4 ? T(@"da inquadrare con l’iPhone", @"scan it with your iPhone") : o->dropKind == IMAGE ? T(@"JPG leggero", @"Lighter JPG") : o->dropKind == VIDEO ? @"MP4 720p" : @"ZIP";
            text(t, font(11, 0), soft(), x + z / 2, 25, 1);
        }
    } else if (o->mode == SEA) {
        if (o->seaStep == 1) {
            double due = [[[NSUserDefaults standardUserDefaults] objectForKey:@"bottleDue"] doubleValue];
            text(T(@"La bottiglia è in mare", @"The bottle is out at sea"), font(15, .3), w, 26, s.height - 28, 0); text(backWhen(due, NO), font(12, 0), soft(), 26, s.height - 50, 0);
        } else if (o->seaStep == 2) {
            text(o->seaLuck ? T(@"Una bottiglia dall’isola", @"A bottle from the island") : T(@"È tornata la tua bottiglia", @"Your bottle is back"), font(12, .23), soft(), 26, s.height - 28, 0);
            NSMutableParagraphStyle *g = [NSMutableParagraphStyle new]; [g setLineBreakMode:0]; [o->seaText drawInRect:R(26, s.height - 104, s.width - 52, 62) withAttributes:@{ @"NSFont": font(16, .3), @"NSColor": w, @"NSParagraphStyle": g }];
        }
    } else if (o->mode == HUNG) {
        [o->hungIcon drawInRect:R(20, s.height / 2 - 20, 40, 40)]; id f = font(14, .3);
        text([clipped([o->hungApp localizedName], f, 110) stringByAppendingString:T(@" non risponde", @" isn’t responding")], f, w, 72, s.height / 2 + 9, 0); text(T(@"Se la chiudi, perdi ciò che non hai salvato", @"Closing it loses unsaved work"), font(11, 0), soft(), 72, s.height / 2 - 10, 0);
    } else if (o->mode == QR) {
        [[NSColor whiteColor] setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(26, s.height - 236, 210, 210) xRadius:24 yRadius:24] fill]; [o->qrPic drawInRect:R(38, s.height - 224, 186, 186)];
        if (o->sharing) {
            NSString *n = [o->sharing count] > 1 ? [NSString stringWithFormat:T(@"%d file", @"%d files"), (int)[o->sharing count]] : [[o->sharing firstObject] lastPathComponent]; text(clipped(n, font(13, .3), 206), font(13, .3), w, s.width / 2, 84, 1);
            double v = shareSent; NSString *q = shareLive > 0 && !shareDone && v > 0 ? [NSString stringWithFormat:T(@"Invio %d%%", @"Sending %d%%"), (int)(v * 100)] : shareDone ? T(@"Inviato", @"Sent") : T(@"iPhone sullo stesso Wi-Fi", @"iPhone on the same Wi-Fi"); text(q, font(12, 0), shareDone ? green() : soft(), s.width / 2, 64, 1); return;
        }
        NSString *t = o->qrWifi ? [T(@"Wi-Fi: ", @"Wi-Fi: ") stringByAppendingString:o->qrNet] : isLink(o->qrText) ? [[NSURL URLWithString:o->qrText] host] : [NSString stringWithFormat:T(@"Testo, %d caratteri", @"Text, %d characters"), (int)[o->qrText length]];
        text(clipped(t, font(12, .23), 206), font(12, .23), soft(), s.width / 2, 62, 1);
    } else if (o->mode == DISK) {
        driveRow(o->drive, 24, s.height / 2, 150);
    } else if (o->mode == PICK) {
        text(T(@"Converti in", @"Convert to"), font(14, .3), w, 24, s.height / 2, 0);
    } else if (o->mode == WORK) {
        CGFloat m = s.height / 2; NSString *t = o->workTitle; id f = font(13, .3);
        if ([t sizeWithAttributes:@{ @"NSFont": f }].width > 180) { while ([t length] > 1 && [[t stringByAppendingString:@"…"] sizeWithAttributes:@{ @"NSFont": f }].width > 180) t = [t substringToIndex:[t rangeOfComposedCharacterSequenceAtIndex:[t length] - 1].location]; t = [t stringByAppendingString:@"…"]; }
        text(t, f, w, 20, m, 0); double v = o->workPart < 0 ? 0 : o->workPart > 1 ? 1 : o->workPart;
        [RGB(255, 255, 255, .2) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(212, m - 3, 110, 6) xRadius:3 yRadius:3] fill];
        [green() setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(212, m - 3, 6 + 104 * v, 6) xRadius:3 yRadius:3] fill];
        text([NSString stringWithFormat:@"%d%%", (int)(v * 100)], digits(13, .3), w, 368, m, 2);
    } else if (o->mode == LOAD) {
        CGFloat m = s.height / 2; BOOL full = o->loadSeen > .995; double v = full ? 1 : o->loadSeen;
        text([NSString stringWithFormat:full ? T(@"Installo la %@", @"Installing %@") : T(@"Scarico la %@", @"Downloading %@"), o->loadName], font(13, .3), w, 20, m, 0);
        [RGB(255, 255, 255, .2) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(178, m - 3, 130, 6) xRadius:3 yRadius:3] fill];
        [green() setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(178, m - 3, 6 + 124 * v, 6) xRadius:3 yRadius:3] fill];
        text([NSString stringWithFormat:@"%d%%", (int)(v * 100)], digits(13, .3), w, s.width - 20, m, 2);
    } else if (o->mode == HOME) {
        CGFloat x = (s.width - [o rowWidth]) / 2, m = s.height - 32;
        CGFloat low = [o->drives count] * 46.0;
        for (NSUInteger i = 0; i < [o->drives count]; i++) driveRow([o->drives objectAtIndex:i], 24, s.height - 82 - i * 46.0, 150);
        if (low > 0) { [RGB(255, 255, 255, .12) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(24, s.height - 61, s.width - 48, 1) xRadius:.5 yRadius:.5] fill]; }
        if (o->powering) {
            batteryGlyph(x + 2, m, o->bat); NSString *pc = charge(o->bat); id f = digits(17, .3);
            text(pc, f, w, x + 44, m + 9, 0); text(batteryState(o->bat), font(11, 0), soft(), x + 44, m - 10, 0);
            if (o->bat.service) text(T(@"Da controllare", @"Needs service"), font(11, .23), orange(), x + 52 + [pc sizeWithAttributes:@{ @"NSFont": f }].width, m + 9, 0);
        } else if (o->framing) {
        } else if (o->picking) text([NSString stringWithFormat:@"%d min", o->custom], digits(17, .3), w, x + 75, m, 1);
        else if (o->running) {
            int t = [o seconds]; NSString *c = t >= 3600 ? [NSString stringWithFormat:@"%d:%02d:%02d", t / 3600, t / 60 % 60, t % 60] : [NSString stringWithFormat:@"%d:%02d", t / 60, t % 60];
            text(c, digits(21, .3), o->paused ? soft() : w, x, m, 0);
        }
    }
}
@end

@interface Carry : NSView @end
@implementation Carry
- (void)drawRect:(NSRect)r { [(NSImage*)[NSImage imageNamed:@"NSApplicationIcon"] drawInRect:[self bounds]]; }
- (BOOL)acceptsFirstMouse:(id)e { return YES; }
- (BOOL)mouseDownCanMoveWindow { return NO; }
- (void)mouseDown:(NSEvent*)e {}
- (void)mouseDragged:(NSEvent*)e { NSDraggingItem *d = [[NSDraggingItem alloc] initWithPasteboardWriter:[NSURL fileURLWithPath:[[NSBundle mainBundle] bundlePath]]]; [d setDraggingFrame:[self bounds] contents:[NSImage imageNamed:@"NSApplicationIcon"]]; [self beginDraggingSessionWithItems:@[ d ] event:e source:self]; }
- (NSUInteger)draggingSession:(id)s sourceOperationMaskForDraggingContext:(NSInteger)c { return c == 0 ? 1 | 2 | 4 : 0; }
@end

@interface Paint : Face @end
@implementation Paint
- (NSView*)hitTest:(NSPoint)p { return nil; }
@end

static void powerChanged(void *ctx);
typedef struct { unsigned sig, num; } HotKeyID; typedef struct { unsigned cls, kind; } EventType;
extern void *GetApplicationEventTarget(void);
extern int InstallEventHandler(void *target, int (*fn)(void*, void*, void*), unsigned long n, const EventType *t, void *ctx, void **out);
extern int UnregisterEventHotKey(void *k);
extern int RegisterEventHotKey(unsigned code, unsigned mods, HotKeyID i, void *target, unsigned opt, void **out);
static int hotKey(void *c, void *e, void *x);
extern void *FSEventStreamCreate(void *a, void (*cb)(void*, void*, unsigned long, void*, const unsigned*, const unsigned long long*), void *ctx, void *paths, unsigned long long since, double latency, unsigned flags);
extern void FSEventStreamScheduleWithRunLoop(void *s, void *l, id mode); extern unsigned char FSEventStreamStart(void *s); extern void FSEventStreamStop(void *s); extern void FSEventStreamInvalidate(void *s); extern void FSEventStreamRelease(void *s);
static void fileEvents(void *s, void *x, unsigned long n, void *paths, const unsigned *f, const unsigned long long *ids);
static void *keyTap(void *p, unsigned type, void *e, void *x);
static void *gTap;
static BOOL listenAccess(const char *n) { _Bool (*f)(void) = (_Bool (*)(void))dlsym((void*)-2, n); return f && f(); }
static BOOL keysOn(void) { return listenAccess("AXIsProcessTrusted") || listenAccess("CGPreflightListenEventAccess"); }
static void askKeys(void) { _Bool (*f)(void*) = (_Bool (*)(void*))dlsym((void*)-2, "AXIsProcessTrustedWithOptions"); if (f) f((__bridge void*)@{ @"AXTrustedCheckOptionPrompt": @YES }); }
static BOOL granted(const char *n) { return !dlsym((void*)-2, n) || listenAccess(n); }

#include "arrange.h"
static void install(NSString *app, NSString *vol, NSString *dir) {
    id z = [NSFileHandle fileHandleWithNullDevice]; NSTask *t = [NSTask new]; [t setLaunchPath:@"/bin/bash"]; [t setStandardInput:z]; [t setStandardOutput:z]; [t setStandardError:z];
    [t setArguments:@[ @"-c", @"set -m; S=\"$(/usr/bin/mktemp -d)/setup.sh\"; /bin/cp \"$0/Contents/Resources/setup.sh\" \"$S\" && /bin/bash \"$S\" \"$0\" \"$1\" \"$2\" </dev/null >/dev/null 2>&1 &", app, vol ? vol : @"", dir ? dir : @"" ]]; [t launch]; [t waitUntilExit];
}
static int firstRun(void) {
    [APP setActivationPolicy:1]; [APP activateIgnoringOtherApps:YES]; NSAlert *a = [NSAlert new]; [a setMessageText:T(@"Installare Lost Island?", @"Install Lost Island?")];
    [a setInformativeText:T(@"L’app viene copiata nelle Applicazioni e si apre da sola, anche quando accendi il Mac. Puoi cambiarlo nelle Preferenze.", @"The app is copied to Applications and opens by itself, also at login. You can change this in Preferences.")]; [a addButtonWithTitle:T(@"Installa", @"Install")]; [a addButtonWithTitle:T(@"Annulla", @"Cancel")];
    if ([a runModal] != 1000) return 0;
    install([[NSBundle mainBundle] bundlePath], nil, nil); for (int i = 0; i < 90; i++) usleep(1000000);
    a = [NSAlert new]; [a setMessageText:T(@"Installazione non riuscita", @"Installation failed")]; [a setInformativeText:T(@"Riprova. Se succede ancora, il motivo è nel file Libreria > Logs > Lost Island.log.", @"Try again. If it keeps failing, the reason is in Library > Logs > Lost Island.log.")]; [a addButtonWithTitle:@"OK"]; [a runModal]; return 1;
}
@implementation Island
#include "design.h"
- (int)seconds { double s = paused ? left : end - [NSDate timeIntervalSinceReferenceDate]; return s > 0 ? (int)(s + .999) : 0; }

- (void)chip:(NSString*)t x:(CGFloat)x y:(CGFloat)y w:(CGFloat)w strong:(BOOL)strong act:(void(^)(void))a {
    Chip *c = [[Chip alloc] initWithFrame:R(x, y, w, 28)]; c->title = t; c->act = a; c->strong = strong; [c setAccessibilityLabel:t]; [face addSubview:c];
}
- (void)step:(int)d { int v = custom; if (d > 0) v = v < 10 ? v + 1 : (v / 5 + 1) * 5; else v = v <= 10 ? v - 1 : (v - 1) / 5 * 5; custom = v < 1 ? 1 : v > 999 ? 999 : v; typed = NO; [face setNeedsDisplay:YES]; }
- (void)startPicking { picking = YES; typed = NO; [self refreshHome]; [panel makeKeyWindow]; }
- (void)stopPicking { picking = NO; [self refreshHome]; }
- (void)startCustom { if (custom < 1) custom = 1; [[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithInt:custom] forKey:@"minutes"]; [self startMinutes:custom]; }
- (void)openCalc { picking = NO; [self show:CALC]; [panel makeKeyWindow]; }
- (void)press:(char)k { calcPush(calc, &calcDone, k); if (calcCopied) { calcCopied = NO; copyChip->title = T(@"Copia", @"Copy"); [copyChip setNeedsDisplay:YES]; } [face setNeedsDisplay:YES]; }
- (void)copyResult {
    double v = calcDone ? calcAns : calcEval(calc); if (v - v != 0) return;
    NSPasteboard *b = [NSPasteboard generalPasteboard]; [b clearContents]; [b setString:formatted(v, NO) forType:@"public.utf8-plain-text"]; clipCount = [b changeCount];
    calcCopied = YES; copyChip->title = T(@"Copiato", @"Copied"); [copyChip setNeedsDisplay:YES];
}
- (BOOL)command:(NSEvent*)e {
    if (!([e modifierFlags] & (1 << 20))) return NO;
    if (mode == SEA && seaStep == 0) {
        id f = [panel firstResponder]; int k = [e keyCode]; SEL a = k == 0 ? @selector(selectAll:) : k == 7 ? @selector(cut:) : k == 8 ? @selector(copy:) : k == 9 ? @selector(paste:) : 0; if (!a || ![f respondsToSelector:a]) return NO;
        if (k == 0) [f selectAll:nil]; else if (k == 7) [f cut:nil]; else if (k == 8) [f copy:nil]; else [f paste:nil]; return YES;
    }
    if (mode == DESIGN && [e keyCode] == 9) { if (kit == 0 && [self takeTint:[[NSPasteboard generalPasteboard] stringForType:@"public.utf8-plain-text"] loose:YES]) [self again]; return YES; }
    if ([e keyCode] == 7) return YES;
    if (mode != CALC || [e keyCode] != 8) return NO;
    [self copyResult]; return YES;
}
- (BOOL)key:(NSEvent*)e {
    int k = [e keyCode]; NSString *t = [e characters]; unichar c = [t length] ? [t characterAtIndex:0] : 0; if ([e modifierFlags] & (1 << 20)) return NO;
    if (mode == CALC) {
        if (k == 53) [self hide];
        else if (k == 36 || k == 76 || c == '=') [self press:'='];
        else if (k == 51) [self press:'<'];
        else if (k == 71 || k == 117 || c == 'c' || c == 'C') [self press:'C'];
        else if (c == ',' || c == '.') [self press:'.'];
        else if (c == 'x' || c == 'X') [self press:'*'];
        else if (c == ':') [self press:'/'];
        else if ((c >= '0' && c <= '9') || c == '+' || c == '-' || c == '*' || c == '/' || c == '%') [self press:(char)c];
        return YES;
    }
    if (mode == SEA) { if (k == 53) [self hide]; return YES; }
    if (mode == DESIGN) { [self designKey:k letter:c]; return YES; }
    if (mode == CROP) { if (k == 53) [self hide]; else if (k == 36 || k == 76) [self cropDone]; return YES; }
    if (mode == HOME && picking) {
        if (k == 53) [self stopPicking];
        else if (k == 36 || k == 76) [self startCustom];
        else if (k == 126 || c == '+') [self step:1];
        else if (k == 125 || c == '-') [self step:-1];
        else if (k == 51) { custom /= 10; typed = YES; }
        else if (c >= '0' && c <= '9') { int v = typed ? custom * 10 + c - '0' : c - '0'; if (v <= 999) custom = v; typed = YES; }
        [face setNeedsDisplay:YES]; return YES;
    }
    return NO;
}

- (NSSize)clipSize {
    CGFloat w = (clipIcon ? 41 : 18) + [clipTitle sizeWithAttributes:@{ @"NSFont": font(13, .3) }].width + 18; if ([clipText length]) w += 12 + [clipText sizeWithAttributes:@{ @"NSFont": font(13, 0) }].width; return S(w, 36);
}
- (void)clip:(int)kind {
    if (kind == 0 && [self seeTint]) return;
    if (mode != HIDDEN && mode != CLIP && mode != WORK) return;
    NSPasteboard *b = [NSPasteboard generalPasteboard]; NSArray *y = [b types]; if (![y count]) return;
    if ([y containsObject:@"org.nspasteboard.TransientType"] || [y containsObject:@"org.nspasteboard.AutoGeneratedType"]) return;
    NSString *t = @"";
    if (![y containsObject:@"org.nspasteboard.ConcealedType"]) {
        NSArray *f = [y containsObject:@"public.file-url"] ? [b readObjectsForClasses:@[ [NSURL class] ] options:@{ @"NSPasteboardURLReadingFileURLsOnlyKey": @YES }] : nil;
        NSString *p = [b stringForType:@"public.utf8-plain-text"];
        if ([f count] > 1) t = [NSString stringWithFormat:T(@"%d file", @"%d files"), (int)[f count]];
        else if ([f count] == 1) t = [[[f firstObject] path] lastPathComponent];
        else if ([p length]) t = [[NSUserDefaults standardUserDefaults] boolForKey:@"peek"] ? p : @"";
        else if ([y containsObject:@"public.tiff"] || [y containsObject:@"public.png"]) t = T(@"Immagine", @"Image");
        if ([t length] > 400) t = [t substringToIndex:[t rangeOfComposedCharacterSequenceAtIndex:400].location];
        t = [[t componentsSeparatedByString:@"\n"] componentsJoinedByString:@" "]; t = [[t componentsSeparatedByString:@"\r"] componentsJoinedByString:@" "]; t = [[t componentsSeparatedByString:@"\t"] componentsJoinedByString:@" "];
        t = [t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if ([t length] > 28) t = [[t substringToIndex:[t rangeOfComposedCharacterSequenceAtIndex:27].location] stringByAppendingString:@"…"];
    }
    [self say:kind == 0 ? T(@"Copiato", @"Copied") : kind == 1 ? T(@"Tagliato", @"Cut") : T(@"Incollato", @"Pasted") text:t icon:kind == 0 ? @"doc.on.doc" : kind == 1 ? @"scissors" : @"doc.on.clipboard" seconds:1.2];
}
- (void)say:(NSString*)a text:(NSString*)b icon:(NSString*)i seconds:(double)s {
    if (mode != HIDDEN && mode != CLIP && mode != WORK) return;
    clipTitle = a; clipText = b; clipIcon = symbol(i); [self show:CLIP]; [self performSelector:@selector(hide) withObject:nil afterDelay:s];
}
- (BOOL)inFinder { return [[[[NSWorkspace sharedWorkspace] frontmostApplication] bundleIdentifier] isEqualToString:@"com.apple.finder"]; }
- (void)trashed { if ([self inFinder]) [self say:T(@"Nel cestino", @"Moved to Trash") text:@"" icon:@"trash" seconds:1.2]; }
- (void)cutNone {
    if (!cutWait) return;
    cutWait = NO; if (![self inFinder]) [self say:T(@"Niente da tagliare", @"Nothing to cut") text:@"" icon:@"scissors" seconds:1.5];
}
- (BOOL)clipOff { return [[NSUserDefaults standardUserDefaults] boolForKey:@"clipOff"]; }
- (void)listen {
    if (gTap || !keysOn()) return;
    gTap = CGEventTapCreate(1, 1, 1, 1ull << 10, keyTap, 0); if (!gTap) return;
    void *src = CFMachPortCreateRunLoopSource(0, gTap, 0); if (src) { CFRunLoopAddSource(CFRunLoopGetMain(), src, kCFRunLoopCommonModes); CFRelease(src); } CGEventTapEnable(gTap, ![self clipOff]);
}
- (void)pressed:(int)k {
    if ([self clipOff]) return;
    double now = [NSDate timeIntervalSinceReferenceDate];
    if (k == 51) { [self performSelector:@selector(trashed) withObject:nil afterDelay:0]; return; }
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(cutNone) object:nil]; cutWait = k == 7 && mode != CALC; if (cutWait) [self performSelector:@selector(cutNone) withObject:nil afterDelay:.8];
    if (k == 9) { [self performSelector:@selector(pasted) withObject:nil afterDelay:0]; return; }
    cmdAt = now; cutAt = k == 7 ? now : 0; [self watchAfter:.02];
}
- (void)pasted { [self clip:2]; if ([self inFinder]) [self track]; }

- (NSArray*)pathsOn:(NSPasteboard*)b save:(BOOL)save {
    NSMutableArray *l = [NSMutableArray new]; NSArray *u = [b readObjectsForClasses:@[ [NSURL class] ] options:@{ @"NSPasteboardURLReadingFileURLsOnlyKey": @YES }];
    for (NSUInteger i = 0; i < [u count]; i++) {
        NSString *p = [[u objectAtIndex:i] path]; if (!p) continue;
        if (save && [p rangeOfString:@"/var/folders/"].location != NSNotFound) { NSString *e = [p pathExtension], *c = [e length] ? freePath(ownFolder(), [[p lastPathComponent] stringByDeletingPathExtension], e) : nil; if (c && [FM copyItemAtPath:p toPath:c error:0]) p = c; }
        [l addObject:p];
    }
    if ([l count] || !save) return l;
    NSData *d = [b dataForType:@"public.png"]; if (!d) { NSData *t = [b dataForType:@"public.tiff"]; if (t) d = [[NSBitmapImageRep imageRepWithData:t] representationUsingType:4 properties:@{}]; }
    if (d) { NSString *p = freePath(ownFolder(), T(@"Immagine", @"Image"), @"png"); if ([d writeToFile:p atomically:YES]) [l addObject:p]; }
    return l;
}
- (int)zones:(int*)l { int n = 0; if (dropKind == WORDS) { l[0] = 4; return 1; } l[n++] = 0; if ([formatsFor(dropKind) count]) l[n++] = 1; if (dropKind == IMAGE && dropCount == 1) l[n++] = 3; l[n++] = 2; if (dropKind == IMAGE && dropCount == 1 && [self designOn]) l[n++] = 6; l[n++] = 5; return n; }
- (CGFloat)dropWidth { int l[6], n = [self zones:l]; return dropKind == WORDS ? 230 : 20 + (n > 5 ? 120 : 136) * n; }
- (void)cropPath:(NSString*)p {
    crop = [[Crop alloc] initWithFrame:R(16, 12, 548, 358)]; if (![crop load:p]) { crop = nil; [self hide]; [self say:T(@"Non riesco ad aprirla", @"Can’t open it") text:[p lastPathComponent] icon:@"exclamationmark.triangle" seconds:2.5]; return; }
    cropPick = 0; cropFlip = NO; [self show:CROP]; [panel makeKeyWindow];
}
- (void)ratio:(int)k { static const double a[] = { 0, 1, 3, 4, 9 }, b[] = { 1, 1, 4, 5, 16 }; cropPick = k; [crop fit:k ? cropFlip ? b[k] / a[k] : a[k] / b[k] : 0]; [self fillFace:[face bounds].size]; }
- (void)flip { cropFlip = !cropFlip; [self ratio:cropPick]; }
- (void)cropDone { if (!crop) return; Crop *c = crop; [self hide]; [self performSelectorInBackground:@selector(cropWork:) withObject:c]; }
- (void)cropWork:(Crop*)c { @autoreleasepool { NSString *o = cropped(c->path, [c pixels], c->iw, c->ih); [self performSelectorOnMainThread:@selector(cropSaved:) withObject:o ? @[ o ] : @[] waitUntilDone:NO]; } }
- (void)cropSaved:(NSArray*)l { if ([l count]) [self dropFiles:l]; else [self say:T(@"Non riuscito", @"Didn’t work") text:T(@"l’originale è intatto", @"the original is untouched") icon:@"exclamationmark.triangle" seconds:3]; }
- (void)shoot {
    if (!granted("CGPreflightScreenCaptureAccess")) { [self hide]; [self rightsPage]; return; }
    framing = YES; [self refreshHome];
}
- (void)take:(int)k {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(countShot) object:nil]; shotKind = k; [self hide]; if (k == 3) { shotWait = 5; [self countShot]; return; }
    shooting = YES; [self performSelector:@selector(shootNow) withObject:nil afterDelay:.45];
}
- (void)countShot {
    if (shotWait < 1) { [self take:0]; return; }
    [self say:T(@"Screenshot tra", @"Screenshot in") text:[NSString stringWithFormat:@"%d", shotWait--] icon:@"camera" seconds:2]; [self performSelector:@selector(countShot) withObject:nil afterDelay:1];
}
- (void)shootNow { [panel orderOut:nil]; [self performSelectorInBackground:@selector(shootWork:) withObject:[NSNumber numberWithInt:shotKind ? 1 : (int)[[NSScreen screens] count]]]; }
- (void)shootWork:(NSNumber*)n { @autoreleasepool {
    NSDateFormatter *d = [NSDateFormatter new]; [d setDateFormat:@"yyyy-MM-dd HH.mm.ss"]; NSString *b = [T(@"Schermata ", @"Screenshot ") stringByAppendingString:[d stringFromDate:[NSDate date]]]; NSMutableArray *l = [NSMutableArray new], *a = [NSMutableArray new]; [a addObject:@"-x"]; if (shotKind) { [a addObject:@"-i"]; [a addObject:shotKind == 1 ? @"-s" : @"-w"]; }
    for (int i = 0; i < [n intValue]; i++) { NSString *p = freePath([self shotFolder], i ? [NSString stringWithFormat:@"%@ (%d)", b, i + 1] : b, @"png"); [l addObject:p]; [a addObject:p]; }
    NSTask *t = [NSTask new]; [t setLaunchPath:@"/usr/sbin/screencapture"]; [t setArguments:a]; [t launch]; [t waitUntilExit];
    NSMutableArray *ok = [NSMutableArray new]; for (NSUInteger i = 0; i < [l count]; i++) if (fileSize([l objectAtIndex:i]) > 0) [ok addObject:[l objectAtIndex:i]];
    [self performSelectorOnMainThread:@selector(shot:) withObject:ok waitUntilDone:NO];
} }
- (void)shot:(NSArray*)l { shooting = NO; if ([l count] || !shotKind) [self cropSaved:l]; }
- (NSString*)tabOn:(NSPasteboard*)b {
    if (![b availableTypeFromArray:@[ @"org.mozilla.custom-clipdata" ]]) return nil;
    NSData *d = [b dataForType:@"org.mozilla.custom-clipdata"]; const unsigned char *c = [d bytes]; long n = (long)[d length];
    for (long i = 0; i + 14 < n; i++) if (c[i] == 'h' && !c[i + 1] && c[i + 2] == 't' && !c[i + 3] && c[i + 4] == 't' && !c[i + 5] && c[i + 6] == 'p') {
        char o[2100]; int k = 0; while (i + 1 < n && k < 2099 && !c[i + 1] && c[i] > 32 && c[i] < 127) { o[k++] = (char)c[i]; i += 2; } o[k] = 0; NSString *t = [NSString stringWithUTF8String:o]; if (isLink(t) && [t length] > 10) return t;
    }
    return nil;
}
- (NSString*)wordsOn:(NSPasteboard*)b {
    NSString *t = [b availableTypeFromArray:@[ @"public.url" ]] ? [b stringForType:@"public.url"] : nil; if (![t length]) t = [self tabOn:b]; if (![t length]) t = [b availableTypeFromArray:@[ @"public.utf8-plain-text" ]] ? [b stringForType:@"public.utf8-plain-text"] : nil;
    t = [t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; return [t length] && ![t hasPrefix:@"file:"] ? t : nil;
}
- (void)openQR {
    NSPasteboard *b = [NSPasteboard generalPasteboard]; NSArray *l = [b availableTypeFromArray:@[ @"public.file-url" ]] ? [self pathsOn:b save:NO] : nil; NSString *w = [l count] ? nil : [self wordsOn:b];
    if (![l count] && !w && [b availableTypeFromArray:@[ @"public.png", @"public.tiff" ]]) l = [self pathsOn:b save:YES];
    if ([l count]) [self share:l]; else if (w) [self qr:w]; else { [self hide]; [self say:T(@"Prima copia qualcosa", @"Copy something first") text:T(@"link, testo o file", @"link, text or file") icon:@"qrcode" seconds:3]; }
}
- (void)share:(NSArray*)l {
    [self hide]; if ([l count] > 20) { [self say:T(@"Al massimo 20 file", @"20 files at most") text:T(@"oppure una cartella", @"or one folder") icon:@"qrcode" seconds:3]; return; }
    BOOL slow = NO; for (NSUInteger i = 0; i < [l count]; i++) { BOOL d = NO; [FM fileExistsAtPath:[l objectAtIndex:i] isDirectory:&d]; if (d) slow = YES; }
    if (slow) [self say:T(@"Preparo la cartella", @"Preparing the folder") text:@"" icon:@"qrcode" seconds:600];
    [self performSelectorInBackground:@selector(shareReady:) withObject:l];
}
- (void)shareReady:(NSArray*)l { @autoreleasepool {
    NSMutableArray *o = [NSMutableArray new]; NSString *dir = nil;
    for (NSUInteger i = 0; i < [l count]; i++) {
        NSString *p = [l objectAtIndex:i]; BOOL d = NO; if (![FM fileExistsAtPath:p isDirectory:&d]) continue; if (!d) { [o addObject:p]; continue; }
        if (!dir) { dir = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"Lost Island %u", arc4random_uniform(1000000000)]]; [FM createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:0]; }
        NSString *z = freePath(dir, [p lastPathComponent], @"zip"); if ([self tool:@"/usr/bin/ditto" with:@[ @"-c", @"-k", @"--sequesterRsrc", @"--keepParent", p, z ]] == 0) [o addObject:z];
    }
    [self performSelectorOnMainThread:@selector(shareStart:) withObject:dir ? @[ o, dir ] : @[ o ] waitUntilDone:NO];
} }
- (void)shareStart:(NSArray*)a {
    NSArray *l = [a objectAtIndex:0]; NSString *dir = [a count] > 1 ? [a objectAtIndex:1] : nil; if (mode == CLIP) [self hide]; unsigned ip = wifiAddress(); unsigned short port = 0; int door = [l count] && ip && !BUSY(mode) ? openDoor(ip, &port) : -1;
    if (door < 0) { if (dir) [FM removeItemAtPath:dir error:0]; if (!BUSY(mode)) { [self hide]; [self say:[l count] && !ip ? T(@"Collega il Mac al Wi-Fi", @"Connect your Mac to Wi-Fi") : T(@"Non riuscito", @"Didn’t work") text:@"" icon:@"exclamationmark.triangle" seconds:3]; } return; }
    unsigned char r[12]; arc4random_buf(r, 12); NSMutableString *token = [NSMutableString new]; for (int i = 0; i < 12; i++) [token appendFormat:@"%02x", r[i]];
    int n = (int)[l count]; Share *f = calloc((unsigned long)n, sizeof(Share)); for (int i = 0; i < n; i++) { NSString *p = [l objectAtIndex:i], *m = mimeOf(p); f[i].path = strdup([p UTF8String]); f[i].name = strdup([percent([p lastPathComponent]) UTF8String]); f[i].mime = strdup([m UTF8String]); f[i].attach = !([m hasPrefix:@"image"] || [m hasPrefix:@"video"]); f[i].size = (long)fileSize(p); }
    int gen = ++shareGen; shareDone = 0; shareSent = 0; shareLive = 0; const char *t = strdup([token UTF8String]), *page = strdup([sharePage(l, token) UTF8String]); NSObject *keep = l;
    [self detach:^{
        (void)keep; while (gen == shareGen) {
            struct Poll q = { door, 1, 0 }; if (poll(&q, 1, 300) <= 0) continue; int c = accept(door, 0, 0); if (c < 0) continue; if (shareLive > 11) { close(c); continue; }
            __sync_fetch_and_add(&shareLive, 1); [(Island*)gDelegate detach:^{ serveOne(c, t, f, n, page); if (gen == shareGen) __sync_fetch_and_sub(&shareLive, 1); }];
        }
        close(door);
    }];
    sharing = l; shareTmp = dir; qrNet = nil; qrWifi = NO; qrText = [NSString stringWithFormat:@"http://%u.%u.%u.%u:%u/%@", ip & 255, ip >> 8 & 255, ip >> 16 & 255, ip >> 24, port, token]; shareAt = CACurrentMediaTime(); [self drawQR]; if (mode != QR) { [self shareEnd]; return; }
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(hide) object:nil];
    shareTimer = [NSTimer timerWithTimeInterval:.5 target:self selector:@selector(shareTick) userInfo:nil repeats:YES]; [[NSRunLoop mainRunLoop] addTimer:shareTimer forMode:kCFRunLoopCommonModes];
}
- (void)detach:(void(^)(void))b { [self performSelectorInBackground:@selector(runBlock:) withObject:b]; }
- (void)runBlock:(void(^)(void))b { @autoreleasepool { b(); } }
- (void)shareTick { if (mode != QR || !sharing) { [self shareEnd]; return; } double now = CACurrentMediaTime(); if (shareLive > 0) shareAt = now; [face setNeedsDisplay:YES]; if (now - shareAt > (shareDone ? 180 : 600)) [self hide]; }
- (void)shareEnd { if (!sharing) return; shareGen++; shareLive = 0; [shareTimer invalidate]; shareTimer = nil; sharing = nil; if (shareTmp) [FM removeItemAtPath:shareTmp error:0]; shareTmp = nil; }
- (void)qr:(NSString*)t {
    [self shareEnd];
    if ([[t dataUsingEncoding:4] length] > 900) { [self hide]; [self say:T(@"Testo troppo lungo", @"Text is too long") text:T(@"per un QR code", @"for a QR code") icon:@"qrcode" seconds:2.5]; return; }
    qrText = t; qrNet = nil; qrWifi = NO; [self drawQR];
    int n = (int)[t length]; if (n >= 8 && n <= 63 && !isLink(t) && [t rangeOfCharacterFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].location == NSNotFound) [self performSelectorInBackground:@selector(findNet:) withObject:t];
}
- (void)drawQR {
    qrPic = qrImage(qrWifi ? [NSString stringWithFormat:@"WIFI:T:WPA;S:%@;P:%@;;", guarded(qrNet), guarded(qrText)] : qrText, 186);
    if (!qrPic) { [self hide]; [self say:T(@"Non riuscito", @"Didn’t work") text:@"" icon:@"exclamationmark.triangle" seconds:2.5]; return; }
    [self show:QR]; [self performSelector:@selector(hide) withObject:nil afterDelay:90];
}
- (void)flipQR { qrWifi = !qrWifi; [self drawQR]; }
- (void)findNet:(NSString*)t { @autoreleasepool { NSString *n = wifiName(); if (n) [self performSelectorOnMainThread:@selector(foundNet:) withObject:@[ t, n ] waitUntilDone:NO]; } }
- (void)foundNet:(NSArray*)a { if (mode != QR || [a objectAtIndex:0] != qrText) return; qrNet = [a objectAtIndex:1]; [self fillFace:[face bounds].size]; }
- (void)drop:(NSArray*)u {
    if (dropped == 5) { [self share:u]; return; }
    if (dropped == 6) { if (mode != DESIGN) [self hide]; [self paletteFrom:[u firstObject]]; return; }
    if (dropped == 0) { [self dropFiles:u]; return; }
    if (dropped == 3) { [self cropPath:[u firstObject]]; return; }
    if (jobBusy) { mode = HIDDEN; [self say:T(@"C’è già un file in lavorazione", @"Another file is in progress") text:@"" icon:@"hourglass" seconds:2]; return; }
    dropPaths = u; dropKind = kindOfAll(u);
    if (dropped == 2) { [self start:2 format:nil]; return; }
    if (![formatsFor(dropKind) count]) { [self dropFiles:u]; return; }
    [self show:PICK]; [self performSelector:@selector(hide) withObject:nil afterDelay:30];
}
- (void)start:(int)k format:(NSString*)f {
    if (jobBusy || ![dropPaths count]) return;
    jobKind = k; jobFormat = f; jobIn = dropPaths; jobPart = 0; jobStop = NO; jobBusy = YES; workAway = NO; jobStart = [NSDate timeIntervalSinceReferenceDate]; [self hide]; [self startWork];
    [self performSelectorInBackground:@selector(work) withObject:nil];
}
- (void)workButton { if (jobBusy) jobStop = YES; else workAway = YES; [self hide]; }
- (void)startWork { if (workTimer) return; workTimer = [NSTimer timerWithTimeInterval:.25 target:self selector:@selector(workTick) userInfo:nil repeats:YES]; [[NSRunLoop mainRunLoop] addTimer:workTimer forMode:kCFRunLoopCommonModes]; }
- (void)workTick {
    if (stream) [self trackTick];
    if (!jobBusy && !stream) { [workTimer invalidate]; workTimer = nil; if (mode == WORK) [self hide]; return; }
    double now = [NSDate timeIntervalSinceReferenceDate]; BOOL ready;
    if (jobBusy) { workPart = jobPart; NSString *n = [jobIn count] > 1 ? [NSString stringWithFormat:T(@"%d file", @"%d files"), (int)[jobIn count]] : [[jobIn firstObject] lastPathComponent]; workTitle = [(jobKind == 1 ? T(@"Converto ", @"Converting ") : T(@"Comprimo ", @"Compressing ")) stringByAppendingString:n]; ready = now - jobStart > .5 && !jobStop; }
    else { workPart = trackTotal > 0 ? trackDone / trackTotal : 0; NSString *n = [trackSrc count] > 1 ? [NSString stringWithFormat:T(@"%d elementi", @"%d items"), (int)[trackSrc count]] : [[trackSrc firstObject] lastPathComponent]; workTitle = [T(@"Copio ", @"Copying ") stringByAppendingString:n]; ready = trackTotal > 2e7 && [[trackRoots allKeys] count] && now - trackStart > 1 && trackDone < trackTotal * .98; }
    if (mode == HIDDEN && ready && !workAway) { if (!jobBusy) trackShown = YES; [self show:WORK]; } else if (mode == WORK) [face setNeedsDisplay:YES];
}
- (BOOL)run:(NSString*)tool with:(NSArray*)a in:(NSString*)dir watch:(NSString*)out of:(double)total {
    NSTask *t = [NSTask new]; [t setLaunchPath:tool]; [t setArguments:a]; if (dir) [t setCurrentDirectoryPath:dir]; id z = [NSFileHandle fileHandleWithNullDevice]; [t setStandardInput:z]; [t setStandardOutput:z]; [t setStandardError:z]; [t launch];
    while ([t isRunning]) { usleep(60000); if (jobStop) [t terminate]; if (out && total > 0) { double v = fileSize(out) / total; jobPart = v > .95 ? .95 : v; } }
    [t waitUntilExit]; return [t terminationStatus] == 0;
}
- (BOOL)export:(NSString*)src to:(NSString*)out preset:(NSString*)p type:(NSString*)type at:(int)i of:(int)n {
    [[NSBundle bundleWithPath:@"/System/Library/Frameworks/AVFoundation.framework"] load];
    id a = [NSClassFromString(@"AVURLAsset") URLAssetWithURL:[NSURL fileURLWithPath:src] options:nil]; id e = a ? [NSClassFromString(@"AVAssetExportSession") exportSessionWithAsset:a presetName:p] : nil; if (!e) return NO;
    [e setOutputURL:[NSURL fileURLWithPath:out]]; [e setOutputFileType:type]; [e exportAsynchronouslyWithCompletionHandler:^{}];
    while ([e status] < 3) { usleep(100000); jobPart = (i + [e progress]) / n; if (jobStop) [e cancelExport]; }
    return [e status] == 3;
}
- (void)work { @autoreleasepool {
    NSMutableArray *made = [NSMutableArray new]; int n = (int)[jobIn count], bad = 0, same = 0; Kind k = kindOfAll(jobIn); BOOL zip = jobKind == 2 && k != IMAGE && k != VIDEO;
    if (zip && n > 1) {
        NSMutableDictionary *names = [NSMutableDictionary new]; for (int i = 0; i < n; i++) [names setObject:@1 forKey:[[[jobIn objectAtIndex:i] lastPathComponent] lowercaseString]];
        if ((int)[[names allKeys] count] == n) {
            NSString *first = [jobIn firstObject], *d = [first stringByDeletingLastPathComponent]; if (![FM isWritableFileAtPath:d]) d = ownFolder(); NSString *out = freePath(d, T(@"Archivio", @"Archive"), @"zip"); BOOL ok = YES;
            for (int i = 0; i < n && ok && !jobStop; i++) { NSString *p = [jobIn objectAtIndex:i]; ok = [self run:@"/usr/bin/zip" with:@[ @"-r", @"-q", @"-y", @"-X", out, [@"./" stringByAppendingString:[p lastPathComponent]], @"-x", @"*.DS_Store" ] in:[p stringByDeletingLastPathComponent] watch:nil of:0]; jobPart = (i + 1.0) / n; }
            if (ok && !jobStop) [made addObject:out]; else { bad = 1; [FM removeItemAtPath:out error:0]; }
            n = 0;
        }
    }
    for (int i = 0; i < n && !jobStop; i++) { @autoreleasepool {
        NSString *p = [jobIn objectAtIndex:i], *out = nil; BOOL ok = NO; jobPart = (double)i / n;
        if (zip) { out = freePath([FM isWritableFileAtPath:[p stringByDeletingLastPathComponent]] ? [p stringByDeletingLastPathComponent] : ownFolder(), [p lastPathComponent], @"zip"); ok = [self run:@"/usr/bin/ditto" with:@[ @"-c", @"-k", @"--sequesterRsrc", @"--keepParent", p, out ] in:nil watch:n == 1 ? out : nil of:treeSize(p)]; }
        else if (k == IMAGE) {
            NSString *f = jobKind == 2 ? @"JPG" : jobFormat; out = outputFor(p, jobKind == 2 ? T(@" compresso", @" compressed") : @"", [f lowercaseString]); BOOL jpg = [f isEqualToString:@"JPG"]; NSString *q = jobKind == 2 ? @"60" : @"92";
            if (jpg && hasAlpha(p)) ok = flatten(p, out, jobKind == 2 ? .6 : .92);
            else ok = [self run:@"/usr/bin/sips" with:jpg ? @[ @"-s", @"format", @"jpeg", @"-s", @"formatOptions", q, p, @"--out", out ] : @[ @"-s", @"format", [f lowercaseString], p, @"--out", out ] in:nil watch:nil of:0];
        } else if (k == VIDEO) {
            BOOL snd = [jobFormat isEqualToString:@"M4A"]; out = outputFor(p, jobKind == 2 ? T(@" compresso", @" compressed") : @"", snd ? @"m4a" : @"mp4");
            ok = [self export:p to:out preset:snd ? @"AVAssetExportPresetAppleM4A" : jobKind == 2 ? @"AVAssetExportPreset1280x720" : @"AVAssetExportPresetHighestQuality" type:snd ? @"com.apple.m4a-audio" : @"public.mpeg-4" at:i of:n];
        } else if (k == AUDIO) {
            BOOL wav = [jobFormat isEqualToString:@"WAV"]; out = outputFor(p, @"", wav ? @"wav" : @"m4a");
            ok = [self run:@"/usr/bin/afconvert" with:wav ? @[ @"-f", @"WAVE", @"-d", @"LEI16", p, out ] : @[ @"-f", @"m4af", @"-d", @"aac", @"-b", @"192000", p, out ] in:nil watch:nil of:0];
        } else if (k == DOCUMENT) { out = outputFor(p, @"", [jobFormat lowercaseString]); ok = [self run:@"/usr/bin/textutil" with:@[ @"-convert", [jobFormat lowercaseString], @"-noload", p, @"-output", out ] in:nil watch:nil of:0]; }
        if (ok && !jobStop && fileSize(out) > 0) {
            if (jobKind == 2 && !zip && fileSize(out) >= fileSize(p)) { [FM removeItemAtPath:out error:0]; same++; } else [made addObject:out];
        } else { if (out) [FM removeItemAtPath:out error:0]; bad++; }
    } }
    [self performSelectorOnMainThread:@selector(worked:) withObject:@[ made, [NSNumber numberWithInt:bad], [NSNumber numberWithInt:same] ] waitUntilDone:NO];
} }
- (void)worked:(NSArray*)a {
    NSArray *made = [a objectAtIndex:0]; int bad = [[a objectAtIndex:1] intValue], same = [[a objectAtIndex:2] intValue]; BOOL stop = jobStop; jobBusy = NO; if (mode == WORK) [self hide];
    if ([made count]) {
        NSMutableArray *u = [NSMutableArray new]; for (NSUInteger i = 0; i < [made count]; i++) [u addObject:[NSURL fileURLWithPath:[made objectAtIndex:i]]];
        if (BUSY(mode) || mode == DROP) { for (NSUInteger i = 0; i < [made count]; i++) if ((int)[files count] < [self cols] * 3 - 1) [files addObject:[made objectAtIndex:i]]; [self saveFiles]; } else [self dropURLs:u];
    } else if (stop) [self say:T(@"Annullato", @"Cancelled") text:@"" icon:@"xmark" seconds:1.5];
    else if (same && !bad) [self say:T(@"È già leggero", @"Already small") text:T(@"tieni l’originale", @"keep the original") icon:@"checkmark" seconds:2.5];
    else [self say:T(@"Non riuscito", @"Didn’t work") text:T(@"l’originale è intatto", @"the original is untouched") icon:@"exclamationmark.triangle" seconds:3];
}

- (void)track {
    [self stopTrack]; NSArray *l = [self pathsOn:[NSPasteboard generalPasteboard] save:NO]; if (![l count]) return;
    trackSrc = l; trackRoots = [NSMutableDictionary new]; trackSizes = [NSMutableDictionary new]; trackLive = [NSMutableArray new]; trackTotal = trackDone = 0; trackShown = NO; workAway = NO; trackStart = trackMoved = [NSDate timeIntervalSinceReferenceDate];
    stream = FSEventStreamCreate(0, fileEvents, 0, (__bridge void*)@[ @"/" ], ~0ull, .2, 1 | 2 | 16); if (!stream) return;
    FSEventStreamScheduleWithRunLoop(stream, CFRunLoopGetMain(), kCFRunLoopDefaultMode); FSEventStreamStart(stream); [self startWork]; [self performSelectorInBackground:@selector(measure:) withObject:l];
}
- (void)stopTrack { if (!stream) return; FSEventStreamStop(stream); FSEventStreamInvalidate(stream); FSEventStreamRelease(stream); stream = 0; }
- (void)measure:(NSArray*)l { @autoreleasepool { double t = 0; for (NSUInteger i = 0; i < [l count]; i++) t += treeSize([l objectAtIndex:i]); [self performSelectorOnMainThread:@selector(measured:) withObject:@[ l, [NSNumber numberWithDouble:t] ] waitUntilDone:NO]; } }
- (void)measured:(NSArray*)a { if ([a objectAtIndex:0] == trackSrc) { trackTotal = [[a objectAtIndex:1] doubleValue]; if (trackTotal < 2e7) [self stopTrack]; } }
- (void)file:(NSString*)p flags:(unsigned)f {
    if (!stream) return;
    NSArray *roots = [trackRoots allValues]; BOOL in = NO; for (NSUInteger i = 0; i < [roots count] && !in; i++) { NSString *o = [roots objectAtIndex:i]; in = [p isEqualToString:o] || [p hasPrefix:[o stringByAppendingString:@"/"]]; }
    if (!in) {
        if (!(f & 0x900)) return;
        NSString *n = [p lastPathComponent];
        for (NSUInteger i = 0; i < [trackSrc count]; i++) { NSString *q = [trackSrc objectAtIndex:i]; if ([trackRoots objectForKey:q] || [p hasSuffix:q] || [n compare:[q lastPathComponent] options:0] != 0) continue; if (![FM fileExistsAtPath:p]) continue; [trackRoots setObject:p forKey:q]; in = YES; break; }
        if (!in) return;
    }
    if (f & 0x20000) return;
    [trackLive removeObject:p]; [trackLive addObject:p]; if ([trackLive count] > 8) [trackLive removeObject:[trackLive firstObject]]; [self sized:p];
}
- (void)sized:(NSString*)p { double v = writtenSize(p), old = [[trackSizes objectForKey:p] doubleValue]; if (v == old) return; [trackSizes setObject:[NSNumber numberWithDouble:v] forKey:p]; trackDone += v - old; trackMoved = [NSDate timeIntervalSinceReferenceDate]; }
- (void)trackTick {
    double now = [NSDate timeIntervalSinceReferenceDate]; NSArray *l = [NSArray arrayWithArray:trackLive]; for (NSUInteger i = 0; i < [l count]; i++) [self sized:[l objectAtIndex:i]];
    NSArray *roots = [trackRoots allValues]; BOOL gone = [roots count] > 0; for (NSUInteger i = 0; i < [roots count] && gone; i++) if ([FM fileExistsAtPath:[roots objectAtIndex:i]]) gone = NO;
    if (trackTotal > 0 && [roots count] && trackDone >= trackTotal * .995) {
        BOOL told = trackShown && !workAway; [self stopTrack]; if (mode == WORK && !jobBusy) [self hide];
        if (told) [self say:T(@"Copia finita", @"Copy finished") text:[trackSrc count] == 1 ? [[trackSrc firstObject] lastPathComponent] : @"" icon:@"checkmark" seconds:2];
    } else if (gone || now - trackMoved > 45) [self stopTrack];
}
- (void)watch {
    double now = [NSDate timeIntervalSinceReferenceDate]; NSInteger n = [[NSPasteboard generalPasteboard] changeCount];
    if (n != clipCount) { clipCount = n; cutWait = NO; [self clip:now - cutAt < 1.5 ? 1 : 0]; cutAt = 0; }
    if (!gTap && ++beat >= 15) { beat = 0; [self listen]; }
    [self watchAfter:now - cmdAt < 1 ? .03 : gTap ? .8 : .25];
}
- (void)watchAfter:(double)d {
    [watcher invalidate]; watcher = nil; if ([self clipOff]) return;
    watcher = [NSTimer timerWithTimeInterval:d target:self selector:@selector(watch) userInfo:nil repeats:NO]; [watcher setTolerance:d / 5]; [[NSRunLoop mainRunLoop] addTimer:watcher forMode:kCFRunLoopCommonModes];
}
- (void)mClip:(id)s { BOOL off = ![self clipOff]; [[NSUserDefaults standardUserDefaults] setBool:off forKey:@"clipOff"]; [clipItem setState:!off]; clipCount = [[NSPasteboard generalPasteboard] changeCount]; if (gTap) CGEventTapEnable(gTap, !off); [self watchAfter:.06]; }
- (void)page:(int)n {
    NSRect was = sheet ? [sheet frame] : R(0, 0, 0, 0); NSSize z = n == 2 ? S(500, tab == 0 ? 420 : tab == 1 ? 446 : 296) : S(n ? 440 : 380, n ? 194 + NEWS_N * 26 : 240);
    if (!sheet) { sheet = [[Sheet alloc] initWithContentRect:R(0, 0, z.width, z.height) styleMask:3 backing:2 defer:NO]; [sheet setReleasedWhenClosed:NO]; sheet->owner = self; }
    NSView *v;
    if (n == 2) { Rights *q = [[Rights alloc] initWithFrame:R(0, 0, z.width, z.height)]; q->owner = self; v = rightsView = q; [self options:v]; [self probe]; }
    else { Page *g = [[Page alloc] initWithFrame:R(0, 0, z.width, z.height)]; g->news = n == 1; v = g; }
    [sheet setTitle:n == 2 ? T(@"Preferenze", @"Preferences") : n ? T(@"Novità", @"What’s New") : T(@"Informazioni", @"About")]; [sheet setContentSize:z]; [sheet setContentView:v]; if (n != pageKind || ![sheet isVisible]) [sheet center]; else { NSPoint c = { was.origin.x, was.origin.y + was.size.height }; [sheet setFrameTopLeftPoint:c]; } pageKind = n;
    [APP activateIgnoringOtherApps:YES]; [sheet makeKeyAndOrderFront:nil];
}
- (NSButton*)tick:(NSString*)t at:(NSRect)f on:(BOOL)on act:(SEL)a in:(NSView*)v { NSButton *b = [NSButton checkboxWithTitle:t target:self action:a]; [b setFrame:f]; [b setState:on]; [v addSubview:b]; return b; }
- (NSPopUpButton*)menu:(NSArray*)l at:(NSRect)f pick:(NSInteger)i act:(SEL)a in:(NSView*)v { NSPopUpButton *p = [[NSPopUpButton alloc] initWithFrame:f pullsDown:NO]; for (NSUInteger k = 0; k < [l count]; k++) [p addItemWithTitle:[l objectAtIndex:k]]; [p selectItemAtIndex:i]; [p setTarget:self]; [p setAction:a]; [v addSubview:p]; return p; }
- (void)options:(NSView*)v {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; keyItem = nil; carry = nil; hotButton = nil;
    CGFloat H = [v bounds].size.height, W = [v bounds].size.width; arrange = nil;
    NSSegmentedControl *g = [NSSegmentedControl segmentedControlWithLabels:@[ T(@"Generali", @"General"), T(@"Isola", @"Island"), T(@"Permessi", @"Permissions") ] trackingMode:0 target:self action:@selector(mTab:)]; for (int i = 0; i < 3; i++) [g setWidth:100 forSegment:i]; [g setSelectedSegment:tab]; [g setFrame:R(W / 2 - 154, H - 46, 308, 28)]; [v addSubview:g];
    if (tab == 0) {
        loginItem = [self tick:T(@"Avvia Lost Island all’accensione del Mac", @"Open Lost Island at login") at:R(28, H - 94, W - 56, 20) on:[FM fileExistsAtPath:[self agentPath]] act:@selector(mLogin:) in:v];
        clipItem = [self tick:T(@"Mostra copia, taglia, incolla e cestino", @"Show copy, cut, paste and Trash") at:R(28, H - 122, W - 56, 20) on:![self clipOff] act:@selector(mClip:) in:v];
        peekItem = [self tick:T(@"Mostra anche il testo copiato", @"Also show the copied text") at:R(48, H - 150, W - 76, 20) on:[d boolForKey:@"peek"] act:@selector(mPeek:) in:v];
        hungItem = [self tick:T(@"Avvisa quando un’app si blocca", @"Tell me when an app stops responding") at:R(28, H - 178, W - 56, 20) on:![d boolForKey:@"hungOff"] act:@selector(mHung:) in:v];
        updItem = [self tick:T(@"Cerca nuove versioni ogni giorno", @"Check for new versions every day") at:R(28, H - 206, W - 56, 20) on:![d boolForKey:@"updateOff"] act:@selector(mDaily:) in:v];
        hotButton = [NSButton buttonWithTitle:recording ? T(@"Premi i tasti…", @"Press the keys…") : [self hotLabel] target:self action:@selector(mRecord:)]; [hotButton setFrame:R(W - 262, H - 264, 240, 32)]; [v addSubview:hotButton];
        NSString *own = [d objectForKey:@"shotDir"], *desk = [NSHomeDirectory() stringByAppendingPathComponent:@"Desktop"]; NSMutableArray *l = [NSMutableArray new]; [l addObject:T(@"Immagini > Lost Island", @"Pictures > Lost Island")]; [l addObject:T(@"Scrivania", @"Desktop")]; BOOL other = own && ![own isEqualToString:desk]; if (other) [l addObject:[own lastPathComponent]]; [l addObject:T(@"Scegli…", @"Choose…")];
        shotMenu = [self menu:l at:R(W - 259, H - 301, 234, 26) pick:other ? 2 : own ? 1 : 0 act:@selector(mShot:) in:v];
        hourBar = [[NSSlider alloc] initWithFrame:R(188, H - 352, 268, 28)]; [hourBar setMinValue:6]; [hourBar setMaxValue:22]; [hourBar setNumberOfTickMarks:17]; [hourBar setAllowsTickMarkValuesOnly:YES]; [hourBar setContinuous:YES]; [hourBar setDoubleValue:bottleHour()]; [hourBar setTarget:self]; [hourBar setAction:@selector(mHour:)]; [v addSubview:hourBar];
    } else if (tab == 1) {
        speedMenu = [self menu:@[ T(@"Apri subito", @"Open right away"), T(@"Apri dopo una breve attesa", @"Open after a short wait"), T(@"Non aprire: solo scorciatoia", @"Don’t open: shortcut only") ] at:R(W - 259, H - 101, 234, 26) pick:speed act:@selector(mSpeed:) in:v];
        edgeItem = [self tick:T(@"Apri l’isola da tutto il bordo alto", @"Open the island from the whole top edge") at:R(28, H - 134, W - 56, 20) on:![self centerOnly] act:@selector(mEdge:) in:v]; [edgeItem setEnabled:speed != 2];
        char o[8]; [self shown:o]; Arrange *q = [[Arrange alloc] initWithFrame:R(28, 58, W - 56, 196)]; q->owner = self; [q load:o]; arrange = q; [v addSubview:q];
        NSButton *b = [NSButton buttonWithTitle:T(@"Ripristina", @"Reset") target:self action:@selector(mReset:)]; [b setFrame:R(W - 138, 18, 116, 32)]; [v addSubview:b];
    } else {
        keyItem = [NSButton buttonWithTitle:T(@"Attiva tutto", @"Turn On All") target:self action:@selector(mKeys:)]; [keyItem setFrame:R(22, 20, 150, 32)]; [v addSubview:keyItem]; carry = [[Carry alloc] initWithFrame:R(W - 72, 12, 44, 44)]; [carry setToolTip:T(@"Trascinami nell’elenco", @"Drag me onto the list")]; [v addSubview:carry]; [self showRights];
    }
}
- (void)rightsPage { tab = 2; [self page:2]; }
- (void)mTab:(id)s { [self stopRecord]; hotHint = nil; tab = (int)[(NSSegmentedControl*)s selectedSegment]; [self performSelector:@selector(redoPage) withObject:nil afterDelay:0]; }
- (void)redoPage { if ([sheet isVisible] && pageKind == 2) [self page:2]; }
- (void)mSpeed:(id)s { speed = (int)[speedMenu indexOfSelectedItem]; [[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithInt:speed] forKey:@"speed"]; [edgeItem setEnabled:speed != 2]; }
- (const char*)kinds { return bat.present ? "ptcmbqd" : "tcmbqd"; }
- (const char*)first { return bat.present ? "ptcmbq" : "tcmbq"; }
- (CGFloat)wide:(char)c { return c == 'p' ? pillWidth(bat) : 36; }
- (int)shown:(char*)o {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; NSString *l = [d objectForKey:@"order"], *h = [d objectForKey:@"hidden"]; int n = 0;
    const char *all = [self kinds]; if (l && bat.present && ![d boolForKey:@"orderP"] && [l rangeOfString:@"p"].location == NSNotFound) l = [@"p" stringByAppendingString:l];
    if (l) { for (NSUInteger i = 0; i < [l length] && n < 7; i++) { char c = (char)[l characterAtIndex:i]; o[n] = 0; if (c && strchr(all, c) && !strchr(o, c)) o[n++] = c; } }
    else for (const char *c = [self first]; *c; c++) if (!h || [h rangeOfString:[NSString stringWithFormat:@"%c", *c]].location == NSNotFound) o[n++] = *c;
    if (!n) o[n++] = 'c'; o[n] = 0; return n;
}
- (void)setOrder:(const char*)o { [[NSUserDefaults standardUserDefaults] setObject:[NSString stringWithUTF8String:o] forKey:@"order"]; if (bat.present) [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"orderP"]; [self refreshHome]; }
- (void)mReset:(id)s { [self setOrder:[self first]]; [arrange load:[self first]]; }
- (void)mHour:(id)s {
    int h = (int)([hourBar doubleValue] + .5), old = bottleHour(); if (h == old) return; NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; [d setObject:[NSNumber numberWithInt:h] forKey:@"hour"]; [rightsView setNeedsDisplay:YES];
    double due = [[d objectForKey:@"bottleDue"] doubleValue]; if (![self bottled] || due <= time(0)) return;
    long n = (long)due; struct tm t; localtime_r(&n, &t); if (t.hour != old || t.min) return; t.hour = h; t.isdst = -1; [d setObject:[NSNumber numberWithDouble:(double)mktime(&t)] forKey:@"bottleDue"];
}
- (void)mShot:(id)s {
    NSInteger i = [shotMenu indexOfSelectedItem], n = [shotMenu numberOfItems]; NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (i == 0) [d setObject:nil forKey:@"shotDir"]; else if (i == 1) [d setObject:[NSHomeDirectory() stringByAppendingPathComponent:@"Desktop"] forKey:@"shotDir"];
    else if (i == n - 1) { NSOpenPanel *p = [NSOpenPanel openPanel]; [p setCanChooseDirectories:YES]; [p setCanChooseFiles:NO]; [p setCanCreateDirectories:YES]; if ([p runModal] == 1) [d setObject:[[p URL] path] forKey:@"shotDir"]; }
    [self performSelector:@selector(redoPage) withObject:nil afterDelay:0];
}
- (NSString*)shotFolder { NSString *p = [[NSUserDefaults standardUserDefaults] objectForKey:@"shotDir"]; return p && [FM isWritableFileAtPath:p] ? p : ownFolder(); }
- (NSString*)hotLabel { NSString *l = [[NSUserDefaults standardUserDefaults] objectForKey:@"hotLabel"]; return l ? l : @"⌘ ↓"; }
- (BOOL)hook:(int)code mods:(int)m {
    if (hot) { UnregisterEventHotKey(hot); hot = 0; }
    HotKeyID k = { 'LstI', 1 }; return RegisterEventHotKey((unsigned)code, (unsigned)m, k, GetApplicationEventTarget(), 0, &hot) == 0 && hot;
}
- (void)rehook { NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; if ([d objectForKey:@"hotLabel"]) { if ([self hook:(int)[d integerForKey:@"hotCode"] mods:(int)[d integerForKey:@"hotMods"]]) return; } [self hook:125 mods:256]; }
- (void)mRecord:(id)s {
    if (recording) { [self stopRecord]; return; }
    recording = YES; hotHint = T(@"Premi Cmd, Ctrl o Opzione con un tasto. Esc annulla, Canc torna a ⌘ ↓.", @"Press Cmd, Ctrl or Option with a key. Esc cancels, Delete goes back to ⌘ ↓."); if (hot) { UnregisterEventHotKey(hot); hot = 0; } [hotButton setTitle:T(@"Premi i tasti…", @"Press the keys…")]; [rightsView setNeedsDisplay:YES];
}
- (void)stopRecord { if (!recording) return; recording = NO; hotHint = nil; [self rehook]; [hotButton setTitle:[self hotLabel]]; [rightsView setNeedsDisplay:YES]; }
- (BOOL)record:(NSEvent*)e {
    if (!recording) return NO;
    int k = [e keyCode], f = (int)([e modifierFlags] & 0x1E0000); NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if (!(f & 0x1C0000)) { if (k == 53) [self stopRecord]; else if (k == 51) { [d setObject:nil forKey:@"hotLabel"]; [self stopRecord]; } else { hotHint = T(@"Aggiungi Cmd, Ctrl o Opzione.", @"Add Cmd, Ctrl or Option."); [rightsView setNeedsDisplay:YES]; } return YES; }
    static const char busy[] = { 0, 1, 3, 4, 6, 7, 8, 9, 12, 13, 17, 31, 35, 45, 46, 48, 49, 51 }; BOOL no = NO; if (f == 1 << 20) for (unsigned i = 0; i < sizeof busy; i++) if (busy[i] == k) no = YES;
    NSString *c = k == 53 ? @"Esc" : k == 49 ? T(@"Spazio", @"Space") : k == 36 ? @"↩" : k == 48 ? @"Tab" : k == 51 ? @"⌫" : k == 123 ? @"←" : k == 124 ? @"→" : k == 125 ? @"↓" : k == 126 ? @"↑" : [[e charactersIgnoringModifiers] uppercaseString];
    static const int fn[] = { 122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111 }; for (int i = 0; i < 12; i++) if (fn[i] == k) c = [NSString stringWithFormat:@"F%d", i + 1];
    int m = (f & 1 << 20 ? 256 : 0) | (f & 1 << 17 ? 512 : 0) | (f & 1 << 19 ? 2048 : 0) | (f & 1 << 18 ? 4096 : 0);
    if (no || ![c length] || ![self hook:k mods:m]) { hotHint = T(@"È già usata da macOS o dai programmi: scegline un’altra.", @"macOS or your apps already use it: choose another."); [rightsView setNeedsDisplay:YES]; return YES; }
    [d setObject:[NSNumber numberWithInt:k] forKey:@"hotCode"]; [d setObject:[NSNumber numberWithInt:m] forKey:@"hotMods"]; [d setObject:[NSString stringWithFormat:@"%@%@%@%@ %@", f & 1 << 18 ? @"⌃" : @"", f & 1 << 19 ? @"⌥" : @"", f & 1 << 17 ? @"⇧" : @"", f & 1 << 20 ? @"⌘" : @"", c] forKey:@"hotLabel"];
    [self stopRecord]; return YES;
}
- (void)mPeek:(id)s { NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; BOOL on = ![d boolForKey:@"peek"]; [d setBool:on forKey:@"peek"]; [peekItem setState:on]; }
- (void)showRights { BOOL page = guiding && (guideStep == 0 || guideStep == 1); [keyItem setHidden:rights == 7 || (guiding && !page)]; [keyItem setTitle:page ? T(@"Apri la pagina", @"Open the Page") : T(@"Attiva tutto", @"Turn On All")]; [carry setHidden:!page]; [rightsView setNeedsDisplay:YES]; }
- (void)probe { if (probing) return; probing = YES; [self performSelectorInBackground:@selector(probeWork) withObject:nil]; }
- (void)probeWork { @autoreleasepool { NSTask *t = [NSTask new]; [t setLaunchPath:[[NSBundle mainBundle] executablePath]]; [t setArguments:@[ @"--stato" ]]; [t launch]; [t waitUntilExit]; int v = [t terminationStatus]; [self performSelectorOnMainThread:@selector(probed:) withObject:[NSNumber numberWithInt:v >= 100 ? v - 100 : 0] waitUntilDone:NO]; } }
- (void)probed:(NSNumber*)n {
    probing = NO; rights = [n intValue] & 3; if (keysOn()) rights |= 1; if (rights & 1) [self listen]; if ([[NSUserDefaults standardUserDefaults] boolForKey:@"folders"]) rights |= 4;
    if (guiding) [self guide]; [self showRights];
}
- (void)mKeys:(id)s {
    if (guiding) { if (guideStep == 0 || guideStep == 1) [self openStep:guideStep]; return; }
    int v = [self tool:[[NSBundle mainBundle] executablePath] with:@[ @"--stato" ]]; v = v >= 100 ? v - 100 : 0; if ([[NSUserDefaults standardUserDefaults] boolForKey:@"folders"]) v |= 4;
    skipFolders = NO; NSArray *l = @[ @"Accessibility", @"ScreenCapture", @"SystemPolicyDesktopFolder", @"SystemPolicyDocumentsFolder", @"SystemPolicyDownloadsFolder" ];
    for (int i = 0; i < 5; i++) if (!(v & 1 << (i < 2 ? i : 2))) [self tool:@"/usr/bin/tccutil" with:@[ @"reset", [l objectAtIndex:i], @"io.github.superlongevity.lostisland" ]];
    [[NSUserDefaults standardUserDefaults] setObject:@0 forKey:@"guideAsked"]; [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"guiding"]; [self resume]; }
- (void)resume {
    if (guiding) return;
    guiding = YES; guideStep = -1; [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"asked"]; [self guard];
    guideTimer = [NSTimer timerWithTimeInterval:1.5 target:self selector:@selector(probe) userInfo:nil repeats:YES]; [[NSRunLoop mainRunLoop] addTimer:guideTimer forMode:kCFRunLoopCommonModes]; [self probe]; [self showRights];
}
- (void)guide {
    if (![sheet isVisible]) { [self endGuide]; return; }
    int k = !(rights & 1) ? 0 : !(rights & 4) && !skipFolders ? 2 : !(rights & 2) ? 1 : 3; if (k == guideStep) return;
    guideStep = k;
    if (k == 2) [self performSelectorInBackground:@selector(folders) withObject:nil];
    else if (k < 2) {
        NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; int did = [[d objectForKey:@"guideAsked"] intValue];
        if (did >> k & 1) [self openStep:k]; else { [d setObject:[NSNumber numberWithInt:did | 1 << k] forKey:@"guideAsked"]; [APP activateIgnoringOtherApps:YES]; if (k) listenAccess("CGRequestScreenCaptureAccess"); else askKeys(); }
    }
    else if (granted("CGPreflightScreenCaptureAccess")) [self endGuide];
    else { [self stopGuide]; [self performSelector:@selector(restart) withObject:nil afterDelay:.5]; }
}
- (void)openStep:(int)k {
    if (k) { void *(*f)(NSRect, unsigned, unsigned, unsigned) = (void *(*)(NSRect, unsigned, unsigned, unsigned))dlsym((void*)-2, "CGWindowListCreateImage"), *i = f ? f(R(0, 0, 1, 1), 1, 0, 0) : 0; if (i) CFRelease(i); } else askKeys();
    [self pane:k ? @"ScreenCapture" : @"Accessibility"];
}
- (void)pane:(NSString*)p { [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:[@"x-apple.systempreferences:com.apple.preference.security?Privacy_" stringByAppendingString:p]]]; }
- (void)stopGuide { guiding = NO; [guideTimer invalidate]; guideTimer = nil; [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"guiding"]; [self showRights]; }
- (void)endGuide { [self stopGuide]; [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"guard"]; }
- (void)guard {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"guard"]; id z = [NSFileHandle fileHandleWithNullDevice];
    NSTask *t = [NSTask new]; [t setLaunchPath:@"/bin/launchctl"]; [t setStandardInput:z]; [t setStandardOutput:z]; [t setStandardError:z];
    [t setArguments:@[ @"submit", @"-l", @"io.github.superlongevity.lostisland.guida", @"--", @"/bin/bash", @"-c", @"n=0; while [ $n -lt 900 ]; do n=$((n+1)); sleep 1; [ \"$(/usr/bin/defaults read io.github.superlongevity.lostisland guard 2>/dev/null)\" = 1 ] || break; /usr/bin/pgrep -f \"$0/Contents/MacOS/\" >/dev/null || { /usr/bin/open \"$0\"; sleep 3; }; done; /bin/launchctl remove io.github.superlongevity.lostisland.guida", [[NSBundle mainBundle] bundlePath] ]]; [t launch]; [t waitUntilExit];
}
- (int)tool:(NSString*)p with:(NSArray*)a {
    id z = [NSFileHandle fileHandleWithNullDevice]; NSTask *t = [NSTask new]; [t setLaunchPath:p]; [t setArguments:a]; [t setStandardInput:z]; [t setStandardOutput:z]; [t setStandardError:z]; [t launch]; [t waitUntilExit]; return [t terminationStatus];
}
- (void)leaveDock {
    NSUserDefaults *u = [NSUserDefaults standardUserDefaults]; NSMutableDictionary *d = [[u persistentDomainForName:@"com.apple.dock"] mutableCopy]; NSArray *l = [d objectForKey:@"persistent-apps"]; if (![l count]) return;
    NSMutableArray *k = [NSMutableArray new];
    for (NSUInteger i = 0; i < [l count]; i++) { NSString *q = [[[[l objectAtIndex:i] objectForKey:@"tile-data"] objectForKey:@"file-data"] objectForKey:@"_CFURLString"]; if (!q || [q rangeOfString:@"/Lost%20Island.app"].location == NSNotFound) [k addObject:[l objectAtIndex:i]]; }
    if ([k count] == [l count]) return;
    [d setObject:k forKey:@"persistent-apps"]; [u setPersistentDomain:d forName:@"com.apple.dock"]; [u synchronize]; [self tool:@"/usr/bin/killall" with:@[ @"Dock" ]];
}
- (void)mRemove:(id)s {
    if (jobBusy) { [self ask:T(@"C’è un file in lavorazione", @"A file is in progress") info:T(@"Aspetta che finisca o annullalo, poi riprova.", @"Wait for it to finish or cancel it, then try again.") button:nil]; return; }
    NSAlert *a = [NSAlert new]; [a setMessageText:T(@"Disinstallare Lost Island?", @"Uninstall Lost Island?")];
    [a setInformativeText:T(@"L’app va nel Cestino. Permessi, preferenze, chiave della firma e file di servizio vengono eliminati e non si possono recuperare.\n\nI tuoi file non vengono toccati: le immagini in Immagini > Lost Island e i file appoggiati restano dove sono.", @"The app goes to the Trash. Permissions, preferences, signing key and support files are deleted and can’t be recovered.\n\nYour files aren’t touched: images in Pictures > Lost Island and files on the shelf stay where they are.")];
    if ([self bottled]) [a setMessageText:T(@"Disinstallare Lost Island? La bottiglia in mare andrà persa.", @"Uninstall Lost Island? The bottle at sea will be lost.")];
    [a addButtonWithTitle:T(@"Annulla", @"Cancel")]; [a addButtonWithTitle:T(@"Disinstalla", @"Uninstall")]; [APP activateIgnoringOtherApps:YES]; if ([a runModal] != 1001) return;
    [self hide]; [self stopTrack]; [self shareEnd]; [self stopTicker]; [guideTimer invalidate]; guideTimer = nil; guiding = NO; [watcher invalidate]; watcher = nil; if (gTap) CGEventTapEnable(gTap, 0);
    NSString *id0 = @"io.github.superlongevity.lostisland", *home = NSHomeDirectory(), *lib = [home stringByAppendingPathComponent:@"Library"], *app = [[NSBundle mainBundle] bundlePath];
    [self tool:@"/bin/launchctl" with:@[ @"remove", @"io.github.superlongevity.lostisland.guida" ]];
    [self tool:@"/bin/launchctl" with:@[ @"submit", @"-l", @"io.github.superlongevity.lostisland.fine", @"--", @"/bin/bash", @"-c", @"sleep 8; if [ -d \"$0\" ]; then /usr/bin/tccutil reset All io.github.superlongevity.lostisland; /usr/bin/pkill -f \"$0/Contents/MacOS/\"; mv \"$0\" \"$1/.Trash/Lost Island $(date +%s).app\"; fi; /usr/bin/defaults delete io.github.superlongevity.lostisland; rm -f \"$1/Library/Preferences/io.github.superlongevity.lostisland.plist\"; /bin/launchctl remove io.github.superlongevity.lostisland.fine", app, home ]];
    NSArray *l = @[ @"LaunchAgents/io.github.superlongevity.lostisland.plist", @"Application Support/Lost Island", @"Logs/Lost Island.log", @"Logs/Lost Island firma.log", @"Caches/io.github.superlongevity.lostisland", @"HTTPStorages/io.github.superlongevity.lostisland", @"Saved Application State/io.github.superlongevity.lostisland.savedState" ];
    for (NSUInteger i = 0; i < [l count]; i++) [FM removeItemAtPath:[lib stringByAppendingPathComponent:[l objectAtIndex:i]] error:0];
    [self leaveDock]; [self tool:@"/usr/bin/tccutil" with:@[ @"reset", @"All", id0 ]];
    [FM trashItemAtURL:[NSURL fileURLWithPath:app] resultingItemURL:0 error:0];
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; [d removePersistentDomainForName:id0]; [d synchronize]; exit(0);
}
- (void)mQuit:(id)s { NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; [d setBool:NO forKey:@"guard"]; [d setBool:NO forKey:@"guiding"]; [APP terminate:nil]; }
- (void)folders { @autoreleasepool {
    int ok = 0; NSArray *l = @[ @"Desktop", @"Documents", @"Downloads" ]; for (int i = 0; i < 3; i++) if ([FM contentsOfDirectoryAtPath:[NSHomeDirectory() stringByAppendingPathComponent:[l objectAtIndex:i]] error:0]) ok++;
    [self performSelectorOnMainThread:@selector(foldered:) withObject:[NSNumber numberWithInt:ok] waitUntilDone:NO];
} }
- (void)foldered:(NSNumber*)n { if ([n intValue] == 3) { [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"folders"]; return; } skipFolders = YES; }
- (void)restart { [APP terminate:nil]; }
- (void)openOptions { [self hide]; tab = 0; [self page:2]; }
- (void)optionsKey:(BOOL)on { if (on == (hotOptions != 0)) return; if (!on) { UnregisterEventHotKey(hotOptions); hotOptions = 0; return; } HotKeyID k = { 'LstI', 2 }; if (RegisterEventHotKey(35, 256, k, GetApplicationEventTarget(), 0, &hotOptions)) hotOptions = 0; }
- (void)mOptions:(id)s { tab = 0; [self page:2]; }
- (BOOL)ask:(NSString*)t info:(NSString*)i button:(NSString*)b {
    NSAlert *a = [NSAlert new]; [a setMessageText:t]; [a setInformativeText:i]; [a addButtonWithTitle:b ? b : @"OK"]; if (b) [a addButtonWithTitle:T(@"Annulla", @"Cancel")];
    [APP activateIgnoringOtherApps:YES]; return [a runModal] == 1000;
}
- (BOOL)image:(NSString*)app is:(NSString*)v {
    NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:[app stringByAppendingPathComponent:@"Contents/Info.plist"]];
    return [[d objectForKey:@"CFBundleIdentifier"] isEqualToString:@"io.github.superlongevity.lostisland"] && [[d objectForKey:@"CFBundleShortVersionString"] isEqualToString:v];
}
static NSString *changesIn(NSString *t) {
    NSArray *l = [[t stringByReplacingOccurrencesOfString:@"\r" withString:@""] componentsSeparatedByString:@"\n"]; NSMutableString *o = [NSMutableString new]; BOOL in = NO; int n = 0;
    for (NSUInteger i = 0; i < [l count] && n < 8; i++) {
        NSString *s = [[l objectAtIndex:i] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if ([s hasPrefix:@"#"]) { NSString *h = [s lowercaseString]; in = [h hasSuffix:gIt ? @"novità" : @"new"]; continue; }
        if (!in || !([s hasPrefix:@"- "] || [s hasPrefix:@"* "])) continue;
        s = [[s substringFromIndex:2] stringByReplacingOccurrencesOfString:@"**" withString:@""]; s = [s stringByReplacingOccurrencesOfString:@"`" withString:@""]; if ([s length] > 160) s = [[s substringToIndex:[s rangeOfComposedCharacterSequenceAtIndex:159].location] stringByAppendingString:@"…"];
        [o appendFormat:@"%@• %@", n ? @"\n" : @"", s]; n++;
    }
    return o;
}
- (void)mUpdate:(id)s { if (!checking) { checking = YES; [self performSelectorInBackground:@selector(fetch:) withObject:@NO]; } }
- (void)checkDaily {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; double now = [NSDate timeIntervalSinceReferenceDate]; if (checking || [d boolForKey:@"updateOff"] || now - [[d objectForKey:@"checked"] doubleValue] < 86400) return;
    [d setObject:[NSNumber numberWithDouble:now] forKey:@"checked"]; checking = YES; [self performSelectorInBackground:@selector(fetch:) withObject:@YES];
}
- (void)fetch:(NSNumber*)quietly { @autoreleasepool {
    NSData *d = [NSData dataWithContentsOfURL:[NSURL URLWithString:@"https://api.github.com/repos/superlongevity/lostisland/releases/latest"] options:2 error:0]; NSMutableDictionary *o = [NSMutableDictionary new]; [o setObject:quietly forKey:@"quiet"]; if (d) [o setObject:@YES forKey:@"online"];
    NSDictionary *j = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:0] : nil; if (![(NSObject*)j isKindOfClass:[NSDictionary class]]) j = nil;
    NSString *v = [j objectForKey:@"tag_name"], *notes = [j objectForKey:@"body"]; NSArray *l = [j objectForKey:@"assets"]; if (![(NSObject*)v isKindOfClass:[NSString class]]) v = nil; if ([v hasPrefix:@"v"]) v = [v substringFromIndex:1];
    if (v && [v length] && [v length] < 13 && [v rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789."] invertedSet]].location == NSNotFound && [(NSObject*)l isKindOfClass:[NSArray class]]) {
        [o setObject:v forKey:@"version"]; if ([(NSObject*)notes isKindOfClass:[NSString class]]) [o setObject:changesIn(notes) forKey:@"notes"];
        for (NSUInteger i = 0; i < [l count]; i++) {
            NSDictionary *a = [l objectAtIndex:i]; if (![(NSObject*)a isKindOfClass:[NSDictionary class]]) continue; NSString *n = [a objectForKey:@"name"], *u = [a objectForKey:@"browser_download_url"], *h = [a objectForKey:@"digest"]; id z = [a objectForKey:@"size"];
            if (![(NSObject*)n isKindOfClass:[NSString class]] || ![(NSObject*)u isKindOfClass:[NSString class]] || ![n isEqualToString:@"Lost-Island.dmg"] || ![u hasPrefix:@"https://github.com/superlongevity/lostisland/releases/download/"]) continue;
            [o setObject:u forKey:@"url"]; if ([(NSObject*)z isKindOfClass:[NSNumber class]]) [o setObject:z forKey:@"size"]; if ([(NSObject*)h isKindOfClass:[NSString class]] && [h hasPrefix:@"sha256:"]) [o setObject:[h substringFromIndex:7] forKey:@"sum"];
        }
    }
    [self performSelectorOnMainThread:@selector(fetched:) withObject:o waitUntilDone:NO];
} }
- (void)fetched:(NSDictionary*)o {
    checking = NO; BOOL hush = [[o objectForKey:@"quiet"] boolValue]; NSString *v = [o objectForKey:@"version"]; BOOL newer = v && [o objectForKey:@"url"] && [v compare:VERSION options:64] > 0;
    if (hush) { if (newer) [self say:[NSString stringWithFormat:T(@"Lost Island %@ è pronta", @"Lost Island %@ is ready"), v] text:T(@"dal menu: Verifica aggiornamenti", @"in the menu: Check for Updates") icon:@"arrow.down.circle" seconds:7]; return; }
    if (![o objectForKey:@"online"]) { [self ask:T(@"Non riesco a contattare GitHub", @"Can’t reach GitHub") info:T(@"Controlla la connessione a Internet, oppure la nuova versione non è ancora stata pubblicata.", @"Check your internet connection, or the new version isn’t published yet.") button:nil]; return; }
    if (!newer) { [self ask:v ? T(@"Lost Island è aggiornata", @"Lost Island is up to date") : T(@"Nessuna versione pubblicata", @"No published version") info:[NSString stringWithFormat:T(@"Stai usando la versione %@.", @"You’re using version %@."), VERSION] button:nil]; return; }
    NSString *notes = [o objectForKey:@"notes"]; if (![self ask:[NSString stringWithFormat:T(@"È disponibile Lost Island %@", @"Lost Island %@ is available"), v] info:[NSString stringWithFormat:T(@"Ora usi la %@. L’app si chiude e si riapre da sola.%@%@", @"You’re using %@. The app closes and reopens by itself.%@%@"), VERSION, [notes length] ? @"\n\n" : @"", notes ? notes : @""] button:T(@"Aggiorna", @"Update")]) return;
    [self hide]; loadName = v; loadPart = loadSeen = 0; loading = checking = YES; [self show:LOAD];
    [loadTimer invalidate]; loadTimer = [NSTimer timerWithTimeInterval:.05 target:self selector:@selector(loadTick) userInfo:nil repeats:YES]; [[NSRunLoop mainRunLoop] addTimer:loadTimer forMode:kCFRunLoopCommonModes];
    [self performSelectorInBackground:@selector(download:) withObject:o];
}
- (void)loadTick {
    if (!loading) return;
    double d = loadPart - loadSeen; if (d > 0) { loadSeen = d < .004 ? loadPart : loadSeen + d * .22; if (mode == LOAD) [face setNeedsDisplay:YES]; }
    if (mode == HIDDEN) [self show:LOAD];
}
- (void)loadEnd { loading = NO; [loadTimer invalidate]; loadTimer = nil; if (mode == LOAD) [self hide]; }
- (NSData*)load:(NSString*)u size:(double)size {
    __block NSData *got = nil; void *done = dispatch_semaphore_create(0);
    id c = NSClassFromString(@"NSURLSession"), n = [c sessionWithConfiguration:[NSClassFromString(@"NSURLSessionConfiguration") ephemeralSessionConfiguration]];
    id t = [n dataTaskWithURL:[NSURL URLWithString:u] completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) { if (!e) got = d; dispatch_semaphore_signal(done); }]; [t resume];
    while (dispatch_semaphore_wait(done, dispatch_time(0, 50000000))) {
        double in = [t countOfBytesReceived], all = size > 0 ? size : [t countOfBytesExpectedToReceive]; if (in > 6e7) [t cancel];
        if (all > 0) loadPart = in < all * .99 ? in / all : .99;
    }
    [n finishTasksAndInvalidate]; return got;
}
- (void)download:(NSDictionary*)o { @autoreleasepool {
    NSData *d = [self load:[o objectForKey:@"url"] size:[[o objectForKey:@"size"] doubleValue]]; if (!d) d = [NSData dataWithContentsOfURL:[NSURL URLWithString:[o objectForKey:@"url"]] options:2 error:0]; NSString *sum = [o objectForKey:@"sum"], *path = nil;
    if ([d length] > 100000 && [d length] < 60000000) {
        unsigned char h[32]; CC_SHA256([d bytes], (unsigned)[d length], h); NSMutableString *t = [NSMutableString new]; for (int i = 0; i < 32; i++) [t appendFormat:@"%02x", h[i]];
        if (!sum || [sum isEqualToString:t]) {
            loadPart = 1;
            unsigned char n[12]; arc4random_buf(n, 12); NSMutableString *k = [NSMutableString new]; for (int i = 0; i < 12; i++) [k appendFormat:@"%02x", n[i]]; NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:k];
            NSString *dmg = [dir stringByAppendingPathComponent:@"Lost-Island.dmg"], *vol = [dir stringByAppendingPathComponent:@"disco"], *app = [vol stringByAppendingPathComponent:@"Lost Island.app"];
            if ([FM createDirectoryAtPath:dir withIntermediateDirectories:NO attributes:@{ @"NSFilePosixPermissions": @448 } error:0] && [FM createDirectoryAtPath:vol withIntermediateDirectories:NO attributes:nil error:0] && [d writeToFile:dmg atomically:YES] && [self tool:@"/usr/bin/hdiutil" with:@[ @"attach", @"-nobrowse", @"-readonly", @"-mountpoint", vol, dmg ]] == 0) {
                if ([self image:app is:[o objectForKey:@"version"]]) path = dir; else [self tool:@"/usr/bin/hdiutil" with:@[ @"detach", vol, @"-force" ]];
            }
        }
    }
    [self performSelectorOnMainThread:@selector(downloaded:) withObject:path ? @[ path ] : @[] waitUntilDone:NO];
} }
- (void)downloaded:(NSArray*)a {
    checking = NO; if (![a count]) { [self updateFailed]; return; }
    NSString *dir = [a objectAtIndex:0], *vol = [dir stringByAppendingPathComponent:@"disco"]; install([vol stringByAppendingPathComponent:@"Lost Island.app"], vol, dir);
    [self performSelector:@selector(updateFailed) withObject:nil afterDelay:120];
}
- (void)updateFailed { [self loadEnd]; [self ask:T(@"Aggiornamento non riuscito", @"Update failed") info:T(@"Lost Island non è stata modificata. Riprova tra poco.", @"Lost Island wasn’t changed. Try again in a moment.") button:nil]; }
- (void)mNews:(id)s { [self page:1]; }
- (void)launch {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; if (![d objectForKey:@"seen"] && ![FM fileExistsAtPath:[self agentPath]]) [self mLogin:nil]; if ([d boolForKey:@"guiding"]) { [d setObject:VERSION forKey:@"seen"]; [self rightsPage]; [self resume]; return; }
    [d setBool:NO forKey:@"guard"]; if ([[d objectForKey:@"seen"] isEqualToString:VERSION]) { [self openHome]; return; }
    [d setObject:VERSION forKey:@"seen"]; [self page:1];
}
- (int)cols { return bat.present ? 7 : 5; }
- (CGFloat)iconsWidth { char o[8]; [self shown:o]; CGFloat w = 0; for (const char *c = o; *c; c++) if (!running || *c != 't') w += [self wide:*c] + 8; return w > 0 ? w - 8 : 0; }
- (CGFloat)rowWidth { if (framing) return 326; if (powering || picking) return 268; CGFloat w = [self iconsWidth]; return running ? 270 + (w > 0 ? 20 + w : 0) : timing ? 268 : w; }
- (CGFloat)under { return [drives count] * 46.0 + (running ? SKY_H : 0); }
- (NSSize)homeSize {
    int n = (int)[files count]; if (n > 1) n++; int c = [self cols], rows = (n + c - 1) / c; CGFloat w = [self rowWidth] + 44; int row = n < c ? n : c; if (w < row * CELL_W + 40) w = row * CELL_W + 40;
    if ([drives count] && w < 420) w = 420;
    return S(w, 64 + [self under] + (rows ? rows * CELL_H + 26 : 0));
}
- (void)openTimer { timing = YES; [self refreshHome]; }
- (void)openPower { powering = YES; [self refreshHome]; }
- (void)closeFrames { framing = NO; [self refreshHome]; }
- (void)closePower { powering = NO; [self refreshHome]; }
- (void)closeTimer { timing = NO; [self refreshHome]; }
- (void)tile:(NSArray*)p title:(NSString*)t at:(int)i of:(int)n size:(NSSize)s spots:(NSMutableDictionary*)now still:(BOOL)still {
    int c = [self cols], row = n < c ? n : c; CGFloat x = (s.width - row * CELL_W) / 2 + i % c * CELL_W, y = s.height - 82 - [self under] - (i / c + 1) * CELL_H;
    Tile *v = [[Tile alloc] initWithFrame:R(x, y, CELL_W, CELL_H)]; v->owner = self; v->paths = p; v->title = t; [v setAccessibilityLabel:t]; [v setToolTip:t]; [v setWantsLayer:YES]; [face addSubview:v];
    NSString *one = [p count] == 1 ? [p firstObject] : nil, *key = one ? one : @""; id pic = one ? [thumbs objectForKey:one] : nil; if ([pic isKindOfClass:[NSNumber class]]) pic = nil;
    [v build:pic at:i born:one && [born containsObject:one] still:still];
    NSArray *was = [spots objectForKey:key]; double u = x - s.width / 2, w = y - s.height; [now setObject:@[ [NSNumber numberWithDouble:u], [NSNumber numberWithDouble:w] ] forKey:key];
    if (was && !still) { double du = [[was objectAtIndex:0] doubleValue] - u, dw = [[was objectAtIndex:1] doubleValue] - w; if (du) brief([v layer], @"transform.translation.x", du, 0, .32, @"easeInEaseOut"); if (dw) brief([v layer], @"transform.translation.y", dw, 0, .32, @"easeInEaseOut"); }
}
- (void)tiles:(NSSize)s {
    int n = (int)[files count], i = 0, all = n > 1 ? n + 1 : n; if (!n) { spots = nil; born = nil; return; }
    BOOL still = [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion]; NSMutableDictionary *now = [NSMutableDictionary new]; NSMutableArray *need = [NSMutableArray new]; if (!thumbs) thumbs = [NSMutableDictionary new];
    NSView *v = [[NSView alloc] initWithFrame:R(0, 0, s.width, s.height)]; [v setLayer:reef(s, s.height - 60 - [self under], n, still)]; [v setWantsLayer:YES]; [face addSubview:v];
    if (n > 1) [self tile:[NSArray arrayWithArray:files] title:[NSString stringWithFormat:T(@"Tutti (%d)", @"All (%d)"), n] at:i++ of:all size:s spots:now still:still];
    for (int k = 0; k < n; k++) {
        NSString *p = [files objectAtIndex:k]; if (![thumbs objectForKey:p] && kindOf(p) == IMAGE) { [thumbs setObject:@0 forKey:p]; [need addObject:p]; }
        [self tile:@[ p ] title:[p lastPathComponent] at:i++ of:all size:s spots:now still:still];
    }
    spots = now; born = nil; if ([need count]) [self performSelectorInBackground:@selector(develop:) withObject:need];
}
- (void)develop:(NSArray*)l { for (NSUInteger i = 0; i < [l count]; i++) @autoreleasepool { NSString *p = [l objectAtIndex:i]; id g = (__bridge_transfer id)upright(p, 180, 0, 0); if (g) [self performSelectorOnMainThread:@selector(developed:) withObject:@[ p, g ] waitUntilDone:NO]; } }
- (void)developed:(NSArray*)a {
    NSString *p = [a objectAtIndex:0]; if (![files containsObject:p]) return; [thumbs setObject:[a objectAtIndex:1] forKey:p]; if (mode != HOME) return;
    NSArray *l = [face subviews]; for (NSUInteger i = 0; i < [l count]; i++) { Tile *v = [l objectAtIndex:i]; if ([(NSObject*)v isKindOfClass:[Tile class]] && [v->paths count] == 1 && [[v->paths firstObject] isEqualToString:p]) [v fill:[a objectAtIndex:1]]; }
}
- (void)saveFiles { [[NSUserDefaults standardUserDefaults] setObject:[NSArray arrayWithArray:files] forKey:@"files"]; }
- (void)pruneFiles {
    NSMutableArray *gone = [NSMutableArray new];
    for (NSUInteger i = 0; i < [files count]; i++) if (![FM fileExistsAtPath:[files objectAtIndex:i]]) [gone addObject:[files objectAtIndex:i]];
    for (NSUInteger i = 0; i < [gone count]; i++) [thumbs removeObjectForKey:[gone objectAtIndex:i]];
    if ([gone count]) { [files removeObjectsInArray:gone]; [self saveFiles]; }
}
- (void)showShelf { [self show:HOME]; [self performSelector:@selector(leaveCheck) withObject:nil afterDelay:2]; }
- (void)dropFiles:(NSArray*)l { NSMutableArray *u = [NSMutableArray new]; for (NSUInteger i = 0; i < [l count]; i++) [u addObject:[NSURL fileURLWithPath:[l objectAtIndex:i]]]; [self dropURLs:u]; }
- (void)dropURLs:(NSArray*)u {
    int room = [self cols] * 3 - 1; BOOL full = NO; NSMutableArray *add = [NSMutableArray new];
    for (NSUInteger i = 0; i < [u count]; i++) { NSString *p = [[u objectAtIndex:i] path]; if (!p || [files containsObject:p]) continue; if ((int)[files count] >= room) { full = YES; break; } [files addObject:p]; [add addObject:p]; }
    born = add; [self saveFiles]; if (full) [self note:T(@"Appoggio pieno", @"Shelf is full") value:[NSString stringWithFormat:@"%d", room] color:orange() seconds:3]; else [self showShelf];
}
- (void)removeFiles:(NSArray*)p { for (NSUInteger i = 0; i < [p count]; i++) [thumbs removeObjectForKey:[p objectAtIndex:i]]; [files removeObjectsInArray:p]; [self saveFiles]; if (mode == HOME) [self showShelf]; }
- (void)hot:(BOOL)h { if (!h && zone >= 0) { zone = -1; [face setNeedsDisplay:YES]; } }
- (BOOL)accepts:(id)s {
    if ((mode != DROP && mode != HOME && !(mode == DESIGN && kit == 1)) || [s draggingSource]) return NO;
    if (mode == DESIGN && ![[s draggingPasteboard] availableTypeFromArray:@[ @"public.file-url", @"public.png", @"public.tiff" ]]) return NO;
    NSPoint p = [s draggingLocation]; NSRect f = [face frame];
    if (!(p.x > f.origin.x - 30 && p.x < f.origin.x + f.size.width + 30 && p.y > f.origin.y - 30)) return NO;
    if (mode == DROP) { int l[6], n = [self zones:l], z = (int)((p.x - f.origin.x) / f.size.width * n); z = p.x < f.origin.x ? 0 : z >= n ? n - 1 : z; z = l[z]; if (z != zone) { zone = z; [face setNeedsDisplay:YES]; } }
    return YES;
}
- (void)mouseDragged {
    NSRect f = [[self screenForMouse] frame]; NSPoint p = [NSEvent mouseLocation]; CGFloat d = p.x - f.origin.x - f.size.width / 2, y = f.origin.y + f.size.height - p.y;
    if (mode == DROP) { if (y > 260) [self hide]; return; }
    if (mode == HOME || BUSY(mode) || !(y < 40 || (y < 140 && d > -220 && d < 220))) return;
    NSPasteboard *b = [NSPasteboard pasteboardWithName:@"Apple CFPasteboard drag"];
    if ([b changeCount] != dragCount && [b availableTypeFromArray:@[ @"public.file-url", @"public.png", @"public.tiff" ]]) { NSArray *l = [self pathsOn:b save:NO]; dropKind = [l count] ? kindOfAll(l) : IMAGE; dropCount = [l count] ? (int)[l count] : 1; zone = -1; [self show:DROP]; }
    else if (y < 20 && [b changeCount] != dragCount && [self wordsOn:b]) { dropKind = WORDS; dropCount = 1; zone = -1; [self show:DROP]; }
}
- (void)dropCheck { if (mode == DROP) [self hide]; }
- (void)mouseReleased { if (mode == DROP) [self performSelector:@selector(dropCheck) withObject:nil afterDelay:.5]; }
- (Chip*)round:(char)g label:(NSString*)t x:(CGFloat)x y:(CGFloat)y size:(CGFloat)z act:(void(^)(void))a {
    Chip *c = [[Chip alloc] initWithFrame:R(x, y - z / 2, z, z)]; c->title = t; c->icon = g; c->act = a; [c setAccessibilityLabel:t]; [c setToolTip:t]; [face addSubview:c]; return c;
}
- (void)fillFace:(NSSize)s {
    NSArray *old = [face subviews]; while ([old count]) { [[old lastObject] removeFromSuperview]; old = [face subviews]; } paint = nil;
    __unsafe_unretained Island *me = self;
    if (mode == HOME) {
        CGFloat x = (s.width - [self rowWidth]) / 2, y = s.height - 46, m = s.height - 32;
        if (running) { double t = [self seconds], low = s.height - 64 - [self under]; [self scene:dusk(s, [files count] ? low : 0, low + SKY_H, ![files count], span > 0 ? 1 - t / span : 0, paused ? 0 : t, [self still]) size:s]; }
        [self tiles:s]; if (running) [self cover:s];
        if (powering) {
            [self round:'x' label:T(@"Indietro", @"Back") x:x + 240 y:m size:28 act:^{ [me closePower]; }];
        } else if (framing) {
            NSArray *n = @[ T(@"Tutto", @"Full"), T(@"Parte", @"Area"), T(@"Finestra", @"Window"), @"5 s" ], *h = @[ T(@"Tutto lo schermo", @"The whole screen"), T(@"Trascina per scegliere la parte. Esc annulla.", @"Drag to choose the area. Esc cancels."), T(@"Clicca la finestra che vuoi. Esc annulla.", @"Click the window you want. Esc cancels."), T(@"Tutto lo schermo tra 5 secondi: il tempo di aprire un menu.", @"The whole screen in 5 seconds: time to open a menu.") ]; static const int wide[] = { 62, 62, 80, 54 }; double at = x;
            for (int i = 0; i < 4; i++) { [self chip:[n objectAtIndex:i] x:at y:y w:wide[i] strong:NO act:^{ [me take:i]; }]; [(NSView*)[[face subviews] lastObject] setToolTip:[h objectAtIndex:i]]; [(NSView*)[[face subviews] lastObject] setAccessibilityLabel:[h objectAtIndex:i]]; at += wide[i] + 8; }
            [self round:'x' label:T(@"Indietro", @"Back") x:x + 298 y:m size:28 act:^{ [me closeFrames]; }];
        } else if (picking) {
            [self round:'-' label:T(@"Meno", @"Less") x:x y:m size:28 act:^{ [me step:-1]; }];
            [self round:'+' label:T(@"Più", @"More") x:x + 122 y:m size:28 act:^{ [me step:1]; }];
            [self chip:T(@"Avvia", @"Start") x:x + 160 y:y w:70 strong:YES act:^{ [me startCustom]; }];
            [self round:'x' label:T(@"Indietro", @"Back") x:x + 240 y:m size:28 act:^{ [me stopPicking]; }];
        } else if (running) {
            [self chip:paused ? T(@"Riprendi", @"Resume") : T(@"Pausa", @"Pause") x:x + 90 y:y w:74 strong:YES act:^{ [me togglePause]; }];
            [self chip:@"+1" x:x + 169 y:y w:38 strong:NO act:^{ [me addSeconds:60]; }];
            [self chip:T(@"Ferma", @"Stop") x:x + 212 y:y w:58 strong:NO act:^{ [me stopTimer]; }];
        } else if (timing) {
            [self chip:@"1 min" x:x y:y w:50 strong:NO act:^{ [me startMinutes:1]; }];
            [self chip:@"5 min" x:x + 55 y:y w:50 strong:NO act:^{ [me startMinutes:5]; }];
            [self chip:@"10 min" x:x + 110 y:y w:56 strong:NO act:^{ [me startMinutes:10]; }];
            [self chip:T(@"Scegli", @"Choose") x:x + 171 y:y w:62 strong:NO act:^{ [me startPicking]; }];
            [self round:'x' label:T(@"Indietro", @"Back") x:x + 240 y:m size:28 act:^{ [me closeTimer]; }];
        }
        if (!powering && !framing && !picking && (running || !timing)) {
            char o[8]; int n = [self shown:o]; CGFloat e = x + [self rowWidth] - [self iconsWidth];
            for (int i = 0; i < n; i++) {
                if (running && o[i] == 't') continue;
                if (o[i] == 'p') {
                    NSString *t = [NSString stringWithFormat:@"%@ %@, %@", T(@"Batteria", @"Battery"), charge(bat), batteryState(bat)]; Chip *v = [[Chip alloc] initWithFrame:R(e, m - 18, [self wide:'p'], 36)];
                    v->bat = bat; v->icon = 'p'; v->title = t; v->act = ^{ [me openPower]; }; [v setAccessibilityLabel:t]; [v setToolTip:t]; [face addSubview:v]; e += [self wide:'p'] + 8; continue;
                }
                char c = o[i]; [self round:c label:c == 't' ? @"Timer" : c == 'c' ? T(@"Calcolatrice", @"Calculator") : c == 'm' ? @"Screenshot" : c == 'b' ? T(@"Bottiglia con messaggio", @"Message in a bottle") : c == 'd' ? @"Design" : T(@"QR code di ciò che hai copiato", @"QR code of what you copied") x:e y:m size:36 act:^{ if (c == 't') [me openTimer]; else if (c == 'c') [me openCalc]; else if (c == 'm') [me shoot]; else if (c == 'b') [me openSea]; else if (c == 'd') [me openDesign]; else [me openQR]; }]; e += 44;
            }
        }
        for (NSUInteger i = 0; i < [drives count]; i++) { NSDictionary *d = [drives objectAtIndex:i]; [self chip:T(@"Espelli", @"Eject") x:s.width - 98 y:s.height - 96 - i * 46.0 w:76 strong:NO act:^{ [me eject:d]; }]; }
    } else if (mode == CALC) {
        static const char k[] = "C<%/789*456-123+0.="; int c = 0, l = 0;
        for (int i = 0; k[i]; i++) {
            char q = k[i]; int wide = q == '0' ? 2 : 1; BOOL op = q == '/' || q == '*' || q == '-' || q == '+';
            NSString *t = q == '<' ? @"⌫" : q == '/' ? @"÷" : q == '*' ? @"×" : q == '-' ? @"−" : q == '.' ? (gIt ? @"," : @".") : [NSString stringWithFormat:@"%c", q];
            Chip *v = [[Chip alloc] initWithFrame:R(21 + c * 60, s.height - 152 - l * 60, wide * 60 - 8, 52)]; v->title = t; v->big = 19; v->icon = op || q == '<' || q == '=' ? q : 0; v->tint = op; v->strong = q == '='; v->act = ^{ [me press:q]; }; [v setAccessibilityLabel:t]; [face addSubview:v];
            c += wide; if (c > 3) { c = 0; l++; }
        }
        [self round:'x' label:T(@"Chiudi", @"Close") x:s.width - 48 y:s.height - 30 size:28 act:^{ [me goBack]; }];
        [self chip:T(@"Copia", @"Copy") x:20 y:s.height - 44 w:66 strong:NO act:^{ [me copyResult]; }]; copyChip = [[face subviews] lastObject]; calcCopied = NO;
    } else if (mode == HUNG) {
        [self chip:T(@"Aspetta", @"Wait") x:s.width - 172 y:s.height / 2 - 14 w:72 strong:NO act:^{ [me hide]; }]; [self chip:T(@"Chiudi", @"Close") x:s.width - 94 y:s.height / 2 - 14 w:72 strong:NO act:^{ [me killHung]; }]; ((Chip*)[[face subviews] lastObject])->red = YES;
    } else if (mode == DESIGN) {
        [self fillDesign:s];
    } else if (mode == QR) {
        [self scene:pool(s, [self still]) size:s]; [self cover:s];
        if (qrNet) [self chip:qrWifi ? T(@"Solo testo", @"Text only") : T(@"Accesso al Wi-Fi", @"Join Wi-Fi") x:s.width / 2 - 82 y:16 w:130 strong:NO act:^{ [me flipQR]; }];
        [self round:'x' label:T(@"Chiudi", @"Close") x:qrNet ? s.width / 2 + 54 : s.width / 2 - 14 y:30 size:28 act:^{ [me goBack]; }];
    } else if (mode == DISK) {
        [self chip:T(@"Espelli", @"Eject") x:302 y:s.height / 2 - 14 w:76 strong:YES act:^{ [me eject:me->drive]; }]; [self round:'x' label:T(@"Chiudi", @"Close") x:386 y:s.height / 2 size:28 act:^{ [me hide]; }];
    } else if (mode == SEA) {
        NSView *v = [[NSView alloc] initWithFrame:R(0, 0, s.width, s.height)]; [v setLayer:dream(s, seaStep, [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion])]; [v setWantsLayer:YES]; [face addSubview:v]; CGFloat y = s.height - 44;
        if (seaStep == 0) {
            field = [[NSTextField alloc] initWithFrame:R(24, s.height - 41, 318, 22)]; [field setBezeled:NO]; [field setBordered:NO]; [field setDrawsBackground:NO]; [field setFocusRingType:1]; [field setFont:font(15, .23)]; [field setTextColor:[NSColor whiteColor]];
            [field setAppearance:[NSAppearance appearanceNamed:@"NSAppearanceNameDarkAqua"]]; [field setPlaceholderString:T(@"Scrivi un messaggio per domani", @"Write a note for tomorrow")]; [[field cell] setUsesSingleLineMode:YES]; [[field cell] setScrollable:YES]; [[field cell] setSendsActionOnEndEditing:NO];
            [field setTarget:self]; [field setAction:@selector(throwIt)]; [field setStringValue:draft ? draft : @""]; [face addSubview:field];
            [self chip:T(@"In mare", @"To sea") x:s.width - 134 y:y w:78 strong:YES act:^{ [me throwIt]; }]; [self round:'x' label:T(@"Chiudi", @"Close") x:s.width - 48 y:y + 14 size:28 act:^{ [me goBack]; }];
        } else if (seaStep == 1) {
            [self chip:T(@"Ripesca", @"Fish out") x:s.width - 138 y:y w:82 strong:YES act:^{ [me fishOut]; }]; [self round:'x' label:T(@"Chiudi", @"Close") x:s.width - 48 y:y + 14 size:28 act:^{ [me goBack]; }];
        } else if (seaStep == 2) {
            [self round:'x' label:seaLuck ? T(@"Chiudi", @"Close") : T(@"Ricordamelo tra un’ora", @"Remind me in an hour") x:s.width - 48 y:s.height - 28 size:28 act:^{ [me goBack]; }];
            if (!seaLuck) {
                [self chip:T(@"Fatto", @"Done") x:24 y:s.height - 142 w:62 strong:YES act:^{ [me seaDone]; }]; [self chip:T(@"Ributta in mare", @"Throw back") x:92 y:s.height - 142 w:122 strong:NO act:^{ [me throwBack]; }]; [self chip:T(@"Copia", @"Copy") x:220 y:s.height - 142 w:62 strong:NO act:^{ [me copySea]; }]; copyChip = [[face subviews] lastObject];
            }
        }
    } else if (mode == CROP) {
        [face addSubview:crop]; CGFloat x = 18, y = s.height - 46; NSArray *t = cropFlip ? @[ T(@"Libero", @"Free"), @"1:1", @"4:3", @"5:4", @"16:9" ] : @[ T(@"Libero", @"Free"), @"1:1", @"3:4", @"4:5", @"9:16" ];
        for (int i = 0; i < 5; i++) { CGFloat z = i ? 50 : 64; [self chip:[t objectAtIndex:i] x:x y:y w:z strong:NO act:^{ [me ratio:i]; }]; ((Chip*)[[face subviews] lastObject])->tint = i == cropPick; x += z + 6; }
        [self round:'s' label:T(@"Scambia orizzontale e verticale", @"Swap portrait and landscape") x:x y:y + 14 size:28 act:^{ [me flip]; }];
        [self round:'x' label:T(@"Chiudi", @"Close") x:s.width - 136 y:y + 14 size:28 act:^{ [me hide]; }]; [self chip:T(@"Ritaglia", @"Crop") x:s.width - 100 y:y w:82 strong:YES act:^{ [me cropDone]; }];
    } else if (mode == PICK) {
        NSArray *l = formatsFor(dropKind); CGFloat x = 116;
        for (NSUInteger i = 0; i < [l count]; i++, x += 68) { NSString *t = [l objectAtIndex:i]; [self chip:t x:x y:14 w:62 strong:NO act:^{ [me start:1 format:t]; }]; }
        [self round:'x' label:T(@"Chiudi", @"Close") x:x + 4 y:28 size:28 act:^{ [me hide]; }];
    } else if (mode == WORK) {
        [self chip:jobBusy ? T(@"Annulla", @"Cancel") : T(@"Nascondi", @"Hide") x:s.width - 88 y:9 w:78 strong:NO act:^{ [me workButton]; }];
    } else if (mode == DONE) {
        [self scene:dusk(s, 0, s.height - 48, YES, 1, 0, [self still]) size:s]; [self cover:s];
        [self chip:@"+5 min" x:s.width - 158 y:s.height - 44 w:62 strong:NO act:^{ [me startMinutes:5]; [me hide]; }];
        [self chip:T(@"Chiudi", @"Close") x:s.width - 90 y:s.height - 44 w:70 strong:YES act:^{ [me hide]; }];
    }
    [face setNeedsDisplay:YES];
}

- (NSScreen*)screenForMouse {
    NSArray *l = [NSScreen screens]; NSPoint p = [NSEvent mouseLocation];
    for (NSUInteger i = 0; i < [l count]; i++) { NSRect f = [[l objectAtIndex:i] frame]; if (p.x >= f.origin.x && p.x < f.origin.x + f.size.width && p.y >= f.origin.y && p.y <= f.origin.y + f.size.height) return [l objectAtIndex:i]; }
    return [l firstObject];
}
- (void)move:(NSString*)key from:(id)from to:(id)to spring:(BOOL)spring {
    CAAnimation *a;
    if (spring) { CASpringAnimation *s = [CASpringAnimation animationWithKeyPath:key]; [s setMass:1]; [s setStiffness:1050]; [s setDamping:50]; [s setDuration:[s settlingDuration]]; a = s; }
    else { a = [CABasicAnimation animationWithKeyPath:key]; [a setDuration:.19]; [a setTimingFunction:[CAMediaTimingFunction functionWithName:@"easeInEaseOut"]]; }
    [a setFromValue:from]; [a setToValue:to]; [shape addAnimation:a forKey:key];
}
- (void)shapeTo:(NSRect)r radius:(CGFloat)rad opacity:(float)op spring:(BOOL)spring {
    CALayer *now = fromTop ? nil : [shape presentationLayer]; if (!now) now = shape; fromTop = NO;
    id b0 = [now valueForKey:@"bounds"], p0 = [now valueForKey:@"position"], c0 = [now valueForKey:@"cornerRadius"], o0 = [now valueForKey:@"opacity"];
    NSPoint c = { r.origin.x + r.size.width / 2, r.origin.y + r.size.height / 2 }; NSRect b = R(0, 0, r.size.width, r.size.height);
    BOOL calm = [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion];
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    [shape setBounds:b]; [shape setPosition:c]; [shape setCornerRadius:rad]; [shape setOpacity:op];
    [CATransaction commit];
    if (calm) { CAAnimation *f = [CABasicAnimation animationWithKeyPath:@"opacity"]; [f setDuration:.2]; [f setFromValue:o0]; [f setToValue:[NSNumber numberWithDouble:op]]; [shape removeAllAnimations]; [shape addAnimation:f forKey:@"opacity"]; return; }
    [self move:@"bounds" from:b0 to:[NSValue valueWithRect:b] spring:spring];
    [self move:@"position" from:p0 to:[NSValue valueWithPoint:c] spring:spring];
    [self move:@"cornerRadius" from:c0 to:[NSNumber numberWithDouble:rad] spring:NO];
    CAAnimation *f = [CABasicAnimation animationWithKeyPath:@"opacity"]; [f setDuration:.08]; [f setFromValue:o0]; [f setToValue:[NSNumber numberWithDouble:op]]; [shape addAnimation:f forKey:@"opacity"];
}
- (NSRect)hiddenRect { return R(PANEL_W / 2 - 34, PANEL_H + 4, 68, 24); }
- (void)show:(Mode)m {
    if (shooting) return;
    if (mode == QR && m != QR) [self shareEnd];
    if (mode == SEA && m != SEA) [self seaLeft];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(hide) object:nil]; [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(gone) object:nil];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(leaveCheck) object:nil]; [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(designLeave) object:nil];
    BOOL fresh = mode == HIDDEN; mode = m; if (m == HOME) [self pruneFiles]; else picking = timing = powering = framing = NO;
    NSSize s = m == HOME ? [self homeSize] : m == DROP ? S([self dropWidth], 92) : m == PICK ? S(166 + 68 * [formatsFor(dropKind) count], 56) : m == WORK ? S(466, 46) : m == LOAD ? S(374, 46) : m == CROP ? S(580, 430) : m == DISK ? S(438, 60) : m == SEA ? (seaStep == 2 ? S(500, seaLuck ? 270 : 312) : S(500, 226)) : m == HUNG ? S(502, 64) : m == QR ? S(262, sharing ? 336 : 316) : m == CALC ? S(274, 413) : m == CLIP ? [self clipSize] : m == DESIGN ? [self designSize] : m == DONE ? S(340, 132) : S(300, 46);
    if (fresh || ![panel isVisible]) {
        NSScreen *sc = [self screenForMouse]; NSRect f = [sc frame], v = [sc visibleFrame];
        CGFloat bar = f.origin.y + f.size.height - v.origin.y - v.size.height; if (bar < 24) bar = 24;
        CGFloat cx = f.origin.x + f.size.width / 2;
        [panel setFrame:R(cx - PANEL_W / 2, f.origin.y + f.size.height - PANEL_H, PANEL_W, PANEL_H) display:NO];
        area = R(PANEL_W / 2, PANEL_H - bar - 8, cx - PANEL_W / 2, f.origin.y + f.size.height - PANEL_H);
        if (![panel isVisible]) { [CATransaction begin]; [CATransaction setDisableActions:YES]; NSRect h = [self hiddenRect]; NSPoint c = { h.origin.x + h.size.width / 2, h.origin.y + h.size.height / 2 }; [shape removeAllAnimations]; [shape setBounds:R(0, 0, h.size.width, h.size.height)]; [shape setPosition:c]; [shape setCornerRadius:12]; [CATransaction commit]; fromTop = YES; }
    }
    NSRect r = R(area.origin.x - s.width / 2, area.origin.y - s.height, s.width, s.height);
    [face setFrame:r]; [self fillFace:s]; [face setHidden:NO];
    [panel orderFrontRegardless];
    [self shapeTo:r radius:s.height > 92 ? 44 : s.height / 2 opacity:1 spring:YES];
    CAAnimation *f = [CABasicAnimation animationWithKeyPath:@"opacity"]; [f setFromValue:fresh ? @0 : [NSNumber numberWithDouble:.4]]; [f setToValue:@1]; [f setDuration:.12]; [f setBeginTime:CACurrentMediaTime() + .03]; [f setFillMode:@"backwards"]; [[face layer] addAnimation:f forKey:@"opacity"];
    if (fresh && ![[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion]) { CASpringAnimation *g = [CASpringAnimation animationWithKeyPath:@"transform.translation.y"]; [g setMass:1]; [g setStiffness:1050]; [g setDamping:50]; [g setDuration:[g settlingDuration]]; [g setFromValue:@16]; [g setToValue:@0]; [[face layer] addAnimation:g forKey:@"rise"]; }
    openedAt = [NSDate timeIntervalSinceReferenceDate]; wasInside = NO; [self optionsKey:m == HOME && [panel alphaValue] > .5];
}
- (void)hide {
    if (mode == HIDDEN) return;
    [self shareEnd];
    if (mode == SEA) [self seaLeft];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(hide) object:nil];
    if (mode == HUNG && hungApp) [hungSince setObject:[NSNumber numberWithDouble:[NSDate timeIntervalSinceReferenceDate] + 50] forKey:[NSNumber numberWithInt:[hungApp processIdentifier]]];
    [self optionsKey:NO]; mode = HIDDEN; qrText = qrNet = nil; qrPic = nil; picking = timing = powering = framing = NO; crop = nil; spots = nil;
    CAAnimation *f = [CABasicAnimation animationWithKeyPath:@"opacity"]; [f setFromValue:@1]; [f setToValue:@0]; [f setDuration:.09]; [f setFillMode:@"forwards"]; [f setRemovedOnCompletion:NO]; [[face layer] addAnimation:f forKey:@"opacity"];
    [self shapeTo:[self hiddenRect] radius:12 opacity:1 spring:NO]; [self performSelector:@selector(gone) withObject:nil afterDelay:.21];
}
- (void)gone { if (mode != HIDDEN) return; [face setHidden:YES]; [panel orderOut:nil]; }

- (BOOL)mouseInside {
    NSPoint p = [NSEvent mouseLocation]; CGFloat x = p.x - area.size.width, y = p.y - area.size.height; NSSize z = [self homeSize]; CGFloat w = z.width;
    return x > area.origin.x - w / 2 - 18 && x < area.origin.x + w / 2 + 18 && y > area.origin.y - z.height - 18;
}
- (BOOL)centerOnly { return [[NSUserDefaults standardUserDefaults] boolForKey:@"centerOnly"]; }
- (int)mouseOnEdge {
    NSRect f = [[self screenForMouse] frame]; NSPoint p = [NSEvent mouseLocation]; CGFloat x = p.x - f.origin.x, d = x - f.size.width / 2;
    if (p.y < f.origin.y + f.size.height - 2) return 0;
    if (d > -90 && d < 90) return 1;
    return ![self centerOnly] && x > 40 && x < f.size.width - 40 ? 2 : 0;
}
- (void)edgeCheck { edgeWait = NO; int e = mode != HOME && mode != DROP && !BUSY(mode) ? [self mouseOnEdge] : 0; if (e) { [self openHome]; if (e == 2) [self performSelector:@selector(leaveCheck) withObject:nil afterDelay:3]; } }
- (void)leaveCheck { if (mode == HOME && !picking && ![self mouseInside]) [self hide]; }
- (void)hungWatch {
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"hungOff"]) { if (mode == HUNG) [self hide]; return; }
    double now = [NSDate timeIntervalSinceReferenceDate]; if (!hungSince || now - hungPoll > 9) hungSince = [NSMutableDictionary new]; hungPoll = now;
    if (mode == HUNG && ([hungApp isTerminated] || !frozen([hungApp processIdentifier]))) { NSString *n = [hungApp localizedName]; BOOL gone = [hungApp isTerminated]; [hungSince removeObjectForKey:[NSNumber numberWithInt:[hungApp processIdentifier]]]; hungApp = nil; [self hide]; if (!gone) [self say:clipped(n, font(13, .3), 180) text:T(@"risponde di nuovo", @"is responding again") icon:@"checkmark" seconds:2]; return; }
    NSArray *l = [[NSWorkspace sharedWorkspace] runningApplications]; int own = getpid();
    for (NSUInteger i = 0; i < [l count]; i++) {
        id a = [l objectAtIndex:i]; int p = [a processIdentifier]; if (p <= 0 || p == own || [a activationPolicy] != 0 || [[a bundleIdentifier] isEqualToString:@"com.apple.finder"]) continue;
        NSNumber *k = [NSNumber numberWithInt:p]; if (!frozen(p)) { [hungSince removeObjectForKey:k]; continue; }
        NSNumber *t = [hungSince objectForKey:k]; if (!t) { [hungSince setObject:[NSNumber numberWithDouble:now] forKey:k]; continue; }
        if (now - [t doubleValue] < 10 || mode == HOME || mode == DROP || BUSY(mode)) continue;
        hungApp = a; hungIcon = [a icon]; hungShown = now; [self show:HUNG]; return;
    }
}
- (void)killHung {
    if (!hungApp || [NSDate timeIntervalSinceReferenceDate] - hungShown < .7) return;
    id a = hungApp; hungApp = nil; [self hide]; [a forceTerminate]; [self performSelector:@selector(killed:) withObject:a afterDelay:1.2];
}
- (void)killed:(id)a { NSString *n = clipped([a localizedName], font(13, .3), 180); if ([a isTerminated]) [self say:n text:T(@"è stata chiusa", @"was closed") icon:@"checkmark" seconds:2]; else [self say:T(@"Non riuscito", @"Didn’t work") text:n icon:@"exclamationmark.triangle" seconds:3]; }
- (void)mDaily:(id)s { NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; BOOL off = ![d boolForKey:@"updateOff"]; [d setBool:off forKey:@"updateOff"]; [updItem setState:!off]; }
- (void)mHung:(id)s { NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; BOOL off = ![d boolForKey:@"hungOff"]; [d setBool:off forKey:@"hungOff"]; [hungItem setState:!off]; }
- (void)sheetGone { [self performSelector:@selector(giveBack) withObject:nil afterDelay:.05]; }
- (void)giveBack { if (![sheet isVisible] && ![panel isKeyWindow]) [APP deactivate]; }
- (void)applicationDidBecomeActive:(id)n { if (activeTimer) return; activeTimer = [NSTimer timerWithTimeInterval:.03 target:self selector:@selector(follow) userInfo:nil repeats:YES]; [activeTimer setTolerance:.01]; [[NSRunLoop mainRunLoop] addTimer:activeTimer forMode:kCFRunLoopCommonModes]; }
- (void)applicationDidResignActive:(id)n { [activeTimer invalidate]; activeTimer = nil; }
- (void)follow { NSPoint p = [NSEvent mouseLocation]; if ((p.x == lastMouse.x && p.y == lastMouse.y) || [NSEvent pressedMouseButtons]) return; lastMouse = p; [self mouseMoved]; }
- (void)rehearse {
    if (mode != HIDDEN) return;
    [panel setAlphaValue:0]; [self show:HOME]; [face display]; [self performSelector:@selector(rehearsed) withObject:nil afterDelay:.04]; [self performSelectorInBackground:@selector(warmArt) withObject:nil]; [self performSelector:@selector(warmNext) withObject:nil afterDelay:.3];
}
- (void)rehearsed { if (mode == HOME) { mode = HIDDEN; [face setHidden:YES]; [panel orderOut:nil]; } [panel setAlphaValue:1]; }
- (void)warmArt { @autoreleasepool {
    NSArray *l = @[ @"deep", @"mid", @"near", @"glow", @"bottle", @"bubble" ]; NSMutableDictionary *d = [NSMutableDictionary new];
    for (NSUInteger i = 0; i < [l count]; i++) { id o = artFile([l objectAtIndex:i]); if (o) [d setObject:o forKey:[@"art " stringByAppendingString:[l objectAtIndex:i]]]; }
    [self performSelectorOnMainThread:@selector(warmed:) withObject:d waitUntilDone:NO];
} }
- (void)warmed:(NSDictionary*)d { NSArray *k = [(NSMutableDictionary*)d allKeys]; for (NSUInteger i = 0; i < [k count]; i++) [store() setObject:[d objectForKey:[k objectAtIndex:i]] forKey:[k objectAtIndex:i]]; }
- (void)warmNext {
    NSArray *l = @[ @"tray.and.arrow.down", @"arrow.triangle.2.circlepath", @"arrow.down.right.and.arrow.up.left", @"crop", @"qrcode", @"doc.on.doc", @"scissors", @"doc.on.clipboard", @"trash", @"checkmark", @"eject" ];
    if (warmAt >= (int)[l count]) return;
    symbol([l objectAtIndex:warmAt++]); [self performSelector:@selector(warmNext) withObject:nil afterDelay:.08];
}
- (void)mouseMoved {
    if (mode == HIDDEN) { NSPoint p = [NSEvent mouseLocation]; double now = CACurrentMediaTime(); NSRect f = nearScreen; if (now < nearUntil && p.x >= f.origin.x && p.x < f.origin.x + f.size.width && p.y >= f.origin.y && p.y < f.origin.y + f.size.height - 3) return; nearScreen = [[self screenForMouse] frame]; nearUntil = now + 3; }
    if (mode == HOME) {
        if ([self mouseInside]) wasInside = YES;
        else if (wasInside || [NSDate timeIntervalSinceReferenceDate] - openedAt > 5) { [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(leaveCheck) object:nil]; [self performSelector:@selector(leaveCheck) withObject:nil afterDelay:.3]; }
    } else if (mode == DROP) { [self hide]; } else if (!BUSY(mode)) {
        int e = [self mouseOnEdge]; if (!e || [NSDate timeIntervalSinceReferenceDate] < quiet) return;
        if (speed == 2) return;
        if (e == 1 && !speed) { [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(edgeCheck) object:nil]; [self edgeCheck]; }
        else if (!edgeWait) { edgeWait = YES; [self performSelector:@selector(edgeCheck) withObject:nil afterDelay:speed ? .45 : .1]; }
    }
}
- (void)mouseClicked {
    dragCount = [[NSPasteboard pasteboardWithName:@"Apple CFPasteboard drag"] changeCount];
    quiet = [NSDate timeIntervalSinceReferenceDate] + .6; edgeWait = NO; [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(edgeCheck) object:nil];
    if (mode == HOME && ![self mouseInside]) [self hide];
}
- (void)openByHand { [self openHome]; [self performSelector:@selector(leaveCheck) withObject:nil afterDelay:6]; }
- (void)goBack { [self openByHand]; qrText = qrNet = nil; qrPic = nil; }
- (void)toggle { if (mode == HOME || mode == CALC || mode == CROP || mode == SEA || mode == QR || mode == HUNG || mode == DESIGN) [self hide]; else [self openByHand]; }
- (void)openHome { [self show:HOME]; if ([drives count]) [self performSelectorInBackground:@selector(scan) withObject:nil]; }

- (void)escape { if (mode == SEA) [self hide]; }
- (NSString*)bottled { return [[NSUserDefaults standardUserDefaults] objectForKey:@"bottle"]; }
- (void)openSea { seaLuck = 0; [self seaAt:[self bottled] ? 1 : 0]; }
- (void)seaAt:(int)k {
    seaStep = k; [self show:SEA]; if (k == 0) { [panel makeKeyWindow]; [panel makeFirstResponder:field]; }
}
- (void)seaLeft {
    if (seaStep == 0 && field) draft = [field stringValue]; field = nil;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; if (seaStep == 2 && !seaLuck && [self bottled] && [[d objectForKey:@"bottleDue"] doubleValue] <= time(0)) [d setObject:[NSNumber numberWithDouble:time(0) + 3600] forKey:@"bottleDue"];
}
- (void)throwText:(NSString*)t {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; [d setObject:t forKey:@"bottle"]; [d setObject:[NSNumber numberWithDouble:time(0)] forKey:@"bottleAt"]; [d setObject:[NSNumber numberWithDouble:nextMorning()] forKey:@"bottleDue"];
    field = nil; draft = nil; [self seaAt:3]; [self performSelector:@selector(sunk) withObject:nil afterDelay:2.1];
}
- (void)throwIt {
    if (mode != SEA || seaStep != 0) return;
    NSString *t = [[field stringValue] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; if (![t length]) return;
    if ([t length] > 140) t = [t substringToIndex:[t rangeOfComposedCharacterSequenceAtIndex:140].location];
    [self throwText:t];
}
- (void)sunk { if (mode != SEA || seaStep != 3) return; [self hide]; [self say:T(@"In mare", @"Out at sea") text:backWhen([[[NSUserDefaults standardUserDefaults] objectForKey:@"bottleDue"] doubleValue], YES) icon:@"paperplane" seconds:1.8]; }
- (void)fishOut { seaText = [self bottled]; if (seaText) [self seaAt:2]; else [self hide]; }
- (void)seaDone { NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; [d setObject:nil forKey:@"bottle"]; [d setObject:nil forKey:@"bottleDue"]; [self hide]; }
- (void)throwBack { NSString *t = [self bottled]; if (t) [self throwText:t]; else [self hide]; }
- (void)copySea { NSPasteboard *b = [NSPasteboard generalPasteboard]; [b clearContents]; [b setString:seaText forType:@"public.utf8-plain-text"]; clipCount = [b changeCount]; copyChip->title = T(@"Copiato", @"Copied"); [copyChip setNeedsDisplay:YES]; }
- (void)tide {
    [self checkDaily];
    if (mode != HIDDEN || shooting || [sheet isVisible]) return;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; NSString *t = [self bottled];
    if (t) { if ([[d objectForKey:@"bottleDue"] doubleValue] <= time(0)) { seaLuck = 0; seaText = t; [self seaAt:2]; } return; }
    int today = dayOf(time(0)); if (hourNow() < 10 || [d integerForKey:@"luck"] == today) return;
    BOOL first = [d objectForKey:@"luck"] == nil; [d setObject:[NSNumber numberWithInt:today] forKey:@"luck"]; if (first || arc4random_uniform(40)) return;
    NSArray *l = @[ T(@"Qui tutto tranquillo. C’è ancora una palma.", @"All quiet here. Still one palm tree."), T(@"Nessuna nave all’orizzonte. Ottimo.", @"No ships on the horizon. Excellent."), T(@"Il teschio dice che hai lavorato abbastanza.", @"The skull says you’ve worked enough."), T(@"Alza gli occhi dallo schermo: da qualche parte c’è il mare.", @"Look up from the screen: somewhere there’s the sea.") ];
    seaLuck = 1; seaText = [l objectAtIndex:arc4random_uniform((unsigned)[l count])]; [self seaAt:2]; [self performSelector:@selector(hide) withObject:nil afterDelay:20];
}

- (void)scan { @autoreleasepool { [self performSelectorOnMainThread:@selector(scanned:) withObject:allDrives() waitUntilDone:NO]; } }
- (void)scanned:(NSArray*)l { NSMutableArray *k = [NSMutableArray new]; for (NSUInteger i = 0; i < [l count] && i < 3; i++) [k addObject:[l objectAtIndex:i]]; if ([k isEqualToArray:drives]) return; drives = k; [self refreshHome]; }
- (void)mounted:(id)n { [self performSelectorInBackground:@selector(meet:) withObject:[[n userInfo] objectForKey:@"NSWorkspaceVolumeURLKey"]]; }
- (void)meet:(NSURL*)u { @autoreleasepool { NSDictionary *d = u ? driveInfo(u) : nil; [self scan]; if (d) [self performSelectorOnMainThread:@selector(greet:) withObject:d waitUntilDone:NO]; } }
- (void)greet:(NSDictionary*)d { if (mode == HOME || mode == DROP || BUSY(mode)) return; drive = d; [self show:DISK]; [self performSelector:@selector(diskLeave) withObject:nil afterDelay:8]; }
- (void)diskLeave { if (mode != DISK) return; if ([self mouseInside]) { [self performSelector:@selector(diskLeave) withObject:nil afterDelay:2]; return; } [self hide]; }
- (void)unmounted:(id)n {
    NSString *p = [[[n userInfo] objectForKey:@"NSWorkspaceVolumeURLKey"] path]; if (mode == DISK && !ejecting && [[drive objectForKey:@"path"] isEqualToString:p]) [self hide];
    [self performSelectorInBackground:@selector(scan) withObject:nil];
}
- (void)eject:(NSDictionary*)d { if (ejecting || !d) return; ejecting = YES; [self hide]; [self say:T(@"Espello", @"Ejecting") text:clipped([d objectForKey:@"name"], font(13, 0), 180) icon:@"eject" seconds:60]; [self performSelectorInBackground:@selector(ejectWork:) withObject:d]; }
- (void)ejectWork:(NSDictionary*)d { @autoreleasepool { BOOL ok = [[NSWorkspace sharedWorkspace] unmountAndEjectDeviceAtURL:[NSURL fileURLWithPath:[d objectForKey:@"path"]] error:0]; [self performSelectorOnMainThread:@selector(ejected:) withObject:@[ d, [NSNumber numberWithBool:ok] ] waitUntilDone:NO]; [self scan]; } }
- (void)ejected:(NSArray*)a {
    NSString *n = clipped([[a objectAtIndex:0] objectForKey:@"name"], font(13, .3), 180); ejecting = NO; if (mode == DISK) [self hide];
    if ([[a objectAtIndex:1] boolValue]) [self say:T(@"Puoi scollegarla", @"Safe to unplug") text:n icon:@"checkmark" seconds:3];
    else [self say:[NSString stringWithFormat:T(@"%@ è in uso", @"%@ is in use"), n] text:T(@"chiudi i suoi file e riprova", @"close its files and try again") icon:@"exclamationmark.triangle" seconds:4];
}
- (void)refreshHome {
    if (mode != HOME) return;
    NSSize a = [face bounds].size, b = [self homeSize]; if (a.width == b.width && a.height == b.height) { [self fillFace:a]; return; }
    [self show:HOME]; wasInside = [self mouseInside];
}

- (void)note:(NSString*)t value:(NSString*)v color:(NSColor*)c seconds:(double)s { noteTitle = t; noteValue = v; noteColor = c; [self show:NOTE]; [self performSelector:@selector(hide) withObject:nil afterDelay:s]; }
- (void)power {
    Battery old = bat, b = readBattery(); bat = b; if (!b.present) return;
    if (b.plugged) warned = 101;
    if (mode == HOME) { [self refreshHome]; return; }
    if (mode == DROP || BUSY(mode)) return;
    NSString *pc = [NSString stringWithFormat:@"%d%%", b.level];
    if (old.present && old.plugged != b.plugged) { [self note:b.plugged ? T(@"Corrente collegata", @"Power connected") : T(@"A batteria", @"On battery") value:pc color:b.plugged ? green() : [NSColor whiteColor] seconds:3]; if (!b.plugged) warned = b.level <= 5 ? 5 : b.level <= 10 ? 10 : b.level <= 20 ? 20 : 101; return; }
    int step = b.level <= 5 ? 5 : b.level <= 10 ? 10 : b.level <= 20 ? 20 : 101;
    if (!b.plugged && step < warned) { warned = step; [self note:T(@"Batteria quasi scarica", @"Battery is low") value:pc color:orange() seconds:6]; }
}

- (void)updateItem {
    NSStatusBarButton *b = [item button]; int t = [self seconds];
    [b setTitle:!running ? @"" : t >= 3600 ? [NSString stringWithFormat:@" %d:%02d:%02d", t / 3600, t / 60 % 60, t % 60] : [NSString stringWithFormat:@" %d:%02d", t / 60, t % 60]];
}
- (void)tick {
    if (running && !paused && !shooting && [self seconds] <= 0) { running = NO; [self stopTicker]; [self updateItem]; [[NSSound soundNamed:@"Glass"] play]; [self show:DONE]; [self performSelector:@selector(hide) withObject:nil afterDelay:60]; return; }
    [self updateItem]; if (mode == HOME) [face setNeedsDisplay:YES];
}
- (void)stopTicker { [ticker invalidate]; ticker = nil; }
- (void)startTicker { [self stopTicker]; ticker = [NSTimer timerWithTimeInterval:1 target:self selector:@selector(tick) userInfo:nil repeats:YES]; [ticker setTolerance:.1]; [[NSRunLoop mainRunLoop] addTimer:ticker forMode:kCFRunLoopCommonModes]; }
- (void)startMinutes:(int)m { picking = timing = powering = framing = NO; running = YES; paused = NO; span = m * 60; end = [NSDate timeIntervalSinceReferenceDate] + span; [self startTicker]; [self updateItem]; [self refreshHome]; }
- (void)addSeconds:(int)s { span += s; if (paused) left += s; else end += s; [self updateItem]; [self refreshHome]; }
- (void)togglePause { if (paused) { end = [NSDate timeIntervalSinceReferenceDate] + left; paused = NO; [self startTicker]; } else { left = end - [NSDate timeIntervalSinceReferenceDate]; paused = YES; [self stopTicker]; } [self updateItem]; [self refreshHome]; }
- (void)stopTimer { running = paused = NO; [self stopTicker]; [self updateItem]; [self refreshHome]; }

- (NSString*)agentPath { return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/LaunchAgents/io.github.superlongevity.lostisland.plist"]; }
- (void)mEdge:(id)s { BOOL c = ![self centerOnly]; [[NSUserDefaults standardUserDefaults] setBool:c forKey:@"centerOnly"]; [edgeItem setState:!c]; }
- (void)writeAgent { [@{ @"Label": @"io.github.superlongevity.lostisland", @"ProgramArguments": @[ [[NSBundle mainBundle] executablePath] ], @"RunAtLoad": @YES, @"ProcessType": @"Interactive" } writeToFile:[self agentPath] atomically:YES]; }
- (void)mLogin:(id)s {
    NSString *p = [self agentPath];
    if ([FM fileExistsAtPath:p]) [FM removeItemAtPath:p error:0];
    else { [FM createDirectoryAtPath:[NSHomeDirectory() stringByAppendingPathComponent:@"Library/LaunchAgents"] withIntermediateDirectories:YES attributes:nil error:0]; [self writeAgent]; }
    [loginItem setState:[FM fileExistsAtPath:p]];
}
- (void)mAbout:(id)s { [self page:0]; }

- (NSImage*)glyph {
    NSImage *i = [[NSImage alloc] initWithSize:S(18, 18)]; [i lockFocus]; [RGB(0, 0, 0, 1) setFill];
    [[NSBezierPath bezierPathWithRoundedRect:R(2, 14.5, 14, 1.5) xRadius:.75 yRadius:.75] fill]; [[NSBezierPath bezierPathWithRoundedRect:R(3, 5, 12, 7) xRadius:3.5 yRadius:3.5] fill];
    [i unlockFocus]; [i setTemplate:YES]; return i;
}
- (void)buildItem {
    item = [[NSStatusBar systemStatusBar] statusItemWithLength:-1]; NSStatusBarButton *b = [item button];
    [b setImage:[self glyph]]; [b setImagePosition:2]; [b setFont:[NSFont monospacedDigitSystemFontOfSize:12 weight:0]]; [b setToolTip:@"Lost Island"];
    NSMenu *m = [[NSMenu alloc] initWithTitle:@""]; NSMenuItem *i;
    i = [m addItemWithTitle:T(@"Preferenze…", @"Preferences…") action:@selector(mOptions:) keyEquivalent:@"p"]; [i setTarget:self];
    i = [m addItemWithTitle:T(@"Verifica aggiornamenti…", @"Check for Updates…") action:@selector(mUpdate:) keyEquivalent:@""]; [i setTarget:self]; [m addItem:[NSMenuItem separatorItem]]; [self listen];
    i = [m addItemWithTitle:T(@"Novità", @"What’s New") action:@selector(mNews:) keyEquivalent:@""]; [i setTarget:self];
    i = [m addItemWithTitle:T(@"Informazioni", @"About") action:@selector(mAbout:) keyEquivalent:@""]; [i setTarget:self];
    [m addItem:[NSMenuItem separatorItem]]; i = [m addItemWithTitle:T(@"Disinstalla…", @"Uninstall…") action:@selector(mRemove:) keyEquivalent:@""]; [i setTarget:self];
    i = [m addItemWithTitle:T(@"Esci", @"Quit") action:@selector(mQuit:) keyEquivalent:@"q"]; [i setTarget:self];
    [item setMenu:m];
}
- (NSString*)spare { return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Lost Island/preferenze.plist"]; }
- (void)recall {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; NSString *own = @"io.github.superlongevity.lostisland"; NSDictionary *old = [d objectForKey:@"seen"] ? nil : [NSDictionary dictionaryWithContentsOfFile:[self spare]];
    if ([old objectForKey:@"seen"]) { NSMutableDictionary *all = [NSMutableDictionary new]; NSDictionary *now = [d persistentDomainForName:own]; NSArray *k = [old allKeys]; for (NSUInteger i = 0; i < [k count]; i++) [all setObject:[old objectForKey:[k objectAtIndex:i]] forKey:[k objectAtIndex:i]]; k = [now allKeys]; for (NSUInteger i = 0; i < [k count]; i++) [all setObject:[now objectForKey:[k objectAtIndex:i]] forKey:[k objectAtIndex:i]]; [d setPersistentDomain:all forName:own]; }
    [[NSClassFromString(@"NSNotificationCenter") defaultCenter] addObserver:self selector:@selector(changed:) name:@"NSUserDefaultsDidChangeNotification" object:nil]; [self soon];
}
- (void)changed:(id)n { [self performSelectorOnMainThread:@selector(soon) withObject:nil waitUntilDone:NO]; }
- (void)soon { [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(keep) object:nil]; [self performSelector:@selector(keep) withObject:nil afterDelay:.5]; }
- (void)keep {
    NSMutableDictionary *m = [[[NSUserDefaults standardUserDefaults] persistentDomainForName:@"io.github.superlongevity.lostisland"] mutableCopy]; if (![m objectForKey:@"seen"]) return;
    NSArray *l = @[ @"guard", @"guiding", @"guideAsked", @"asked", @"folders" ]; for (NSUInteger i = 0; i < [l count]; i++) [m removeObjectForKey:[l objectAtIndex:i]];
    [FM createDirectoryAtPath:[[self spare] stringByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:@{ @"NSFilePosixPermissions": @448 } error:0]; [m writeToFile:[self spare] atomically:YES];
}
- (void)applicationDidFinishLaunching:(id)n {
    [self recall];
    activity = [[NSProcessInfo processInfo] beginActivityWithOptions:0x00EFFFFFull reason:@"Lost Island"]; if ([FM fileExistsAtPath:[self agentPath]]) [self writeAgent];
    Bar *bar = [[Bar alloc] initWithContentRect:R(0, 0, PANEL_W, PANEL_H) styleMask:128 backing:2 defer:NO]; bar->owner = self; panel = bar;
    [panel setOpaque:NO]; [panel setBackgroundColor:[NSColor clearColor]]; [panel setHasShadow:NO]; [panel setLevel:27]; [panel setHidesOnDeactivate:NO]; [panel setReleasedWhenClosed:NO]; [panel setBecomesKeyOnlyIfNeeded:YES]; [panel setCollectionBehavior:1 | 16 | 64 | 256];
    Root *base = [[Root alloc] initWithFrame:R(0, 0, PANEL_W, PANEL_H)]; base->owner = self; root = base; [root registerForDraggedTypes:@[ @"public.file-url", @"public.png", @"public.tiff", @"public.url", @"public.utf8-plain-text", @"org.mozilla.custom-clipdata" ]]; [root setWantsLayer:YES]; [panel setContentView:root];
    shape = [CALayer new]; [shape setBackgroundColor:[ink() CGColor]]; [shape setBorderColor:[RGB(255, 255, 255, .16) CGColor]]; [shape setBorderWidth:.5]; [shape setZPosition:-1]; [[root layer] addSublayer:shape];
    face = [[Face alloc] initWithFrame:R(0, 0, 10, 10)]; face->owner = self; [face setWantsLayer:YES]; [face setHidden:YES]; [root addSubview:face];
    files = [NSMutableArray new]; NSArray *kept = [[NSUserDefaults standardUserDefaults] arrayForKey:@"files"]; if (kept) [files addObjectsFromArray:kept];
    custom = (int)[[NSUserDefaults standardUserDefaults] integerForKey:@"minutes"]; if (custom < 1 || custom > 999) custom = 15;
    clipCount = [[NSPasteboard generalPasteboard] changeCount]; [self watchAfter:.06];
    id centre = [[NSWorkspace sharedWorkspace] notificationCenter]; [centre addObserver:self selector:@selector(mounted:) name:@"NSWorkspaceDidMountNotification" object:nil]; [centre addObserver:self selector:@selector(unmounted:) name:@"NSWorkspaceDidUnmountNotification" object:nil]; [self performSelectorInBackground:@selector(scan) withObject:nil];
    NSUserDefaults *mem = [NSUserDefaults standardUserDefaults]; if ([self bottled] && ![mem objectForKey:@"bottleAt"]) { [mem setObject:[NSNumber numberWithDouble:time(0)] forKey:@"bottleAt"]; [mem setObject:[NSNumber numberWithDouble:time(0)] forKey:@"bottleDue"]; }
    hungTimer = [NSTimer timerWithTimeInterval:3 target:self selector:@selector(hungWatch) userInfo:nil repeats:YES]; [hungTimer setTolerance:1]; [[NSRunLoop mainRunLoop] addTimer:hungTimer forMode:kCFRunLoopCommonModes];
    tideTimer = [NSTimer timerWithTimeInterval:20 target:self selector:@selector(tide) userInfo:nil repeats:YES]; [tideTimer setTolerance:5]; [[NSRunLoop mainRunLoop] addTimer:tideTimer forMode:kCFRunLoopCommonModes];
    [self performSelector:@selector(rehearse) withObject:nil afterDelay:.02];
    speed = (int)[[NSUserDefaults standardUserDefaults] integerForKey:@"speed"]; if (speed < 0 || speed > 2) speed = 0;
    [self buildItem]; bat = readBattery(); warned = 101;
    void *src = IOPSNotificationCreateRunLoopSource(powerChanged, 0); if (src) CFRunLoopAddSource(CFRunLoopGetMain(), src, kCFRunLoopDefaultMode);
    __unsafe_unretained Island *me = self; [NSEvent addGlobalMonitorForEventsMatchingMask:1ull << 5 handler:^(NSEvent *e) { [me mouseMoved]; }]; [NSEvent addGlobalMonitorForEventsMatchingMask:(1ull << 1) | (1ull << 3) handler:^(NSEvent *e) { [me mouseClicked]; }]; [NSEvent addGlobalMonitorForEventsMatchingMask:1ull << 6 handler:^(NSEvent *e) { [me mouseDragged]; }]; [NSEvent addGlobalMonitorForEventsMatchingMask:1ull << 2 handler:^(NSEvent *e) { [me mouseReleased]; }];
    static const EventType press = { 'keyb', 5 }; InstallEventHandler(GetApplicationEventTarget(), hotKey, 1, &press, 0, 0); [self rehook];
    [self performSelector:@selector(launch) withObject:nil afterDelay:.6]; [self performSelector:@selector(firstClose) withObject:nil afterDelay:6];
}
- (void)firstClose { [self leaveCheck]; [self offerRights]; }
- (void)offerRights {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; if ([d boolForKey:@"asked"] || (gTap && granted("CGPreflightScreenCaptureAccess"))) return;
    if ([sheet isVisible]) { [self performSelector:@selector(offerRights) withObject:nil afterDelay:3]; return; }
    [d setBool:YES forKey:@"asked"]; [self rightsPage];
}
@end

@implementation Rights
- (void)drawRect:(NSRect)r {
    NSSize s = [self bounds].size; NSColor *a = [NSColor labelColor], *b = [NSColor secondaryLabelColor]; int v = owner->rights;
    [b setFill]; CGFloat H = s.height, W = s.width; NSRectFillUsingOperation(R(0, H - 58, W, .5), 2);
    if (owner->tab == 0) {
        NSRectFillUsingOperation(R(28, H - 220, W - 56, .5), 2); text(T(@"Apri isola", @"Open island"), font(13, 0), a, 28, H - 248, 0); text(T(@"Screenshot in", @"Save screenshots to"), font(13, 0), a, 28, H - 288, 0);
        text(T(@"Orario bottiglia", @"Bottle time"), font(13, 0), a, 28, H - 334, 0); text([NSString stringWithFormat:@"%d:00", bottleHour()], digits(13, .4), a, 197 + (bottleHour() - 6) / 16.0 * 250, H - 314, 1);
        text(@"6", font(10, 0), b, 197, H - 360, 1); text(@"14", font(10, 0), b, 322, H - 360, 1); text(@"22", font(10, 0), b, 447, H - 360, 1);
        if ([owner->hotHint length]) text(owner->hotHint, font(11, 0), b, W / 2, 26, 1); return;
    }
    if (owner->tab == 1) {
        text(T(@"Quando arrivi al bordo", @"When you reach the edge"), font(13, 0), a, 28, H - 88, 0); [b setFill]; NSRectFillUsingOperation(R(28, H - 146, W - 56, .5), 2);
        text(T(@"Icone dell’isola", @"Island icons"), font(13, .4), a, 28, H - 168, 0); text(T(@"Trascina per riordinare. Le modifiche valgono subito.", @"Drag to rearrange. Changes apply right away."), font(11, 0), b, 28, 34, 0); return;
    }
    for (int i = 0; i < 3; i++) {
        CGFloat y = H - 90 - i * 32; BOOL on = (v >> i) & 1;
        [(on ? RGB(40, 180, 100, 1) : orange()) setFill]; [[NSBezierPath bezierPathWithRoundedRect:R(29, y - 4, 8, 8) xRadius:4 yRadius:4] fill];
        text(i == 0 ? T(@"Taglia, incolla e cestino", @"Cut, paste and Trash") : i == 1 ? T(@"Screenshot", @"Screenshots") : T(@"Scrivania, Documenti e Download", @"Desktop, Documents and Downloads"), font(13, 0), a, 48, y, 0);
        text(on ? T(@"Attivo", @"On") : T(@"Manca", @"Missing"), font(12, .23), b, W - 32, y, 2);
    }
    NSString *t = owner->guiding ? owner->guideStep == 2 ? T(@"Passo 2 di 3. Premi OK nelle tre finestre, una dopo l’altra.", @"Step 2 of 3. Click OK in the three windows, one after another.") : owner->guideStep == 0 ? T(@"Passo 1 di 3. Scegli “Apri Preferenze di Sistema”\ne spunta Lost Island in Accessibilità.", @"Step 1 of 3. Choose “Open System Preferences”\nand tick Lost Island under Accessibility.") : owner->guideStep == 1 ? T(@"Passo 3 di 3. Spunta Lost Island in Registrazione schermo.\nmacOS la chiude: si riapre da sola e hai finito.", @"Step 3 of 3. Tick Lost Island under Screen Recording.\nmacOS quits it: it reopens by itself and you’re done.") : T(@"Un attimo…", @"One moment…") : v == 7 ? T(@"Hai già dato tutti i permessi.", @"All permissions are on.") : T(@"L’isola funziona anche senza,\nma queste funzioni restano spente.", @"The island works without them,\nbut these features stay off.");
    if (owner->guiding && (owner->guideStep == 0 || owner->guideStep == 1)) text(T(@"Non è nell’elenco? Trascinala lì", @"Not on the list? Drag it there"), font(12, .23), a, W - 82, 34, 2);
    [t drawInRect:R(28, H - 226, W - 56, 36) withAttributes:@{ @"NSFont": font(12, 0), @"NSColor": b }];
}
@end

extern int GetEventParameter(void *e, unsigned name, unsigned type, void *got, unsigned long size, void *used, void *out);
static int hotKey(void *c, void *e, void *x) { HotKeyID k = { 0, 1 }; GetEventParameter(e, '----', 'hkid', 0, sizeof k, 0, &k); if (k.num == 2) [(Island*)gDelegate openOptions]; else [(Island*)gDelegate toggle]; return 0; }
static void *keyTap(void *p, unsigned type, void *e, void *x) {
    if (type >= 0xFFFFFFFEu) { if (gTap) CGEventTapEnable(gTap, 1); return e; }
    if (type != 10 || (CGEventGetFlags(e) & 0x140000) != 0x100000 || CGEventGetIntegerValueField(e, 8)) return e;
    long long k = CGEventGetIntegerValueField(e, 9); if ((k >= 7 && k <= 9) || (k == 51 && !(CGEventGetFlags(e) & 0xA0000))) [(Island*)gDelegate pressed:(int)k];
    return e;
}
static void fileEvents(void *s, void *x, unsigned long n, void *paths, const unsigned *f, const unsigned long long *ids) {
    NSArray *l = (__bridge NSArray*)paths; for (unsigned long i = 0; i < n; i++) [(Island*)gDelegate file:[l objectAtIndex:i] flags:f[i]];
}
static void powerChanged(void *ctx) { [(Island*)gDelegate power]; }

int main(int argc, char **argv) { @autoreleasepool {
    if (argc > 1 && strlen(argv[1]) == 7 && argv[1][2] == 's') return 100 + (keysOn() ? 1 : 0) + (granted("CGPreflightScreenCaptureAccess") ? 2 : 0);
    gIt = [[[NSLocale preferredLanguages] firstObject] hasPrefix:@"it"];
    if (![FM fileExistsAtPath:[[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:@"Contents/Resources/pronta"]]) return firstRun();
    NSApplication *a = APP; [a setActivationPolicy:1]; gDelegate = [Island new]; [a setDelegate:gDelegate]; [a run];
} return 0; }
