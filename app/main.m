// T7Patch for Mac: asks for the settings and starts Black Ops III with the library loaded.
// The game's own files stay untouched, so launching it from Steam still starts the stock game.
#import <Cocoa/Cocoa.h>
#import <CommonCrypto/CommonDigest.h>
#import <sys/xattr.h>

// the only executable the game addresses of the library are valid for
static NSString *const kGameSHA1 = @"5e42371b6a16f2b11e637f48e38554625570aa9f";
static NSString *const kFilesURL = @"https://github.com/danielknng/BO3MacFix/releases/download/1.2-beta3-t7.2/BO3MacFix-1.2-beta3.tar.gz";
static NSString *const kFilesSHA256 = @"aa954df5a912e8c0131a4178c0983e9d65313487fcc9092ea49a78bf6aa2b14c";
static NSString *const kGameExecutable = @"CoDBlkOps3_Exe";
static NSString *const kGameFolder = @"steamapps/common/Call of Duty Black Ops III";

static NSString *hex(const unsigned char *bytes, size_t length) {
    NSMutableString *string = [NSMutableString string];
    for (size_t i = 0; i < length; i++)
        [string appendFormat:@"%02x", bytes[i]];
    return string;
}

static NSString *sha1(NSData *data) {
    unsigned char digest[CC_SHA1_DIGEST_LENGTH];
    CC_SHA1(data.bytes, (CC_LONG)data.length, digest);
    return hex(digest, sizeof(digest));
}

static NSString *sha256(NSData *data) {
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    return hex(digest, sizeof(digest));
}

// Every Steam library is listed with a "path" line in libraryfolders.vdf, external disks included.
static NSString *findGameFolder(void) {
    NSString *steam = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Steam"];
    NSString *list = [NSString stringWithContentsOfFile:[steam stringByAppendingPathComponent:@"steamapps/libraryfolders.vdf"]
                                               encoding:NSUTF8StringEncoding error:nil];
    NSMutableArray<NSString *> *libraries = [NSMutableArray arrayWithObject:steam];
    for (NSString *line in [list componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *quoted = [line componentsSeparatedByString:@"\""];
        if (quoted.count >= 4 && [quoted[1] isEqualToString:@"path"])
            [libraries addObject:quoted[3]];
    }
    for (NSString *library in libraries) {
        NSString *game = [library stringByAppendingPathComponent:kGameFolder];
        NSString *executable = [game stringByAppendingPathComponent:@"CoDBlkOps3.app/Contents/MacOS/CoDBlkOps3_Exe"];
        if ([NSFileManager.defaultManager fileExistsAtPath:executable])
            return game;
    }
    return nil;
}

static BOOL isGameRunning(void) {
    for (NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications)
        if ([app.executableURL.lastPathComponent isEqualToString:kGameExecutable])
            return YES;
    return NO;
}

// written last, so that an interrupted installation is repeated
static NSString *installMarker(NSString *game) {
    return [game stringByAppendingPathComponent:@"BO3MacFix/t7patch-files.sha256"];
}

static BOOL hasGameFiles(NSString *game) {
    NSString *installed = [NSString stringWithContentsOfFile:installMarker(game) encoding:NSUTF8StringEncoding error:nil];
    return [installed isEqualToString:kFilesSHA256];
}

static BOOL run(NSString *tool, NSArray<NSString *> *arguments) {
    NSTask *task = [NSTask launchedTaskWithExecutableURL:[NSURL fileURLWithPath:tool] arguments:arguments
                                                   error:nil terminationHandler:nil];
    [task waitUntilExit];
    return task != nil && task.terminationStatus == 0;
}

// Returns why the downloaded archive could not be installed, nil once it is.
static NSString *installGameFiles(NSURL *archive, NSString *game) {
    NSData *data = [NSData dataWithContentsOfURL:archive options:NSDataReadingMappedIfSafe error:nil];
    if (data == nil || ![sha256(data) isEqualToString:kFilesSHA256])
        return @"The downloaded game files are damaged. Try again.";

    NSString *unpacked = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    [NSFileManager.defaultManager createDirectoryAtPath:unpacked withIntermediateDirectories:YES attributes:nil error:nil];
    BOOL copied = run(@"/usr/bin/tar", @[@"-xzf", archive.path, @"-C", unpacked])
        && run(@"/usr/bin/ditto", @[[unpacked stringByAppendingPathComponent:@"BO3MacFix"],
                                    [game stringByAppendingPathComponent:@"BO3MacFix"]])
        && [kFilesSHA256 writeToFile:installMarker(game) atomically:YES encoding:NSUTF8StringEncoding error:nil];
    [NSFileManager.defaultManager removeItemAtPath:unpacked error:nil];
    return copied ? nil : @"The game files could not be copied into the game folder.";
}

// The library is copied out of the app, because macOS may refuse to load a downloaded one.
static NSString *copyLibrary(NSString *game) {
    NSString *source = [NSBundle.mainBundle pathForResource:@"BO3MacFix" ofType:@"dylib"];
    NSString *folder = [game stringByAppendingPathComponent:@"BO3MacFix"];
    NSString *target = [folder stringByAppendingPathComponent:@"T7Patch.dylib"];
    [NSFileManager.defaultManager removeItemAtPath:target error:nil];
    if (source == nil || ![NSFileManager.defaultManager copyItemAtPath:source toPath:target error:nil])
        return nil;
    removexattr(target.fileSystemRepresentation, "com.apple.quarantine", 0);
    return target;
}

@interface AppDelegate : NSObject <NSApplicationDelegate>
@end

@implementation AppDelegate {
    NSWindow *_window;
    NSSecureTextField *_password;
    NSTextField *_name;
    NSButton *_friendsOnly;
    NSButton *_play;
    NSTextField *_status;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    NSUserDefaults *settings = NSUserDefaults.standardUserDefaults;
    _password = [NSSecureTextField new];
    _password.stringValue = [settings stringForKey:@"password"] ?: @"";
    _password.placeholderString = @"none";
    _name = [NSTextField new];
    _name.stringValue = [settings stringForKey:@"name"] ?: @"";
    _name.placeholderString = @"your Steam name";
    _friendsOnly = [NSButton checkboxWithTitle:@"Friends only" target:nil action:nil];
    _friendsOnly.state = [settings boolForKey:@"friendsOnly"] ? NSControlStateValueOn : NSControlStateValueOff;
    _play = [NSButton buttonWithTitle:@"Play" target:self action:@selector(play:)];
    _play.keyEquivalent = @"\r";
    _status = [NSTextField wrappingLabelWithString:@"Start Steam first. Everyone in a lobby needs the same password."];

    NSStackView *stack = [NSStackView stackViewWithViews:@[
        [NSTextField labelWithString:@"Network password"], _password,
        [NSTextField labelWithString:@"Player name"], _name,
        _friendsOnly, _play, _status,
    ]];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.edgeInsets = NSEdgeInsetsMake(20, 20, 20, 20);
    for (NSView *view in @[_password, _name, _status])
        [view.widthAnchor constraintEqualToConstant:280].active = YES;

    _window = [[NSWindow alloc] initWithContentRect:NSZeroRect
                                          styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable
                                            backing:NSBackingStoreBuffered defer:NO];
    _window.title = @"T7Patch for Mac";
    _window.contentView = stack;
    [_window setContentSize:stack.fittingSize];
    [_window center];
    [_window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)application {
    return YES;
}

// the settings are checked once, so they must not change until the game has quit
- (void)setBusy:(BOOL)busy {
    for (NSControl *control in @[_password, _name, _friendsOnly, _play])
        control.enabled = !busy;
}

- (void)finish:(NSString *)message {
    _status.stringValue = message;
    [self setBusy:NO];
}

- (void)saveSettings {
    NSUserDefaults *settings = NSUserDefaults.standardUserDefaults;
    [settings setObject:_password.stringValue forKey:@"password"];
    [settings setObject:_name.stringValue forKey:@"name"];
    [settings setBool:_friendsOnly.state == NSControlStateValueOn forKey:@"friendsOnly"];
}

// Returns why the game can't be started now, nil if it can.
- (NSString *)obstacleForGame:(NSString *)game {
    if (game == nil)
        return @"Black Ops III was not found. Install it through Steam.";
    if ([_name.stringValue lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 15)
        return @"The player name is too long: at most 15 characters, fewer with umlauts or emoji.";
    if (isGameRunning())
        return @"The game is already running. Quit it first.";
    if ([NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.valvesoftware.steam"].count == 0)
        return @"Steam is not running. Start it and sign in.";
    NSString *executable = [game stringByAppendingPathComponent:@"CoDBlkOps3.app/Contents/MacOS/CoDBlkOps3_Exe"];
    NSData *data = [NSData dataWithContentsOfFile:executable options:NSDataReadingMappedIfSafe error:nil];
    if (data == nil || ![sha1(data) isEqualToString:kGameSHA1])
        return @"This version of the game is not supported.";
    return nil;
}

- (void)play:(id)sender {
    [self saveSettings];
    NSString *game = findGameFolder();
    NSString *obstacle = [self obstacleForGame:game];
    if (obstacle != nil) {
        [self finish:obstacle];
        return;
    }
    [self setBusy:YES];
    if (hasGameFiles(game))
        [self startGame:game];
    else
        [self downloadGameFilesThenStart:game];
}

// Must finish before returning from the completion handler, which deletes the downloaded file afterwards.
static NSString *installDownload(NSURL *file, NSURLResponse *response, NSString *game) {
    if (file == nil)
        return @"The download failed. Check your connection.";
    NSInteger code = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
    if (code != 200)
        return [NSString stringWithFormat:@"The download failed with HTTP status %ld.", (long)code];
    return installGameFiles(file, game);
}

- (void)downloadGameFilesThenStart:(NSString *)game {
    _status.stringValue = @"Downloading the game files (85 MB), only needed once...";
    [[NSURLSession.sharedSession downloadTaskWithURL:[NSURL URLWithString:kFilesURL]
                                   completionHandler:^(NSURL *file, NSURLResponse *response, NSError *error) {
        NSString *failure = installDownload(file, response, game);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (failure != nil)
                [self finish:failure];
            else
                [self startGame:game];
        });
    }] resume];
}

- (void)startGame:(NSString *)game {
    NSString *library = copyLibrary(game);
    if (library == nil) {
        [self finish:@"The library could not be copied into the game folder."];
        return;
    }
    NSString *folder = [game stringByAppendingPathComponent:@"CoDBlkOps3.app/Contents/MacOS"];
    NSMutableDictionary<NSString *, NSString *> *environment = [NSProcessInfo.processInfo.environment mutableCopy];
    environment[@"SteamAppId"] = @"311210";
    environment[@"SteamGameId"] = @"311210";
    environment[@"DYLD_INSERT_LIBRARIES"] = library;
    environment[@"WINEPREFIX"] = [game stringByAppendingPathComponent:@"BO3MacFix/pfx"];
    environment[@"BO3MACFIX_NETWORKPASSWORD"] = _password.stringValue;
    environment[@"BO3MACFIX_PLAYERNAME"] = _name.stringValue;
    environment[@"BO3MACFIX_FRIENDSONLY"] = _friendsOnly.state == NSControlStateValueOn ? @"1" : @"0";

    NSTask *task = [NSTask new];
    task.executableURL = [NSURL fileURLWithPath:[folder stringByAppendingPathComponent:kGameExecutable]];
    task.currentDirectoryURL = [NSURL fileURLWithPath:folder];
    task.environment = environment;
    task.standardOutput = NSFileHandle.fileHandleWithNullDevice;
    task.standardError = NSFileHandle.fileHandleWithNullDevice;
    task.terminationHandler = ^(NSTask *ended) {
        BOOL clean = ended.terminationReason == NSTaskTerminationReasonExit && ended.terminationStatus == 0;
        NSString *message = clean ? @"The game has quit."
            : [NSString stringWithFormat:@"The game stopped with an error (%d).", ended.terminationStatus];
        dispatch_async(dispatch_get_main_queue(), ^{ [self finish:message]; });
    };
    NSError *error = nil;
    if (![task launchAndReturnError:&error]) {
        [self finish:error.localizedDescription];
        return;
    }
    _status.stringValue = @"The game is starting. The first start can take a few minutes.";
}

@end

// Text fields only get copy and paste through a menu.
static NSMenu *mainMenu(void) {
    NSMenu *application = [NSMenu new];
    [application addItemWithTitle:@"Quit T7Patch" action:@selector(terminate:) keyEquivalent:@"q"];
    NSMenu *edit = [[NSMenu alloc] initWithTitle:@"Edit"];
    [edit addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
    [edit addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [edit addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
    [edit addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
    NSMenu *bar = [NSMenu new];
    for (NSMenu *menu in @[application, edit])
        [bar addItemWithTitle:menu.title action:nil keyEquivalent:@""].submenu = menu;
    return bar;
}

int main(void) {
    @autoreleasepool {
        NSApplication *application = NSApplication.sharedApplication;
        AppDelegate *delegate = [AppDelegate new];
        application.delegate = delegate;
        application.activationPolicy = NSApplicationActivationPolicyRegular;
        application.mainMenu = mainMenu();
        [application run];
    }
    return 0;
}
