// What needs AppKit: the "Export STL" save dialog, Move to Trash, Show in Finder and the Dock icon.
//
// The dialog is a sheet on the editor window.
//
// A sheet doesn't run a nested modal loop, so ui keeps pumping events and drawing normally
// (running -runModal inside ui's loop left text drawn afterwards with missing glyphs).
// Blood starts the sheet with lathe_export_sheet_begin and polls lathe_export_sheet_poll.
#import <AppKit/AppKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <errno.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

enum { SHEET_IDLE = 0, SHEET_OPEN = 1, SHEET_CHOSEN = 2, SHEET_CANCELLED = 3 };

static int g_sheet = SHEET_IDLE;
static NSString *g_chosen = nil;
static NSSavePanel *g_panel = nil;

static NSString *nt_str(const uint8_t *p, size_t n) {
    if (!p || n == 0) return @"";
    NSString *s = [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding];
    return s ? s : @"";
}

// The picture is compiled in, so the icon is there whatever folder the app is started from.
#if defined(__has_embed)
#if __has_embed("../assets/icon.png")
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wc23-extensions"
static const uint8_t g_icon[] = {
#embed "../assets/icon.png"
};
#pragma clang diagnostic pop
#define HAS_ICON 1
#endif
#endif

// Shows Lathe's icon in the Dock when it was started with `blood run` or as a plain program:
// macOS only knows the icon of Lathe.app. Compilers without #embed leave the standard icon.
void lathe_show_icon(void) {
#ifdef HAS_ICON
    if ([NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleIconFile"]) return;
    @autoreleasepool {
        NSImage *icon = [[NSImage alloc] initWithData:[NSData dataWithBytes:g_icon length:sizeof g_icon]];
        if (icon) NSApp.applicationIconImage = icon;
    }
#endif
}

static NSWindow *editor_window(void) {
    if (NSApp.mainWindow) return NSApp.mainWindow;
    for (NSWindow *w in NSApp.windows) {
        if (w.isVisible && (w.styleMask & NSWindowStyleMaskTitled) && ![w isKindOfClass:[NSPanel class]]) return w;
    }
    return nil;
}

// Opens the Save sheet starting in `dir` with file name `name` (.stl only).
// Returns 1 when the sheet opened, 0 when one is already open or there is no window.
//
// LATHE_SAVE_AS=<path> (automated checks only) skips the sheet and answers with <path>, or
// cancels when it is "cancel". The macOS Save panel runs out of process, so synthetic key
// events and -ok: can't drive it; this exercises everything after the user's choice.
int32_t lathe_export_sheet_begin(const uint8_t *dir, size_t dir_len, const uint8_t *name, size_t name_len) {
    if (g_sheet == SHEET_OPEN) return 0;
    const char *fake = getenv("LATHE_SAVE_AS");
    if (fake && fake[0]) {
        if (strcmp(fake, "cancel") == 0) {
            g_sheet = SHEET_CANCELLED;
        } else {
            g_chosen = [NSString stringWithUTF8String:fake];
            g_sheet = SHEET_CHOSEN;
        }
        return 1;
    }
    NSWindow *win = editor_window();
    if (!win) return 0;
    @autoreleasepool {
        NSSavePanel *panel = [NSSavePanel savePanel];
        panel.title = @"Export STL";
        panel.prompt = @"Export";
        panel.message = @"Choose a name and folder for the STL file.";
        panel.canCreateDirectories = YES;
        panel.extensionHidden = NO;
        UTType *stl = [UTType typeWithFilenameExtension:@"stl"];
        if (stl) panel.allowedContentTypes = @[ stl ];
        NSString *d = nt_str(dir, dir_len);
        if (d.length > 0) panel.directoryURL = [NSURL fileURLWithPath:d isDirectory:YES];
        panel.nameFieldStringValue = nt_str(name, name_len);
        g_sheet = SHEET_OPEN;
        g_chosen = nil;
        g_panel = panel;
        [panel beginSheetModalForWindow:win completionHandler:^(NSModalResponse r) {
            if (r == NSModalResponseOK && g_panel.URL) {
                g_chosen = [NSString stringWithUTF8String:g_panel.URL.path.fileSystemRepresentation];
                g_sheet = SHEET_CHOSEN;
            } else {
                g_sheet = SHEET_CANCELLED;
            }
            g_panel = nil;
        }];
    }
    return 1;
}

// Polls the sheet: -2 still open, -3 no sheet, 0 cancelled, n > 0 = length of the chosen
// path written into `out` (-ERANGE if it doesn't fit). A finished result is reported once.
int64_t lathe_export_sheet_poll(uint8_t *out, size_t out_cap) {
    switch (g_sheet) {
        case SHEET_OPEN: return -2;
        case SHEET_CANCELLED: g_sheet = SHEET_IDLE; return 0;
        case SHEET_CHOSEN: {
            g_sheet = SHEET_IDLE;
            // Keep the string alive until its UTF-8 bytes are copied (UTF8String points
            // into storage owned by the NSString).
            NSString *chosen = g_chosen;
            g_chosen = nil;
            const char *p = chosen.UTF8String;
            size_t n = p ? strlen(p) : 0;
            if (n == 0) return 0;
            if (n > out_cap) return -ERANGE;
            memcpy(out, p, n);
            return (int64_t)n;
        }
        default: return -3;
    }
}

// Moves a file to the Trash (recoverable from Finder). Returns 0, or -1 when it failed.
int32_t lathe_trash(const uint8_t *path, size_t path_len) {
    @autoreleasepool {
        NSString *p = [[NSString alloc] initWithBytes:path length:path_len encoding:NSUTF8StringEncoding];
        if (!p) return -1;
        NSError *err = nil;
        BOOL ok = [[NSFileManager defaultManager] trashItemAtURL:[NSURL fileURLWithPath:p] resultingItemURL:nil error:&err];
        return ok ? 0 : -1;
    }
}

// Shows a file selected in a Finder window. Returns 0, or -1 when the path is unusable.
int32_t lathe_reveal(const uint8_t *path, size_t path_len) {
    @autoreleasepool {
        NSString *p = [[NSString alloc] initWithBytes:path length:path_len encoding:NSUTF8StringEncoding];
        if (!p) return -1;
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[[NSURL fileURLWithPath:p]]];
        return 0;
    }
}
