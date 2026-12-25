#if __OBJC_BOOL_IS_BOOL
typedef _Bool BOOL;
#else
typedef signed char BOOL;
#endif
#define YES __objc_yes
#define NO __objc_no
#define nil ((id)0)
typedef unsigned long NSUInteger; typedef long NSInteger; typedef double CGFloat; typedef unsigned short unichar;
typedef struct { CGFloat x, y; } NSPoint; typedef struct { CGFloat width, height; } NSSize;
typedef struct { NSPoint origin; NSSize size; } NSRect; typedef struct { NSUInteger location, length; } NSRange;
static inline NSRect R(CGFloat x, CGFloat y, CGFloat w, CGFloat h) { NSRect r = {{x,y},{w,h}}; return r; }
static inline NSSize S(CGFloat w, CGFloat h) { NSSize s = {w,h}; return s; }
#define NSNotFound 0x7fffffffffffffffL
@class NSString, NSArray, NSDictionary, NSData, NSURL, NSWindow, NSMenu, NSMenuItem, NSImage, NSColor, NSError;
__attribute__((objc_root_class)) @interface NSObject { Class isa; }
+ (instancetype)alloc; + (instancetype)new; - (instancetype)init; - (BOOL)respondsToSelector:(SEL)s; - (BOOL)isKindOfClass:(Class)c; + (Class)class;
- (void)setValue:(id)v forKey:(NSString*)k; - (id)valueForKey:(NSString*)k;
- (void)performSelector:(SEL)s withObject:(id)o afterDelay:(double)d; + (void)cancelPreviousPerformRequestsWithTarget:(id)t selector:(SEL)s object:(id)o;
- (void)performSelectorInBackground:(SEL)s withObject:(id)o;
- (void)performSelectorOnMainThread:(SEL)s withObject:(id)o waitUntilDone:(BOOL)w;
- (void)addObserver:(id)o forKeyPath:(NSString*)k options:(NSUInteger)n context:(void*)c; - (void)removeObserver:(id)o forKeyPath:(NSString*)k;
@end
@interface NSString : NSObject
+ (instancetype)stringWithFormat:(NSString*)f, ...; - (NSUInteger)length; - (BOOL)isEqualToString:(NSString*)s; - (BOOL)hasPrefix:(NSString*)s; - (BOOL)hasSuffix:(NSString*)s;
- (NSString*)stringByAppendingString:(NSString*)s; - (NSString*)stringByAppendingPathComponent:(NSString*)s; - (NSString*)stringByDeletingPathExtension; - (NSString*)pathExtension;
- (NSString*)lowercaseString; - (NSString*)uppercaseString; - (NSString*)substringToIndex:(NSUInteger)i; - (NSString*)substringFromIndex:(NSUInteger)i;
- (NSArray*)componentsSeparatedByString:(NSString*)s; - (NSString*)stringByReplacingOccurrencesOfString:(NSString*)a withString:(NSString*)b;
- (NSData*)dataUsingEncoding:(NSUInteger)e; - (NSRange)rangeOfString:(NSString*)s; - (NSRange)rangeOfCharacterFromSet:(id)s; - (NSString*)stringByTrimmingCharactersInSet:(id)s;
- (instancetype)initWithData:(NSData*)d encoding:(NSUInteger)e; - (NSRange)rangeOfComposedCharacterSequenceAtIndex:(NSUInteger)i; - (NSInteger)integerValue;
- (void)drawAtPoint:(NSPoint)p withAttributes:(NSDictionary*)a; - (NSSize)sizeWithAttributes:(NSDictionary*)a;
@end
@interface NSConstantString : NSString @end
@interface NSCharacterSet : NSObject + (id)characterSetWithCharactersInString:(NSString*)s; + (id)whitespaceAndNewlineCharacterSet; - (id)invertedSet; @end
@interface NSNumber : NSObject + (NSNumber*)numberWithBool:(BOOL)b; + (NSNumber*)numberWithInt:(int)i; + (NSNumber*)numberWithDouble:(double)d; - (int)intValue; - (BOOL)boolValue; @end
@interface NSArray : NSObject - (NSUInteger)count; - (id)objectAtIndex:(NSUInteger)i; - (id)firstObject; - (id)lastObject; + (instancetype)arrayWithObjects:(const id [])o count:(NSUInteger)n; - (NSString*)componentsJoinedByString:(NSString*)s; @end
@interface NSMutableArray : NSArray - (void)addObject:(id)o; - (void)removeObject:(id)o; @end
@interface NSDictionary : NSObject - (id)objectForKey:(id)k; + (instancetype)dictionaryWithObjects:(const id [])o forKeys:(const id [])k count:(NSUInteger)n; + (id)dictionaryWithContentsOfFile:(NSString*)p; - (BOOL)writeToFile:(NSString*)p atomically:(BOOL)a; @end
@interface NSData : NSObject - (NSUInteger)length; - (const void*)bytes; + (id)dataWithContentsOfFile:(NSString*)p; - (BOOL)writeToFile:(NSString*)p atomically:(BOOL)a; - (NSString*)base64EncodedStringWithOptions:(NSUInteger)o; - (instancetype)initWithBase64EncodedString:(NSString*)s options:(NSUInteger)o; @end
@interface NSMutableData : NSData - (void)appendBytes:(const void*)b length:(NSUInteger)n; - (void)appendData:(NSData*)d; @end
@interface NSURL : NSObject + (id)URLWithString:(NSString*)s; + (id)fileURLWithPath:(NSString*)p; - (NSString*)absoluteString; - (NSString*)scheme; - (NSString*)host; - (NSString*)path; - (NSURL*)URLByDeletingLastPathComponent; @end
@interface NSURLRequest : NSObject + (id)requestWithURL:(NSURL*)u; - (NSURL*)URL; @end
@interface NSURLResponse : NSObject - (NSURL*)URL; - (NSDictionary*)allHeaderFields; @end
@interface NSError : NSObject - (NSInteger)code; - (NSString*)localizedDescription; @end
@interface NSJSONSerialization : NSObject + (id)JSONObjectWithData:(NSData*)d options:(NSUInteger)o error:(NSError**)e; @end
@interface NSBundle : NSObject + (NSBundle*)mainBundle; + (NSBundle*)bundleForClass:(Class)c; - (NSString*)bundlePath; - (NSString*)resourcePath; - (NSString*)executablePath; - (id)objectForInfoDictionaryKey:(NSString*)k; @end
@interface NSLocale : NSObject + (NSArray*)preferredLanguages; @end
@interface NSUUID : NSObject + (id)UUID; - (NSString*)UUIDString; @end
@interface NSFileManager : NSObject
+ (NSFileManager*)defaultManager; - (BOOL)fileExistsAtPath:(NSString*)p; - (BOOL)createDirectoryAtPath:(NSString*)p withIntermediateDirectories:(BOOL)i attributes:(id)a error:(NSError**)e;
- (BOOL)removeItemAtPath:(NSString*)p error:(NSError**)e; - (BOOL)copyItemAtPath:(NSString*)a toPath:(NSString*)b error:(NSError**)e; - (BOOL)moveItemAtPath:(NSString*)a toPath:(NSString*)b error:(NSError**)e;
- (NSArray*)contentsOfDirectoryAtPath:(NSString*)p error:(NSError**)e; - (BOOL)trashItemAtURL:(NSURL*)u resultingItemURL:(NSURL**)r error:(NSError**)e;
@end
@interface NSFileHandle : NSObject + (id)fileHandleWithNullDevice; - (NSData*)readDataToEndOfFile; @end
@interface NSPipe : NSObject + (id)pipe; - (NSFileHandle*)fileHandleForReading; @end
@interface NSTask : NSObject - (void)setLaunchPath:(NSString*)p; - (void)setArguments:(NSArray*)a; - (void)setStandardOutput:(id)o; - (void)setStandardError:(id)o; - (void)launch; - (void)waitUntilExit; - (int)terminationStatus; @end
@interface NSDistributedNotificationCenter : NSObject + (id)defaultCenter; - (void)postNotificationName:(NSString*)n object:(NSString*)o; @end
@interface NSColor : NSObject + (NSColor*)colorWithSRGBRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a; + (NSColor*)whiteColor; + (NSColor*)clearColor; - (void*)CGColor; + (NSColor*)secondaryLabelColor; + (NSColor*)controlAccentColor; - (CGFloat)alphaComponent; - (void)setFill; - (void)setStroke; @end
@interface NSFont : NSObject - (id)fontDescriptor; + (id)fontWithDescriptor:(id)d size:(CGFloat)s; + (id)boldSystemFontOfSize:(CGFloat)s; + (id)systemFontOfSize:(CGFloat)s weight:(CGFloat)w; + (id)monospacedDigitSystemFontOfSize:(CGFloat)s weight:(CGFloat)w; @end
@interface NSImage : NSObject + (id)imageNamed:(NSString*)n; + (id)imageWithSystemSymbolName:(NSString*)n accessibilityDescription:(NSString*)d; - (instancetype)initWithData:(NSData*)d; - (instancetype)initWithSize:(NSSize)s; - (void)lockFocus; - (void)unlockFocus; - (void)setTemplate:(BOOL)b; - (NSArray*)representations; - (NSSize)size; - (void)drawInRect:(NSRect)r fromRect:(NSRect)f operation:(NSUInteger)o fraction:(CGFloat)a; @end
@interface NSBitmapImageRep : NSObject
- (instancetype)initWithBitmapDataPlanes:(unsigned char**)p pixelsWide:(NSInteger)w pixelsHigh:(NSInteger)h bitsPerSample:(NSInteger)b samplesPerPixel:(NSInteger)s hasAlpha:(BOOL)a isPlanar:(BOOL)i colorSpaceName:(NSString*)c bytesPerRow:(NSInteger)r bitsPerPixel:(NSInteger)x;
- (NSData*)representationUsingType:(NSUInteger)t properties:(NSDictionary*)p; - (NSColor*)colorAtX:(NSInteger)x y:(NSInteger)y; - (NSInteger)pixelsWide; - (NSInteger)pixelsHigh;
@end
@interface NSGraphicsContext : NSObject + (void)saveGraphicsState; + (void)restoreGraphicsState; + (void)setCurrentContext:(id)c; + (id)graphicsContextWithBitmapImageRep:(id)r; - (void)setImageInterpolation:(NSUInteger)i; - (void)flushGraphics; @end
@interface NSBezierPath : NSObject + (id)bezierPathWithRoundedRect:(NSRect)r xRadius:(CGFloat)x yRadius:(CGFloat)y; - (void)fill; - (void)stroke; - (void)setLineWidth:(CGFloat)w; - (void)addClip; + (id)bezierPath; - (void)moveToPoint:(NSPoint)p; - (void)lineToPoint:(NSPoint)p; - (void)closePath; @end
@interface NSAppearance : NSObject + (id)appearanceNamed:(NSString*)n; @end
@interface NSView : NSObject - (instancetype)initWithFrame:(NSRect)r; - (void)addSubview:(NSView*)v; - (void)setFrame:(NSRect)r; - (NSRect)bounds; - (BOOL)isFlipped; - (void)setHidden:(BOOL)b; - (void)setAutoresizingMask:(NSUInteger)m; - (void)setToolTip:(NSString*)s; - (void)setAccessibilityLabel:(NSString*)s; - (void)setAccessibilityElement:(BOOL)b; - (void)setAccessibilityRole:(NSString*)s; - (void)setWantsLayer:(BOOL)b; - (id)layer; - (void)setNeedsDisplay:(BOOL)b; - (void)setAlphaValue:(CGFloat)a; - (void)removeFromSuperview; - (NSArray*)subviews; - (void)addTrackingArea:(id)a; - (NSPoint)convertPoint:(NSPoint)p fromView:(NSView*)v; @end
@interface NSButton : NSView + (id)buttonWithImage:(NSImage*)i target:(id)t action:(SEL)a; - (void)setBordered:(BOOL)b; - (void)setImage:(NSImage*)i; - (void)setContentTintColor:(NSColor*)c; @end
@interface NSBox : NSView - (void)setBoxType:(NSUInteger)t; - (void)setFillColor:(NSColor*)c; - (void)setBorderWidth:(CGFloat)w; @end
@interface NSTitlebarAccessoryViewController : NSObject - (void)setView:(NSView*)v; - (void)setLayoutAttribute:(NSInteger)a; @end
@interface NSTextField : NSView - (void)setStringValue:(NSString*)s; - (NSString*)stringValue; @end
@interface NSWindow : NSObject
- (instancetype)initWithContentRect:(NSRect)r styleMask:(NSUInteger)m backing:(NSUInteger)b defer:(BOOL)d; - (void)setTitle:(NSString*)t; - (void)setReleasedWhenClosed:(BOOL)b;
- (void)setTitlebarAppearsTransparent:(BOOL)b; - (void)setBackgroundColor:(NSColor*)c; - (void)setAppearance:(id)a; - (void)setContentMinSize:(NSSize)s; - (void)setContentView:(id)v; - (void)center;
- (BOOL)setFrameAutosaveName:(NSString*)n; - (void)makeKeyAndOrderFront:(id)s; - (BOOL)makeFirstResponder:(id)r; - (void)setCollectionBehavior:(NSUInteger)b; - (void)close; - (void)setTabbingMode:(NSInteger)m; - (void)setDelegate:(id)d; - (void)setOpaque:(BOOL)b; - (void)setHasShadow:(BOOL)b; - (void)setLevel:(NSInteger)l; - (void)orderFrontRegardless; - (void)orderOut:(id)s; - (void)setFrame:(NSRect)r display:(BOOL)d; - (void)setHidesOnDeactivate:(BOOL)b; - (BOOL)isVisible; - (void)setBecomesKeyOnlyIfNeeded:(BOOL)b; - (id)contentView; - (void)addTitlebarAccessoryViewController:(id)c;
@end
@interface NSDockTile : NSObject - (void)setBadgeLabel:(NSString*)s; @end
@interface NSApplication : NSObject + (NSApplication*)sharedApplication; - (BOOL)setActivationPolicy:(NSInteger)p; - (void)setDelegate:(id)d; - (void)run; - (void)activateIgnoringOtherApps:(BOOL)b; - (void)setMainMenu:(NSMenu*)m; - (void)setWindowsMenu:(NSMenu*)m; - (NSDockTile*)dockTile; - (NSWindow*)keyWindow; @end
@interface NSMenu : NSObject - (instancetype)initWithTitle:(NSString*)t; - (NSMenuItem*)addItemWithTitle:(NSString*)t action:(SEL)a keyEquivalent:(NSString*)k; - (void)addItem:(NSMenuItem*)i; - (void)setDelegate:(id)d; @end
@interface NSMenuItem : NSObject + (id)separatorItem; - (void)setSubmenu:(NSMenu*)m; - (void)setKeyEquivalentModifierMask:(NSUInteger)m; - (void)setTarget:(id)t; - (void)setTag:(NSInteger)t; - (NSInteger)tag; - (void)setState:(NSInteger)s; - (void)setHidden:(BOOL)b; @end
@interface NSWorkspace : NSObject + (NSWorkspace*)sharedWorkspace; - (BOOL)accessibilityDisplayShouldReduceMotion; - (BOOL)openURL:(NSURL*)u; @end
@interface NSPasteboard : NSObject + (NSPasteboard*)generalPasteboard; - (NSString*)stringForType:(NSString*)t; - (NSInteger)clearContents; - (BOOL)setString:(NSString*)s forType:(NSString*)t; @end
@interface NSSavePanel : NSObject + (id)savePanel; - (void)setNameFieldStringValue:(NSString*)s; - (NSInteger)runModal; - (NSURL*)URL; @end
@interface NSOpenPanel : NSSavePanel + (id)openPanel; - (void)setAllowedFileTypes:(NSArray*)a; - (void)setAllowsMultipleSelection:(BOOL)b; - (void)setCanChooseDirectories:(BOOL)b; - (NSArray*)URLs; @end
@interface NSAlert : NSObject - (void)setMessageText:(NSString*)s; - (void)setInformativeText:(NSString*)s; - (id)addButtonWithTitle:(NSString*)s; - (void)setAccessoryView:(id)v; - (NSInteger)runModal; - (NSWindow*)window; @end
@interface WKPreferences : NSObject - (void)setElementFullscreenEnabled:(BOOL)b; @end
@interface WKUserScript : NSObject - (instancetype)initWithSource:(NSString*)s injectionTime:(NSInteger)t forMainFrameOnly:(BOOL)b; @end
@interface WKUserContentController : NSObject - (void)addScriptMessageHandler:(id)h name:(NSString*)n; - (void)addUserScript:(WKUserScript*)s; @end
@interface WKWebViewConfiguration : NSObject - (WKUserContentController*)userContentController; - (WKPreferences*)preferences; - (void)setApplicationNameForUserAgent:(NSString*)s; @end
@interface WKScriptMessage : NSObject - (NSString*)name; - (id)body; @end
@interface WKFrameInfo : NSObject - (BOOL)isMainFrame; - (NSURLRequest*)request; @end
@interface WKNavigationAction : NSObject - (NSInteger)navigationType; - (NSURLRequest*)request; - (WKFrameInfo*)targetFrame; - (NSUInteger)modifierFlags; - (BOOL)shouldPerformDownload; @end
@interface WKNavigationResponse : NSObject - (NSURLResponse*)response; - (BOOL)canShowMIMEType; - (BOOL)isForMainFrame; @end
@interface WKOpenPanelParameters : NSObject - (BOOL)allowsMultipleSelection; - (BOOL)allowsDirectories; @end
@interface WKWebView : NSView
- (instancetype)initWithFrame:(NSRect)r configuration:(WKWebViewConfiguration*)c; - (id)loadRequest:(NSURLRequest*)r; - (id)loadHTMLString:(NSString*)s baseURL:(NSURL*)u; - (id)loadFileURL:(NSURL*)u allowingReadAccessToURL:(NSURL*)d;
- (void)evaluateJavaScript:(NSString*)s completionHandler:(void(^)(id,NSError*))h; - (void)setNavigationDelegate:(id)d; - (void)setUIDelegate:(id)d; - (void)setAllowsBackForwardNavigationGestures:(BOOL)b; - (void)setAllowsMagnification:(BOOL)b;
- (id)goBack; - (id)goForward; - (id)reload; - (void)stopLoading; - (BOOL)canGoBack; - (BOOL)canGoForward; - (BOOL)isLoading; - (double)estimatedProgress; - (NSURL*)URL; - (NSString*)title; - (WKWebViewConfiguration*)configuration; - (void)setPageZoom:(CGFloat)z; - (NSWindow*)window;
@end
@interface NSPanel : NSWindow @end
@interface NSScreen : NSObject + (NSArray*)screens; - (NSRect)frame; - (NSRect)visibleFrame; @end
@interface NSEvent : NSObject + (NSPoint)mouseLocation; + (id)addGlobalMonitorForEventsMatchingMask:(unsigned long long)m handler:(void(^)(NSEvent*))h; - (NSPoint)locationInWindow; @end
@interface NSTrackingArea : NSObject - (instancetype)initWithRect:(NSRect)r options:(NSUInteger)o owner:(id)w userInfo:(id)u; @end
@interface NSValue : NSObject + (id)valueWithRect:(NSRect)r; + (id)valueWithPoint:(NSPoint)p; @end
@interface NSDate : NSObject + (double)timeIntervalSinceReferenceDate; @end
@interface NSTimer : NSObject + (id)timerWithTimeInterval:(double)t target:(id)o selector:(SEL)s userInfo:(id)u repeats:(BOOL)r; - (void)setTolerance:(double)t; - (void)invalidate; @end
@interface NSRunLoop : NSObject + (id)mainRunLoop; - (void)addTimer:(NSTimer*)t forMode:(NSString*)m; @end
@interface NSSound : NSObject + (id)soundNamed:(NSString*)n; - (BOOL)play; @end
@interface NSStatusBar : NSObject + (id)systemStatusBar; - (id)statusItemWithLength:(CGFloat)l; @end
@interface NSStatusItem : NSObject - (id)button; - (void)setMenu:(NSMenu*)m; @end
@interface NSStatusBarButton : NSButton - (void)setTitle:(NSString*)t; - (void)setFont:(id)f; - (void)setImagePosition:(NSUInteger)p; @end
@interface CALayer : NSObject - (void)setBounds:(NSRect)r; - (void)setPosition:(NSPoint)p; - (void)setCornerRadius:(CGFloat)r; - (void)setBackgroundColor:(void*)c; - (void)setBorderColor:(void*)c; - (void)setBorderWidth:(CGFloat)w; - (void)setZPosition:(CGFloat)z; - (void)setOpacity:(float)o; - (void)addSublayer:(CALayer*)l; - (void)addAnimation:(id)a forKey:(NSString*)k; - (void)removeAllAnimations; - (id)presentationLayer; - (void)setContentsScale:(CGFloat)s; @end
@interface CAAnimation : NSObject + (id)animationWithKeyPath:(NSString*)k; - (void)setDuration:(double)d; - (void)setFromValue:(id)v; - (void)setToValue:(id)v; - (void)setTimingFunction:(id)f; - (void)setBeginTime:(double)t; - (void)setFillMode:(NSString*)m; @end
@interface CABasicAnimation : CAAnimation @end
@interface CASpringAnimation : CABasicAnimation - (void)setMass:(CGFloat)m; - (void)setStiffness:(CGFloat)s; - (void)setDamping:(CGFloat)d; - (double)settlingDuration; @end
@interface CAMediaTimingFunction : NSObject + (id)functionWithName:(NSString*)n; @end
@interface CATransaction : NSObject + (void)begin; + (void)commit; + (void)setDisableActions:(BOOL)b; @end
@interface NSFontDescriptor : NSObject - (id)fontDescriptorWithDesign:(NSString*)d; @end
@interface NSUserDefaults : NSObject + (id)standardUserDefaults; - (BOOL)boolForKey:(NSString*)k; - (void)setBool:(BOOL)b forKey:(NSString*)k; @end
@interface NSMutableParagraphStyle : NSObject - (void)setAlignment:(NSInteger)a; - (void)setLineBreakMode:(NSUInteger)m; @end
@interface NSDraggingItem : NSObject - (instancetype)initWithPasteboardWriter:(id)w; - (void)setDraggingFrame:(NSRect)r contents:(id)c; @end
@interface NSPasteboard (Island) + (id)pasteboardWithName:(NSString*)n; - (NSInteger)changeCount; - (NSString*)availableTypeFromArray:(NSArray*)a; - (NSArray*)readObjectsForClasses:(NSArray*)c options:(NSDictionary*)o; @end
@interface NSObject (IslandDrag) - (NSPoint)draggingLocation; - (NSUInteger)draggingSourceOperationMask; - (id)draggingSource; - (NSPasteboard*)draggingPasteboard; @end
@interface NSArray (Island) + (id)arrayWithArray:(NSArray*)a; - (BOOL)containsObject:(id)o; @end
@interface NSMutableArray (Island) - (void)removeObjectsInArray:(NSArray*)a; - (void)addObjectsFromArray:(NSArray*)a; @end
@interface NSString (Island) - (NSString*)lastPathComponent; - (void)drawInRect:(NSRect)r withAttributes:(NSDictionary*)a; @end
@interface NSUserDefaults (Island) - (NSArray*)arrayForKey:(NSString*)k; - (void)setObject:(id)o forKey:(NSString*)k; @end
@interface NSImage (Island) - (void)drawInRect:(NSRect)r; @end
@interface NSURL (Island) - (NSString*)path; @end
@interface NSWorkspace (Island) - (NSImage*)iconForFile:(NSString*)p; @end
@interface NSView (Island) - (NSRect)frame; - (void)registerForDraggedTypes:(NSArray*)t; - (id)beginDraggingSessionWithItems:(NSArray*)i event:(NSEvent*)e source:(id)s; - (void)setToolTip:(NSString*)t; @end
@interface NSEvent (Island) - (NSString*)characters; - (unsigned short)keyCode; - (NSUInteger)modifierFlags; @end
@interface NSUserDefaults (Island2) - (NSInteger)integerForKey:(NSString*)k; @end
@interface NSImage (Island2) + (id)imageWithSystemSymbolName:(NSString*)n accessibilityDescription:(NSString*)d; - (NSSize)size; @end
@interface NSString (Island2) - (unichar)characterAtIndex:(NSUInteger)i; + (id)stringWithUTF8String:(const char*)s; @end
@interface NSWindow (Island) - (void)makeKeyWindow; @end
@interface NSArray (Island2) - (BOOL)isEqualToArray:(NSArray*)a; @end
@interface NSPasteboard (Island2) - (NSArray*)types; @end
@interface NSMenuItem (Island) - (void)setTitle:(NSString*)t; @end
@interface NSUserDefaults (Island3) - (id)objectForKey:(NSString*)k; @end
@interface NSObject (IslandApp) - (NSString*)bundleIdentifier; @end
@interface NSWorkspace (Island2) - (id)frontmostApplication; @end
@interface NSColor (Island) + (NSColor*)labelColor; @end
@interface NSWindow (Island2) - (void)setContentSize:(NSSize)s; @end
@interface NSButton (Island) + (instancetype)checkboxWithTitle:(NSString*)t target:(id)o action:(SEL)a; + (instancetype)buttonWithTitle:(NSString*)t target:(id)o action:(SEL)a; - (void)setState:(NSInteger)s; - (void)setFrame:(NSRect)r; - (void)setHidden:(BOOL)h; @end
@interface NSFileManager (Island) - (NSArray*)contentsOfDirectoryAtPath:(NSString*)p error:(id*)e; @end
@interface NSString (Island3) - (NSInteger)compare:(NSString*)s options:(NSUInteger)o; @end
@interface NSCharacterSet (Island) + (id)characterSetWithCharactersInString:(NSString*)s; @end
@interface NSTask (Island) - (void)setLaunchPath:(NSString*)p; - (void)setArguments:(NSArray*)a; - (void)launch; @end
extern Class NSClassFromString(NSString *n);
@interface NSObject (IslandMedia)
+ (id)URLAssetWithURL:(NSURL*)u options:(id)o; + (id)exportSessionWithAsset:(id)a presetName:(NSString*)p; - (void)setOutputURL:(NSURL*)u; - (void)setOutputFileType:(NSString*)t; - (void)exportAsynchronouslyWithCompletionHandler:(void(^)(void))h; - (float)progress; - (NSInteger)status; - (void)cancelExport;
- (id)nextObject; - (NSDictionary*)fileAttributes;
@end
@interface NSNumber (Island) - (double)doubleValue; @end
@interface NSURL (Island2) - (NSDictionary*)resourceValuesForKeys:(NSArray*)k error:(id*)e; @end
@interface NSPasteboard (Island3) - (NSData*)dataForType:(NSString*)t; @end
@interface NSString (Island4) - (NSString*)stringByDeletingLastPathComponent; @end
@interface NSTask (Island2) - (BOOL)isRunning; - (void)terminate; - (void)setCurrentDirectoryPath:(NSString*)p; - (void)setStandardInput:(id)i; @end
@interface NSFileHandle (Island) + (id)fileHandleWithNullDevice; @end
@interface NSFileManager (Island2) - (id)enumeratorAtPath:(NSString*)p; - (NSDictionary*)attributesOfItemAtPath:(NSString*)p error:(id*)e; - (BOOL)copyItemAtPath:(NSString*)a toPath:(NSString*)b error:(id*)e; - (BOOL)isWritableFileAtPath:(NSString*)p; - (BOOL)fileExistsAtPath:(NSString*)p isDirectory:(BOOL*)d; @end
@interface NSColorSpace : NSObject + (id)sRGBColorSpace; - (NSInteger)colorSpaceModel; @end
@interface NSBitmapImageRep (Island) + (id)imageRepWithData:(NSData*)d; - (NSInteger)pixelsWide; - (NSInteger)pixelsHigh; - (BOOL)hasAlpha; - (NSColorSpace*)colorSpace; - (NSBitmapImageRep*)bitmapImageRepByRetaggingWithColorSpace:(NSColorSpace*)s; - (BOOL)drawInRect:(NSRect)r; - (NSData*)representationUsingType:(NSUInteger)t properties:(NSDictionary*)p;
- (instancetype)initWithBitmapDataPlanes:(unsigned char**)b pixelsWide:(NSInteger)w pixelsHigh:(NSInteger)h bitsPerSample:(NSInteger)s samplesPerPixel:(NSInteger)n hasAlpha:(BOOL)a isPlanar:(BOOL)p colorSpaceName:(NSString*)c bytesPerRow:(NSInteger)r bitsPerPixel:(NSInteger)x; @end
@interface NSGraphicsContext (Island) + (id)graphicsContextWithBitmapImageRep:(id)r; + (void)setCurrentContext:(id)c; + (void)saveGraphicsState; + (void)restoreGraphicsState; - (void)flushGraphics; @end
@interface NSMutableDictionary : NSDictionary - (void)setObject:(id)o forKey:(id)k; - (NSArray*)allKeys; - (NSArray*)allValues; @end
@interface NSBundle (Island) + (id)bundleWithPath:(NSString*)p; - (BOOL)load; @end
@interface NSProcessInfo : NSObject + (id)processInfo; - (id)beginActivityWithOptions:(unsigned long long)o reason:(NSString*)r; @end
@interface NSBezierPath (Island) + (id)bezierPath; - (void)moveToPoint:(NSPoint)p; - (void)lineToPoint:(NSPoint)p; - (void)closePath; - (void)setLineJoinStyle:(NSUInteger)j; - (void)setLineWidth:(CGFloat)w; @end
@interface NSImage (Island3) - (instancetype)initWithCGImage:(void*)i size:(NSSize)s; @end
@interface NSEvent (Island2) - (NSInteger)clickCount; @end
@interface NSDateFormatter : NSObject - (void)setDateFormat:(NSString*)f; - (NSString*)stringFromDate:(id)d; @end
@interface NSDate (Island) + (id)date; @end
@interface NSBezierPath (Island2) - (void)setLineCapStyle:(NSUInteger)c; @end
@interface NSWindow (Island3) - (BOOL)isVisible; @end
@interface NSApplication (Island) - (void)terminate:(id)s; @end
extern void exit(int c) __attribute__((noreturn));
@interface NSUserDefaults (Island4) - (NSDictionary*)persistentDomainForName:(NSString*)n; - (void)setPersistentDomain:(NSDictionary*)d forName:(NSString*)n; - (void)removePersistentDomainForName:(NSString*)n; - (BOOL)synchronize; @end
@interface NSObject (IslandCopy) - (id)mutableCopy; @end
@interface NSFileManager (Island3) - (NSArray*)mountedVolumeURLsIncludingResourceValuesForKeys:(NSArray*)k options:(NSUInteger)o; @end
@interface NSObject (IslandSea) - (void)addObserver:(id)o selector:(SEL)s name:(NSString*)n object:(id)x; - (NSDictionary*)userInfo; - (id)notificationCenter; - (BOOL)unmountAndEjectDeviceAtURL:(NSURL*)u error:(id*)e; + (id)appearanceNamed:(NSString*)n; - (void)setAppearance:(id)a; - (void)setScrollable:(BOOL)b; - (void)setSendsActionOnEndEditing:(BOOL)b; - (void)setUsesSingleLineMode:(BOOL)b; - (void)selectAll:(id)s; - (void)cut:(id)s; - (void)copy:(id)s; - (void)paste:(id)s; @end
@interface NSWindow (Island4) - (id)firstResponder; - (BOOL)makeFirstResponder:(id)r; @end
@interface NSTextField (Island) - (void)setFont:(id)f; - (void)setTextColor:(NSColor*)c; - (void)setBordered:(BOOL)b; - (void)setBezeled:(BOOL)b; - (void)setDrawsBackground:(BOOL)b; - (void)setFocusRingType:(NSUInteger)t; - (void)setPlaceholderString:(NSString*)s; - (void)setTarget:(id)t; - (void)setAction:(SEL)a; - (id)cell; @end
@interface CAGradientLayer : CALayer - (void)setColors:(NSArray*)c; - (void)setType:(NSString*)t; - (void)setStartPoint:(NSPoint)p; - (void)setEndPoint:(NSPoint)p; - (void)setLocations:(NSArray*)l; @end
@interface CALayer (Island) + (id)layer; - (void)addSublayer:(CALayer*)l; - (void)setMasksToBounds:(BOOL)b; - (void)setContents:(id)c; - (void)setPosition:(NSPoint)p; - (void)setBounds:(NSRect)r; - (void)setFrame:(NSRect)r; - (void)setOpacity:(float)o; - (void)addAnimation:(id)a forKey:(NSString*)k; - (void)setCornerRadius:(CGFloat)r; @end
@interface NSObject (IslandLayers) + (id)animationWithKeyPath:(NSString*)k; + (id)functionWithName:(NSString*)n; - (void)setValue:(id)v forKeyPath:(NSString*)k; - (void)setValue:(id)v forKey:(NSString*)k; - (id)valueForKey:(NSString*)k; - (void)setFromValue:(id)v; - (void)setToValue:(id)v; - (void)setDuration:(double)d; - (void)setAutoreverses:(BOOL)b; - (void)setRepeatCount:(float)n; - (void)setTimeOffset:(double)t; - (void)setTimingFunction:(id)f; - (void)setFillMode:(NSString*)m; - (void)setRemovedOnCompletion:(BOOL)b; + (id)filterWithName:(NSString*)n; - (void)setDefaults; @end
@interface NSView (Island3) - (void)setLayer:(CALayer*)l; - (void)setWantsLayer:(BOOL)b; @end
@interface NSBitmapImageRep (Island2) - (instancetype)initWithCIImage:(id)i; - (NSColor*)colorAtX:(NSInteger)x y:(NSInteger)y; @end
@interface NSColor (Island2) - (NSColor*)colorUsingColorSpace:(id)s; - (CGFloat)redComponent; @end
@interface NSString (Island5) - (NSData*)dataUsingEncoding:(NSUInteger)e; @end
@interface NSData (Island) - (NSUInteger)length; @end
@interface NSObject (IslandPipe) - (NSData*)readDataToEndOfFile; @end
@interface NSURL (Island3) - (NSString*)host; - (NSString*)scheme; @end
@interface NSImage (Island4) - (instancetype)initWithContentsOfFile:(NSString*)p; @end
@interface NSMutableString : NSString - (void)appendString:(NSString*)s; - (void)appendFormat:(NSString*)f, ...; @end
@interface NSString (Island6) - (const char*)UTF8String; @end
@interface NSData (Island2) - (const void*)bytes; @end
extern NSString *NSTemporaryDirectory(void);
@interface NSView (Island4) - (NSView*)hitTest:(NSPoint)p; @end
@interface NSWindow (Island5) - (void)setAlphaValue:(CGFloat)a; @end
@interface NSView (Island5) - (void)display; @end
@interface NSPopUpButton : NSButton - (instancetype)initWithFrame:(NSRect)r pullsDown:(BOOL)p; - (void)addItemWithTitle:(NSString*)t; - (void)selectItemAtIndex:(NSInteger)i; - (NSInteger)indexOfSelectedItem; - (NSInteger)numberOfItems; - (void)setTarget:(id)t; - (void)setAction:(SEL)a; @end
@interface NSSegmentedControl : NSView + (instancetype)segmentedControlWithLabels:(NSArray*)l trackingMode:(NSUInteger)m target:(id)t action:(SEL)a; - (void)setSelectedSegment:(NSInteger)i; - (NSInteger)selectedSegment; - (void)setWidth:(CGFloat)w forSegment:(NSInteger)i; @end
@interface NSEvent (Island3) - (NSString*)charactersIgnoringModifiers; @end
@interface NSObject (IslandPrefs) - (void)setEnabled:(BOOL)b; - (NSInteger)tag; - (void)setTag:(NSInteger)t; - (void)setCanChooseDirectories:(BOOL)b; - (void)setCanChooseFiles:(BOOL)b; - (void)setCanCreateDirectories:(BOOL)b; @end
@interface NSWindow (Island6) - (void)resignKeyWindow; @end
@interface NSString (Island7) - (NSString*)uppercaseString; @end
@interface NSButton (Island2) - (void)setTitle:(NSString*)t; @end
@interface NSSlider : NSView - (void)setMinValue:(double)v; - (void)setMaxValue:(double)v; - (void)setDoubleValue:(double)v; - (double)doubleValue; - (void)setNumberOfTickMarks:(NSInteger)n; - (void)setAllowsTickMarkValuesOnly:(BOOL)b; - (void)setContinuous:(BOOL)b; - (void)setTarget:(id)t; - (void)setAction:(SEL)a; @end
@interface NSWindow (Island7) - (void)setFrameTopLeftPoint:(NSPoint)p; - (NSRect)frame; @end
@interface NSView (Island6) - (id)window; @end
@interface NSEvent (Island4) + (NSUInteger)pressedMouseButtons; @end
@interface NSObject (IslandActive) - (void)deactivate; - (BOOL)isActive; @end
@interface NSWindow (Island8) - (CGFloat)alphaValue; - (BOOL)isKeyWindow; - (void)close; @end
@interface NSObject (IslandApps) - (int)processIdentifier; - (NSString*)localizedName; - (NSImage*)icon; - (BOOL)isTerminated; - (BOOL)forceTerminate; - (NSInteger)activationPolicy; @end
@interface NSWorkspace (Island3) - (NSArray*)runningApplications; @end
@interface NSMutableDictionary (Island) - (void)removeObjectForKey:(id)k; @end
extern unsigned char *CC_SHA256(const void *d, unsigned n, unsigned char *o);
@interface NSData (Island3) + (id)dataWithContentsOfURL:(NSURL*)u options:(NSUInteger)o error:(id*)e; @end
@interface NSObject (IslandKind) - (BOOL)isKindOfClass:(Class)c; @end
@interface NSObject (IslandLoad) + (id)ephemeralSessionConfiguration; + (id)sessionWithConfiguration:(id)c; - (id)dataTaskWithURL:(NSURL*)u completionHandler:(void(^)(NSData*, NSURLResponse*, NSError*))h; - (void)resume; - (void)cancel; - (long long)countOfBytesReceived; - (long long)countOfBytesExpectedToReceive; - (void)finishTasksAndInvalidate; @end
extern void *dispatch_semaphore_create(long v); extern long dispatch_semaphore_signal(void *s); extern long dispatch_semaphore_wait(void *s, unsigned long long t); extern unsigned long long dispatch_time(unsigned long long w, long long d);
@interface CALayer (IslandReef) - (CALayer*)superlayer; - (void)setContentsGravity:(NSString*)g; @end
@interface NSImage (IslandReef) - (id)layerContentsForContentsScale:(CGFloat)s; @end
@interface NSDictionary (IslandKeep) - (NSArray*)allKeys; @end
@interface NSObject (IslandDesign) - (void)showSamplerWithSelectionHandler:(void(^)(NSColor*))h; @end
@interface NSColor (IslandDesign) - (CGFloat)greenComponent; - (CGFloat)blueComponent; @end
@interface NSString (IslandDesign) - (NSString*)uppercaseString; @end
extern const id kCGColorSpaceSRGB; extern void *CGColorSpaceCreateWithName(id n); extern void CGColorSpaceRelease(void *s); extern void *CGBitmapContextCreate(void *d, unsigned long w, unsigned long h, unsigned long bits, unsigned long row, void *s, unsigned info); extern void CGContextDrawImage(void *c, NSRect r, void *i); extern void CGContextRelease(void *c);
extern void free(void *p);
@interface CALayer (IslandVeil) - (void)setMask:(CALayer*)m; @end
