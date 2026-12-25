extern int usleep(unsigned u);
typedef enum { OTHER, IMAGE, VIDEO, AUDIO, DOCUMENT, WORDS } Kind;
static Kind kindOf(NSString *p) {
    BOOL dir = NO; [FM fileExistsAtPath:p isDirectory:&dir]; NSString *e = [[p pathExtension] lowercaseString]; if (dir || ![e length]) return OTHER;
    if ([@[ @"jpg", @"jpeg", @"png", @"heic", @"heif", @"tif", @"tiff", @"gif", @"bmp", @"webp", @"psd" ] containsObject:e]) return IMAGE;
    if ([@[ @"mov", @"mp4", @"m4v" ] containsObject:e]) return VIDEO;
    if ([@[ @"mp3", @"m4a", @"wav", @"aif", @"aiff", @"caf", @"aac", @"flac" ] containsObject:e]) return AUDIO;
    if ([@[ @"doc", @"docx", @"rtf", @"odt", @"txt", @"html", @"htm" ] containsObject:e]) return DOCUMENT;
    return OTHER;
}
static Kind kindOfAll(NSArray *l) {
    if (![l count]) return OTHER;
    Kind k = kindOf([l firstObject]); for (NSUInteger i = 1; i < [l count]; i++) if (kindOf([l objectAtIndex:i]) != k) return OTHER;
    return k;
}
static NSArray *formatsFor(Kind k) {
    return k == IMAGE ? @[ @"JPG", @"PNG", @"PDF" ] : k == VIDEO ? @[ @"MP4", @"M4A" ] : k == AUDIO ? @[ @"M4A", @"WAV" ] : k == DOCUMENT ? @[ @"DOCX", @"RTF", @"TXT" ] : @[];
}
static double fileSize(NSString *p) { return [[[FM attributesOfItemAtPath:p error:0] objectForKey:@"NSFileSize"] doubleValue]; }
static double treeSize(NSString *p) {
    BOOL dir = NO; [FM fileExistsAtPath:p isDirectory:&dir]; if (!dir) return fileSize(p);
    double t = 0; id e = [FM enumeratorAtPath:p]; while ([e nextObject]) { @autoreleasepool { NSDictionary *a = [e fileAttributes]; if ([[a objectForKey:@"NSFileType"] isEqualToString:@"NSFileTypeRegular"]) t += [[a objectForKey:@"NSFileSize"] doubleValue]; } }
    return t;
}
static double writtenSize(NSString *p) {
    NSDictionary *d = [[NSURL fileURLWithPath:p] resourceValuesForKeys:@[ @"NSURLFileSizeKey", @"NSURLFileAllocatedSizeKey" ] error:0];
    double a = [[d objectForKey:@"NSURLFileSizeKey"] doubleValue]; id n = [d objectForKey:@"NSURLFileAllocatedSizeKey"]; double b = n ? [n doubleValue] : a; return a < b ? a : b;
}
static NSString *ownFolder(void) { NSString *d = [NSHomeDirectory() stringByAppendingPathComponent:@"Pictures/Lost Island"]; [FM createDirectoryAtPath:d withIntermediateDirectories:YES attributes:nil error:0]; return d; }
static NSString *freePath(NSString *dir, NSString *name, NSString *ext) {
    NSString *p = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@", name, ext]];
    for (int i = 2; [FM fileExistsAtPath:p]; i++) p = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@ %d.%@", name, i, ext]];
    return p;
}
static NSString *outputFor(NSString *src, NSString *tail, NSString *ext) {
    NSString *d = [src stringByDeletingLastPathComponent]; if (![FM isWritableFileAtPath:d]) d = ownFolder();
    return freePath(d, [[[src lastPathComponent] stringByDeletingPathExtension] stringByAppendingString:tail], ext);
}
static BOOL flatten(NSString *src, NSString *out, double q) {
    NSData *d = [NSData dataWithContentsOfFile:src]; NSBitmapImageRep *r = d ? [NSBitmapImageRep imageRepWithData:d] : nil; if (!r) return NO;
    NSInteger w = [r pixelsWide], h = [r pixelsHigh];
    NSBitmapImageRep *c = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:0 pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:3 hasAlpha:NO isPlanar:NO colorSpaceName:@"NSCalibratedRGBColorSpace" bytesPerRow:w * 4 bitsPerPixel:32]; if (!c) return NO;
    NSColorSpace *s = [r colorSpace]; if (!s || [s colorSpaceModel] != 1) s = [NSColorSpace sRGBColorSpace];
    NSBitmapImageRep *t = [c bitmapImageRepByRetaggingWithColorSpace:s]; if (t) c = t;
    NSGraphicsContext *g = [NSGraphicsContext graphicsContextWithBitmapImageRep:c]; if (!g) return NO;
    [NSGraphicsContext saveGraphicsState]; [NSGraphicsContext setCurrentContext:g]; [[NSColor whiteColor] setFill]; NSRectFillUsingOperation(R(0, 0, w, h), 1); [r drawInRect:R(0, 0, w, h)]; [g flushGraphics]; [NSGraphicsContext restoreGraphicsState];
    return [[c representationUsingType:3 properties:@{ @"NSImageCompressionFactor": [NSNumber numberWithDouble:q] }] writeToFile:out atomically:YES];
}
static BOOL hasAlpha(NSString *p) {
    if (![@[ @"png", @"tif", @"tiff", @"webp", @"gif", @"psd" ] containsObject:[[p pathExtension] lowercaseString]]) return NO;
    NSData *d = [NSData dataWithContentsOfFile:p]; NSBitmapImageRep *r = d ? [NSBitmapImageRep imageRepWithData:d] : nil; return [r hasAlpha];
}
