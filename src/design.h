- (BOOL)designOn { char o[8]; [self shown:o]; return strchr(o, 'd') != 0; }
- (BOOL)still { return [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion]; }
- (void)scene:(CALayer*)l size:(NSSize)s { NSView *v = [[NSView alloc] initWithFrame:R(0, 0, s.width, s.height)]; [v setLayer:l]; [v setWantsLayer:YES]; [face addSubview:v]; }
- (void)cover:(NSSize)s { Paint *p = [[Paint alloc] initWithFrame:R(0, 0, s.width, s.height)]; p->owner = self; paint = p; [face addSubview:p]; }
- (NSSize)designSize { return S(436, kit == 0 ? 218 : kit == 1 ? 222 : kit == 2 ? 282 : 244); }
- (NSNumber*)saved:(NSString*)k { return [[NSUserDefaults standardUserDefaults] objectForKey:k]; }
- (void)loadDesign {
    if (toolReady) return; toolReady = YES; int v = [[self saved:@"typeBase"] intValue], r = [self saved:@"typeRatio"] ? [[self saved:@"typeRatio"] intValue] : 2, w = [[self saved:@"loremWords"] intValue], p = [[self saved:@"loremParts"] intValue], c = [self saved:@"tint"] ? [[self saved:@"tint"] intValue] : 0xFF5733;
    root0 = v > 0 && v < 1000 ? v : 16; ratio = r >= 0 && r < 7 ? r : 2; amount[0] = w > 0 && w < 1000 ? w : 50; amount[1] = p > 0 && p < 21 ? p : 3; loremKind = [[self saved:@"loremKind"] intValue] == 1; tint[0] = c >> 16 & 255; tint[1] = c >> 8 & 255; tint[2] = c & 255; copied = -1;
    NSData *d = [NSData dataWithContentsOfFile:[[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:@"Contents/Resources/fogra.bin"]]; if ([d length] == LUT_SIZE) { inkTable = d; gInk = [d bytes]; toInk(tint, inks); }
}
- (void)saveDesign {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults]; NSArray *k = @[ @"typeBase", @"typeRatio", @"loremWords", @"loremParts", @"loremKind", @"tint" ]; int v[] = { root0, ratio, amount[0], amount[1], loremKind, tint[0] << 16 | tint[1] << 8 | tint[2] };
    for (int i = 0; i < 6; i++) if ([[d objectForKey:[k objectAtIndex:i]] intValue] != v[i] || ![d objectForKey:[k objectAtIndex:i]]) [d setObject:[NSNumber numberWithInt:v[i]] forKey:[k objectAtIndex:i]];
}
- (BOOL)takeTint:(NSString*)t loose:(BOOL)l {
    [self loadDesign]; if (![t length] || [t length] > 60 || !gInk) return NO; const char *c = [t UTF8String]; int rgb[3]; double k[4]; int r = c ? readTint(c, l, rgb, k) : 0; if (!r) return NO;
    for (int i = 0; i < 3; i++) tint[i] = rgb[i]; if (r == 2) for (int i = 0; i < 4; i++) inks[i] = (int)(k[i] + .5); else toInk(tint, inks); copied = -1; [self saveDesign]; return YES;
}
- (BOOL)seeTint {
    if (mode != HIDDEN && mode != CLIP && mode != WORK && !(mode == DESIGN && kit == 0)) return NO; if (![self designOn]) return NO;
    NSPasteboard *b = [NSPasteboard generalPasteboard]; if ([[b types] containsObject:@"org.nspasteboard.ConcealedType"]) return NO; if (![self takeTint:[b stringForType:@"public.utf8-plain-text"] loose:NO]) return NO;
    if (mode == DESIGN) { [self fillFace:[face bounds].size]; return YES; }
    kit = 0; pinned = NO; [self show:DESIGN]; [self performSelector:@selector(designLeave) withObject:nil afterDelay:6]; return YES;
}
- (void)designLeave {
    if (mode != DESIGN || pinned) return; NSPoint p = [NSEvent mouseLocation]; NSRect f = [face frame]; CGFloat x = p.x - area.size.width, y = p.y - area.size.height;
    if (x > f.origin.x - 10 && x < f.origin.x + f.size.width + 10 && y > f.origin.y - 10) { [self performSelector:@selector(designLeave) withObject:nil afterDelay:2]; return; }
    [self hide];
}
- (void)pin { pinned = YES; [panel makeKeyWindow]; }
- (void)openDesign { [self loadDesign]; copied = -1; typed = NO; if (kit == 0) [self takeTint:[[NSPasteboard generalPasteboard] stringForType:@"public.utf8-plain-text"] loose:NO]; [self show:DESIGN]; [self pin]; }
- (void)useTool:(int)t { kit = t; copied = -1; typed = NO; [self show:DESIGN]; [self pin]; }
- (void)again { [self pin]; [self saveDesign]; [self fillFace:[face bounds].size]; }
- (void)copy:(NSString*)t as:(int)k {
    if (![t length]) return; NSPasteboard *b = [NSPasteboard generalPasteboard]; [b clearContents]; [b setString:t forType:@"public.utf8-plain-text"]; clipCount = [b changeCount]; copied = k; [self again];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(uncopy) object:nil]; [self performSelector:@selector(uncopy) withObject:nil afterDelay:1.2];
}
- (void)uncopy { copied = -1; if (mode == DESIGN) [self fillFace:[face bounds].size]; }
- (NSString*)hex:(const int*)c { return [NSString stringWithFormat:@"#%02X%02X%02X", c[0], c[1], c[2]]; }
- (NSString*)tintAs:(int)k { return k == 0 ? [self hex:tint] : k == 1 ? [NSString stringWithFormat:@"rgb(%d, %d, %d)", tint[0], tint[1], tint[2]] : [NSString stringWithFormat:@"C%d M%d Y%d K%d", inks[0], inks[1], inks[2], inks[3]]; }
- (void)pick { [self hide]; [self performSelector:@selector(pickNow) withObject:nil afterDelay:.25]; }
- (void)pickNow {
    __unsafe_unretained Island *me = self; sampler = [NSClassFromString(@"NSColorSampler") new];
    [sampler showSamplerWithSelectionHandler:^(NSColor *c) {
        NSColor *q = [c colorUsingColorSpace:[NSColorSpace sRGBColorSpace]]; if (q) { double v[] = { [q redComponent], [q greenComponent], [q blueComponent] }; for (int i = 0; i < 3; i++) me->tint[i] = v[i] < 0 ? 0 : v[i] > 1 ? 255 : (int)(v[i] * 255 + .5); if (gInk) toInk(me->tint, me->inks); [me saveDesign]; }
        [me performSelector:@selector(picked) withObject:nil afterDelay:0];
    }];
}
- (void)picked { sampler = nil; kit = 0; copied = -1; [self show:DESIGN]; [self pin]; }
- (void)paletteFrom:(NSString*)p { [self loadDesign]; if (kindOf(p) != IMAGE) return; [self performSelectorInBackground:@selector(paletteWork:) withObject:p]; }
- (void)paletteWork:(NSString*)p { @autoreleasepool {
    void *i = upright(p, 120, 0, 0); NSMutableArray *l = [NSMutableArray new];
    if (i) {
        unsigned long w = CGImageGetWidth(i), h = CGImageGetHeight(i); unsigned char *b = calloc(w * h, 4); void *q = CGColorSpaceCreateWithName(kCGColorSpaceSRGB), *c = CGBitmapContextCreate(b, w, h, 8, w * 4, q, 1); if (c) { CGContextDrawImage(c, R(0, 0, w, h), i); CGContextRelease(c); }
        int o[5][3], n = c ? paletteOf(b, (long)(w * h), o) : 0; for (int k = 0; k < n; k++) [l addObject:[NSNumber numberWithInt:o[k][0] << 16 | o[k][1] << 8 | o[k][2]]]; CGColorSpaceRelease(q); free(b); CFRelease(i);
    }
    [self performSelectorOnMainThread:@selector(paletteDone:) withObject:l waitUntilDone:NO];
} }
- (void)paletteDone:(NSArray*)l {
    if (![l count]) { if (mode != DESIGN) [self say:T(@"Non riesco ad aprirla", @"Can’t open it") text:@"" icon:@"exclamationmark.triangle" seconds:2.5]; return; }
    if (BUSY(mode) && mode != DESIGN) return; palette = l; kit = 1; copied = -1; [self show:DESIGN]; [self pin];
}
- (void)shade:(int)k to:(int*)c { int v = [[palette objectAtIndex:k] intValue]; c[0] = v >> 16 & 255; c[1] = v >> 8 & 255; c[2] = v & 255; }
- (void)takeShade:(int)k { [self shade:k to:tint]; if (gInk) toInk(tint, inks); [self copy:[self hex:tint] as:k]; }
- (void)copyPalette { NSMutableArray *l = [NSMutableArray new]; for (int i = 0; i < (int)[palette count]; i++) { int c[3]; [self shade:i to:c]; [l addObject:[self hex:c]]; } [self copy:[l componentsJoinedByString:@"\n"] as:9]; }
- (NSString*)plain:(double)v local:(BOOL)l { NSString *t = [NSString stringWithFormat:@"%.2f", v]; while ([t hasSuffix:@"0"]) t = [t substringToIndex:[t length] - 1]; if ([t hasSuffix:@"."]) t = [t substringToIndex:[t length] - 1]; return l && gIt ? [t stringByReplacingOccurrencesOfString:@"." withString:@","] : t; }
- (NSString*)ratioName {
    NSArray *it = @[ @"Seconda maggiore", @"Terza minore", @"Terza maggiore", @"Quarta giusta", @"Quarta aumentata", @"Quinta giusta", @"Sezione aurea" ], *en = @[ @"Major second", @"Minor third", @"Major third", @"Perfect fourth", @"Augmented fourth", @"Perfect fifth", @"Golden ratio" ];
    NSString *n = [NSString stringWithFormat:@"%.3f", ratios[ratio]]; while ([n hasSuffix:@"0"]) n = [n substringToIndex:[n length] - 1]; if (gIt) n = [n stringByReplacingOccurrencesOfString:@"." withString:@","]; return [NSString stringWithFormat:@"%@ · %@", n, [gIt ? it : en objectAtIndex:ratio]];
}
- (NSString*)lorem {
    static NSString *first = @"Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.";
    NSArray *pool = [[[first lowercaseString] stringByReplacingOccurrencesOfString:@"," withString:@""] componentsSeparatedByString:@" "]; unsigned seed = 7; int n = amount[loremKind], words = 69, parts = 1; NSMutableArray *all = [NSMutableArray new]; [all addObject:first];
    while (loremKind ? parts < n : words < n) {
        NSMutableArray *p = [NSMutableArray new]; seed = seed * 1103515245 + 12345; int lines = 4 + (seed >> 16) % 3;
        for (int i = 0; i < lines; i++) {
            NSMutableArray *s = [NSMutableArray new]; seed = seed * 1103515245 + 12345; int len = 7 + (seed >> 16) % 8, mark = len > 9 ? 4 + (seed >> 20) % 3 : -1; NSString *last = @"";
            for (int j = 0; j < len; j++) { NSString *q; do { seed = seed * 1103515245 + 12345; q = [pool objectAtIndex:(seed >> 16) % [pool count]]; if ([q hasSuffix:@"."]) q = [q substringToIndex:[q length] - 1]; } while ([q isEqualToString:last]); last = q; if (!j) q = [[[q substringToIndex:1] uppercaseString] stringByAppendingString:[q substringFromIndex:1]]; if (j == mark) q = [q stringByAppendingString:@","]; [s addObject:q]; }
            words += len; [p addObject:[[s componentsJoinedByString:@" "] stringByAppendingString:@"."]];
        }
        [all addObject:[p componentsJoinedByString:@" "]]; parts++;
    }
    if (loremKind) return [all componentsJoinedByString:@"\n\n"];
    NSArray *w = [[all componentsJoinedByString:@" "] componentsSeparatedByString:@" "]; NSMutableArray *k = [NSMutableArray new]; for (int i = 0; i < n && i < (int)[w count]; i++) [k addObject:[w objectAtIndex:i]]; NSString *t = [k componentsJoinedByString:@" "];
    while ([t hasSuffix:@","] || [t hasSuffix:@"."]) t = [t substringToIndex:[t length] - 1]; return [t stringByAppendingString:@"."];
}
- (int*)dial { return kit == 2 ? &root0 : &amount[loremKind]; }
- (int)most { return kit == 3 && loremKind ? 20 : 999; }
- (void)turn:(int)d { int *v = [self dial], k = kit == 3 && !loremKind ? (*v + (d > 0) >= 10 ? 5 : 1) : 1, n = *v + d * k; if (k > 1) n = d > 0 ? (*v / k + 1) * k : (*v - 1) / k * k; *v = n < 1 ? 1 : n > [self most] ? [self most] : n; typed = NO; copied = -1; [self again]; }
- (void)designKey:(int)k letter:(unichar)c {
    if (k == 53) { [self hide]; return; } if (kit < 2) return; int *v = [self dial];
    if (k == 126 || c == '+') { [self turn:1]; return; } if (k == 125 || c == '-') { [self turn:-1]; return; }
    if (kit == 3 && (k == 36 || k == 76)) { [self copy:[self lorem] as:0]; return; }
    if (k == 51) { *v = *v >= 10 ? *v / 10 : 1; typed = *v > 1; } else if (c >= '0' && c <= '9') { int n = typed ? *v * 10 + c - '0' : c - '0'; if (n < 1 || n > [self most]) return; *v = n; typed = YES; } else return;
    copied = -1; [self again];
}
- (Chip*)line:(NSRect)r name:(NSString*)n act:(void(^)(void))a draw:(void(^)(NSSize))d { Chip *c = [[Chip alloc] initWithFrame:r]; c->title = n; c->act = a; c->draw = d; [c setAccessibilityLabel:n]; [c setToolTip:T(@"Clic per copiare", @"Click to copy")]; [face addSubview:c]; return c; }
- (Pearl*)pearl:(const int*)c x:(double)x y:(double)y size:(double)z at:(int)i act:(void(^)(void))a {
    Pearl *p = [[Pearl alloc] initWithFrame:R(x - z / 2, y - z / 2 - 3, z, z + 6)]; NSString *t = [self hex:c]; p->title = t; p->act = a; [p setAccessibilityLabel:t]; [p setToolTip:T(@"Clic per copiare", @"Click to copy")]; [p build:RGB(c[0], c[1], c[2], 1) at:i still:[self still]]; [face addSubview:p]; return p;
}
- (void)fillDesign:(NSSize)s {
    __unsafe_unretained Island *me = self; NSColor *w = [NSColor whiteColor]; NSArray *names = @[ T(@"Colore", @"Color"), @"Palette", T(@"Scala", @"Scale"), T(@"Testo", @"Text") ]; static const int wide[] = { 72, 72, 64, 64 }; CGFloat x = 20;
    for (int i = 0; i < 4; i++) { [self chip:[names objectAtIndex:i] x:x y:s.height - 46 w:wide[i] strong:NO act:^{ [me useTool:i]; }]; ((Chip*)[[face subviews] lastObject])->tint = i == kit; x += wide[i] + 6; }
    [self round:'x' label:T(@"Chiudi", @"Close") x:s.width - 48 y:s.height - 32 size:28 act:^{ [me goBack]; }];
    if (kit == 0) {
        BOOL can = NSClassFromString(@"NSColorSampler") != 0; [self pearl:tint x:92 y:can ? 110 : 88 size:can ? 92 : 116 at:0 act:^{ [me copy:[me tintAs:0] as:0]; }];
        if (can) [self round:'e' label:T(@"Prendi un colore dallo schermo", @"Pick a color from the screen") x:74 y:36 size:36 act:^{ [me pick]; }];
        for (int i = 0; i < 3; i++) { NSString *n = i == 0 ? @"HEX" : i == 1 ? @"RGB" : @"CMYK FOGRA39", *v = [self tintAs:i]; BOOL done = copied == i; [self line:R(172, s.height - 102 - i * 48, s.width - 192, 40) name:[NSString stringWithFormat:@"%@ %@", n, v] act:^{ [me copy:v as:i]; } draw:^(NSSize z) { text(n, font(10.5, .23), soft(), 16, z.height / 2, 0); fitted(done ? T(@"Copiato", @"Copied") : v, 13.5, 9.5, .3, done ? green() : w, z.width - 16, z.height / 2, z.width - (i == 2 ? 122 : 60)); }]; }
    } else if (kit == 1) {
        int n = (int)[palette count]; if (!n) return; double q = (s.width - 32) / 5, from = s.width / 2 - q * (n - 1) / 2.0;
        for (int i = 0; i < n; i++) { int c[3]; [self shade:i to:c]; [self pearl:c x:from + i * q y:s.height - 96 size:70 at:i act:^{ [me takeShade:i]; }]; }
        [self chip:copied == 9 ? T(@"Copiati", @"Copied") : T(@"Copia tutti", @"Copy all") x:s.width / 2 - 50 y:20 w:100 strong:YES act:^{ [me copyPalette]; }];
    } else {
        double m = s.height - 82; [self round:'-' label:T(@"Meno", @"Less") x:20 y:m size:28 act:^{ [me turn:-1]; }]; [self round:'+' label:T(@"Più", @"More") x:150 y:m size:28 act:^{ [me turn:1]; }];
        if (kit == 2) {
            [self chip:[self ratioName] x:s.width - 220 y:m - 14 w:200 strong:NO act:^{ me->ratio = (me->ratio + 1) % 7; me->copied = -1; [me again]; }]; [(NSView*)[[face subviews] lastObject] setToolTip:T(@"Clic per cambiare rapporto", @"Click to change ratio")]; static const int tall[] = { 54, 46, 40 }; double y = s.height - 110;
            for (int i = 0; i < 3; i++) {
                double v = stepOf(root0, ratio, 3 - i); y -= tall[i]; NSString *h = [NSString stringWithFormat:@"H%d", i + 1], *css = [[self plain:v local:NO] stringByAppendingString:@"px"], *see = [[self plain:v local:YES] stringByAppendingString:@" px"]; BOOL done = copied == i; double most = tall[i] - 16;
                [self line:R(20, y, s.width - 40, tall[i]) name:[NSString stringWithFormat:@"%@ %@", h, css] act:^{ [me copy:css as:i]; } draw:^(NSSize z) { text(h, font(12, .3), soft(), 20, z.height / 2, 0); text(T(@"Titolo", @"Heading"), font(v < 9 ? 9 : v > most ? most : v, .4), w, 56, z.height / 2, 0); text(done ? T(@"Copiato", @"Copied") : see, digits(14, .3), done ? green() : w, z.width - 20, z.height / 2, 2); }]; y -= 6;
            }
        } else {
            [self chip:T(@"Parole", @"Words") x:s.width - 186 y:m - 14 w:74 strong:NO act:^{ me->loremKind = 0; me->copied = -1; me->typed = NO; [me again]; }]; ((Chip*)[[face subviews] lastObject])->tint = !loremKind;
            [self chip:T(@"Paragrafi", @"Paragraphs") x:s.width - 106 y:m - 14 w:86 strong:NO act:^{ me->loremKind = 1; me->copied = -1; me->typed = NO; [me again]; }]; ((Chip*)[[face subviews] lastObject])->tint = loremKind;
            [self chip:copied == 0 ? T(@"Copiato", @"Copied") : T(@"Copia", @"Copy") x:s.width / 2 - 45 y:20 w:90 strong:YES act:^{ [me copy:[me lorem] as:0]; }];
        }
    }
}
- (void)drawDesign:(NSSize)s {
    NSColor *w = [NSColor whiteColor];
    if (kit == 1) {
        int n = (int)[palette count]; if (!n) { [symbol(@"photo.on.rectangle") drawInRect:R(s.width / 2 - 9, s.height / 2, 18, 18)]; text(T(@"Trascina qui una foto", @"Drag a photo here"), font(15, .3), w, s.width / 2, s.height / 2 - 20, 1); text(T(@"e ne prendo i 5 colori principali", @"to get its 5 main colors"), font(12, 0), soft(), s.width / 2, s.height / 2 - 42, 1); return; }
        double q = (s.width - 32) / 5, from = s.width / 2 - q * (n - 1) / 2.0; for (int i = 0; i < n; i++) { int c[3]; [self shade:i to:c]; text(copied == i ? T(@"Copiato", @"Copied") : [self hex:c], digits(11.5, .3), copied == i ? green() : w, from + i * q, s.height - 148, 1); }
    } else if (kit >= 2) {
        text(kit == 2 ? [NSString stringWithFormat:@"%d px", root0] : [NSString stringWithFormat:@"%d", amount[loremKind]], digits(17, .3), w, 99, s.height - 82, 1); if (kit == 2) return;
        NSMutableParagraphStyle *g = [NSMutableParagraphStyle new]; [g setLineBreakMode:0]; [[[self lorem] stringByReplacingOccurrencesOfString:@"\n\n" withString:@" "] drawInRect:R(24, 60, s.width - 48, 66) withAttributes:@{ @"NSFont": font(12.5, 0), @"NSColor": soft(), @"NSParagraphStyle": g }];
    }
}
