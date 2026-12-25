static NSImage *qrImage(NSString *t, CGFloat side) {
    [[NSBundle bundleWithPath:@"/System/Library/Frameworks/CoreImage.framework"] load]; NSData *d = [t dataUsingEncoding:4]; id f = [NSClassFromString(@"CIFilter") filterWithName:@"CIQRCodeGenerator"]; if (!f || ![d length]) return nil;
    [f setValue:d forKey:@"inputMessage"]; [f setValue:[d length] > 300 ? @"L" : @"M" forKey:@"inputCorrectionLevel"]; id o = [f valueForKey:@"outputImage"]; NSBitmapImageRep *r = o ? [[NSBitmapImageRep alloc] initWithCIImage:o] : nil; NSInteger n = [r pixelsWide]; if (n < 21) return nil;
    NSImage *i = [[NSImage alloc] initWithSize:S(side, side)]; [i lockFocus]; [[NSColor whiteColor] setFill]; NSRectFillUsingOperation(R(0, 0, side, side), 1); [RGB(0, 0, 0, 1) setFill]; CGFloat k = side / n;
    for (NSInteger y = 0; y < n; y++) for (NSInteger x = 0; x < n; ) { NSInteger e = x; while (e < n && [[[r colorAtX:e y:y] colorUsingColorSpace:[NSColorSpace sRGBColorSpace]] redComponent] < .5) e++; if (e > x) { NSRectFillUsingOperation(R(x * k, side - (y + 1) * k, (e - x) * k, k + .15), 2); x = e; } else x++; }
    [i unlockFocus]; return i;
}
static NSString *output(NSString *tool, NSArray *a) {
    NSTask *t = [NSTask new]; [t setLaunchPath:tool]; [t setArguments:a]; id p = [NSPipe pipe]; [t setStandardOutput:p]; [t setStandardError:[NSFileHandle fileHandleWithNullDevice]]; [t launch]; NSData *d = [[p fileHandleForReading] readDataToEndOfFile]; [t waitUntilExit]; NSString *s = [[NSString alloc] initWithData:d encoding:4]; return s ? s : @"";
}
static NSString *wifiName(void) {
    NSArray *l = @[ @"en0", @"en1" ]; for (int i = 0; i < 2; i++) { NSString *s = output(@"/usr/sbin/networksetup", @[ @"-getairportnetwork", [l objectAtIndex:i] ]); NSRange r = [s rangeOfString:@"Network: "]; if (r.location == NSNotFound) continue; s = [[s substringFromIndex:r.location + r.length] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; if ([s length]) return s; }
    return nil;
}
static NSString *guarded(NSString *t) { NSArray *l = @[ @"\\", @";", @",", @":", @"\"" ]; for (int i = 0; i < 5; i++) { NSString *c = [l objectAtIndex:i]; t = [t stringByReplacingOccurrencesOfString:c withString:[@"\\" stringByAppendingString:c]]; } return t; }
static BOOL isLink(NSString *t) { NSString *s = [[NSURL URLWithString:t] scheme]; return [t rangeOfCharacterFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].location == NSNotFound && ([s isEqualToString:@"http"] || [s isEqualToString:@"https"]); }
