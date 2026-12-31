// Windows versions of native/files.c and native/appkit.m: file access, the "Export STL" dialog,
// Recycle Bin and Show in File Explorer.
//
// Paths are UTF-8 with forward slashes on the Blood side, in both directions, so the rest of the
// app handles them as on macOS. Results: >= 0 for success, negative errno on failure.
#define WIN32_LEAN_AND_MEAN
#define COBJMACROS
#include <windows.h>
#include <objbase.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <errno.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

enum { PATH_CAP = 4096 };

// The errno for a Windows error, as `FileError.of` reads them.
static int err_of(DWORD e) {
    switch (e) {
        case ERROR_FILE_NOT_FOUND:
        case ERROR_PATH_NOT_FOUND:
        case ERROR_INVALID_DRIVE:
        case ERROR_BAD_NETPATH:
        case ERROR_BAD_NET_NAME: return ENOENT;
        case ERROR_ALREADY_EXISTS:
        case ERROR_FILE_EXISTS: return EEXIST;
        case ERROR_ACCESS_DENIED:
        case ERROR_WRITE_PROTECT: return EACCES;
        case ERROR_SHARING_VIOLATION:
        case ERROR_LOCK_VIOLATION: return EBUSY;
        case ERROR_DISK_FULL:
        case ERROR_HANDLE_DISK_FULL: return ENOSPC;
        case ERROR_INVALID_NAME: return EINVAL;
        default: return EIO;
    }
}

static int last_err(void) { return err_of(GetLastError()); }

// UTF-8 to UTF-16; 0 when it is empty, malformed or too long.
static int widen(wchar_t out[PATH_CAP], const uint8_t *p, size_t n) {
    if (!p || n == 0 || n >= PATH_CAP || memchr(p, 0, n)) return 0;
    int w = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)p, (int)n, out, PATH_CAP - 2);
    if (w <= 0) return 0;
    out[w] = 0;
    return w;
}

static int wpath(wchar_t out[PATH_CAP], const uint8_t *p, size_t n) {
    int w = widen(out, p, n);
    if (w == 0) return -EINVAL;
    for (int i = 0; i < w; i++) {
        if (out[i] == L'/') out[i] = L'\\';
    }
    // "C:" alone would mean the current folder on that drive.
    if (w == 2 && out[1] == L':') { out[2] = L'\\'; out[3] = 0; }
    return 0;
}

// Copies a path to `out` as UTF-8 with forward slashes; its length, or -ERANGE.
static int64_t give_path(const wchar_t *p, uint8_t *out, size_t cap) {
    int n = WideCharToMultiByte(CP_UTF8, 0, p, -1, NULL, 0, NULL, NULL);
    if (n <= 1) return 0;
    if ((size_t)n > cap) return -ERANGE;
    WideCharToMultiByte(CP_UTF8, 0, p, -1, (char *)out, n, NULL, NULL);
    for (int i = 0; i < n - 1; i++) {
        if (out[i] == '\\') out[i] = '/';
    }
    return n - 1;
}

int64_t lathe_file_size(const uint8_t *path, size_t path_len) {
    wchar_t p[PATH_CAP];
    if (wpath(p, path, path_len)) return -EINVAL;
    WIN32_FILE_ATTRIBUTE_DATA d;
    if (!GetFileAttributesExW(p, GetFileExInfoStandard, &d)) return -last_err();
    if (d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) return -EISDIR;
    return ((int64_t)d.nFileSizeHigh << 32) | d.nFileSizeLow;
}

int64_t lathe_file_mtime(const uint8_t *path, size_t path_len) {
    wchar_t p[PATH_CAP];
    if (wpath(p, path, path_len)) return -EINVAL;
    WIN32_FILE_ATTRIBUTE_DATA d;
    if (!GetFileAttributesExW(p, GetFileExInfoStandard, &d)) return -last_err();
    // 100 ns units since 1601.
    int64_t t = ((int64_t)d.ftLastWriteTime.dwHighDateTime << 32) | d.ftLastWriteTime.dwLowDateTime;
    return t / 10000000 - 11644473600LL;
}

int64_t lathe_read_file(const uint8_t *path, size_t path_len, uint8_t *out, size_t cap) {
    wchar_t p[PATH_CAP];
    if (wpath(p, path, path_len)) return -EINVAL;
    HANDLE f = CreateFileW(p, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (f == INVALID_HANDLE_VALUE) return -last_err();
    size_t off = 0;
    int64_t rc = 0;
    for (;;) {
        uint8_t extra;
        int full = off == cap;
        DWORD want = full ? 1 : (DWORD)(cap - off > (1u << 30) ? (1u << 30) : cap - off);
        DWORD got = 0;
        if (!ReadFile(f, full ? &extra : out + off, want, &got, NULL)) { rc = -last_err(); break; }
        if (got == 0) { rc = (int64_t)off; break; }
        if (full) { rc = -ERANGE; break; }
        off += got;
    }
    CloseHandle(f);
    return rc;
}

int64_t lathe_list_dir(const uint8_t *path, size_t path_len, uint8_t *out, size_t cap) {
    wchar_t p[PATH_CAP];
    if (wpath(p, path, path_len)) return -EINVAL;
    size_t n = wcslen(p);
    if (n + 3 >= PATH_CAP) return -EINVAL;
    wcscpy(p + n, p[n - 1] == L'\\' ? L"*" : L"\\*");
    WIN32_FIND_DATAW d;
    HANDLE h = FindFirstFileW(p, &d);
    if (h == INVALID_HANDLE_VALUE) return -last_err();
    size_t off = 0;
    int64_t rc = 0;
    do {
        if (d.cFileName[0] == L'.' || (d.dwFileAttributes & (FILE_ATTRIBUTE_DIRECTORY | FILE_ATTRIBUTE_HIDDEN))) continue;
        char name[MAX_PATH * 3 + 1];
        int w = WideCharToMultiByte(CP_UTF8, 0, d.cFileName, -1, name, sizeof name, NULL, NULL);
        if (w <= 1) continue;
        if (off + (size_t)w > cap) { rc = -ERANGE; break; }
        memcpy(out + off, name, (size_t)w - 1);
        off += (size_t)w - 1;
        out[off++] = '\n';
    } while (FindNextFileW(h, &d));
    FindClose(h);
    return rc < 0 ? rc : (int64_t)off;
}

static int make_dirs(wchar_t *p) {
    if (CreateDirectoryW(p, NULL)) return 0;
    DWORD e = GetLastError();
    if (e == ERROR_ALREADY_EXISTS) return 0;
    wchar_t *cut = wcsrchr(p, L'\\');
    if (e != ERROR_PATH_NOT_FOUND || !cut || cut == p) return -err_of(e);
    *cut = 0;
    int rc = make_dirs(p);
    *cut = L'\\';
    if (rc != 0) return rc;
    return CreateDirectoryW(p, NULL) || GetLastError() == ERROR_ALREADY_EXISTS ? 0 : -last_err();
}

int32_t lathe_make_dirs(const uint8_t *path, size_t path_len) {
    wchar_t p[PATH_CAP];
    if (wpath(p, path, path_len)) return -EINVAL;
    return make_dirs(p);
}

int32_t lathe_rename(const uint8_t *from, size_t from_len, const uint8_t *to, size_t to_len) {
    wchar_t a[PATH_CAP], b[PATH_CAP];
    if (wpath(a, from, from_len) || wpath(b, to, to_len)) return -EINVAL;
    return MoveFileExW(a, b, 0) ? 0 : -last_err();
}

int32_t lathe_remove(const uint8_t *path, size_t path_len) {
    wchar_t p[PATH_CAP];
    if (wpath(p, path, path_len)) return -EINVAL;
    DWORD a = GetFileAttributesW(p);
    if (a == INVALID_FILE_ATTRIBUTES) return -last_err();
    return ((a & FILE_ATTRIBUTE_DIRECTORY) ? RemoveDirectoryW(p) : DeleteFileW(p)) ? 0 : -last_err();
}

// Writes `<path>.tmp`, then moves it over `path`, so a failed write never leaves a partial file.
int32_t lathe_write_file(const uint8_t *path, size_t path_len, const uint8_t *data, size_t data_len) {
    wchar_t p[PATH_CAP], tmp[PATH_CAP + 4];
    if (wpath(p, path, path_len)) return -EINVAL;
    wcscpy(tmp, p);
    wcscat(tmp, L".tmp");
    HANDLE f = CreateFileW(tmp, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (f == INVALID_HANDLE_VALUE) return -last_err();
    int rc = 0;
    size_t off = 0;
    while (off < data_len) {
        DWORD want = (DWORD)(data_len - off > (1u << 30) ? (1u << 30) : data_len - off);
        DWORD put = 0;
        if (!WriteFile(f, data + off, want, &put, NULL)) { rc = -last_err(); break; }
        off += put;
    }
    if (!CloseHandle(f) && rc == 0) rc = -last_err();
    if (rc == 0 && !MoveFileExW(tmp, p, MOVEFILE_REPLACE_EXISTING)) rc = -last_err();
    if (rc != 0) DeleteFileW(tmp);
    return rc;
}

int64_t lathe_now(void) { return (int64_t)time(NULL); }

// The user's Documents folder, wherever it is (OneDrive often moves it).
int64_t lathe_documents(uint8_t *out, size_t cap) {
    PWSTR p = NULL;
    int64_t n = -ENOENT;
    if (SUCCEEDED(SHGetKnownFolderPath(&FOLDERID_Documents, 0, NULL, &p))) n = give_path(p, out, cap);
    CoTaskMemFree(p);
    return n;
}

// Lathe.exe is a windowed program, which starts without a console. When it is run from one, this
// lets its messages show there. Redirected output is left alone.
void lathe_use_console(void) {
    HANDLE now = GetStdHandle(STD_ERROR_HANDLE);
    if (now && now != INVALID_HANDLE_VALUE && GetFileType(now) != FILE_TYPE_UNKNOWN) return;
    if (!AttachConsole(ATTACH_PARENT_PROCESS)) return;
    HANDLE con = CreateFileW(L"CONOUT$", GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_EXISTING, 0, NULL);
    if (con == INVALID_HANDLE_VALUE) return;
    SetStdHandle(STD_OUTPUT_HANDLE, con);
    SetStdHandle(STD_ERROR_HANDLE, con);
}

// The app's window: this thread's visible one that isn't a dialog.
static BOOL CALLBACK find_window(HWND w, LPARAM out) {
    if (!IsWindowVisible(w) || GetWindow(w, GW_OWNER)) return TRUE;
    *(HWND *)out = w;
    return FALSE;
}

static HWND app_window(void) {
    HWND w = NULL;
    EnumThreadWindows(GetCurrentThreadId(), find_window, (LPARAM)&w);
    return w;
}

// Only macOS needs this: Lathe.exe has its icon inside.
void lathe_show_icon(void) {}

void lathe_center_window(void) {
    HWND w = app_window();
    RECT r;
    MONITORINFO m = { sizeof m };
    if (!w || !GetWindowRect(w, &r) || !GetMonitorInfoW(MonitorFromWindow(w, MONITOR_DEFAULTTONEAREST), &m)) return;
    LONG x = m.rcWork.left + ((m.rcWork.right - m.rcWork.left) - (r.right - r.left)) / 2;
    LONG y = m.rcWork.top + ((m.rcWork.bottom - m.rcWork.top) - (r.bottom - r.top)) / 2;
    if (y < m.rcWork.top) y = m.rcWork.top;
    SetWindowPos(w, NULL, x, y, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
}

// ---- Shell work. It pumps messages, so it runs on its own thread, never inside ui's loop.

typedef struct { wchar_t path[PATH_CAP]; int32_t rc; } ShellJob;

static int32_t on_shell_thread(LPTHREAD_START_ROUTINE run, const uint8_t *path, size_t path_len) {
    ShellJob *job = calloc(1, sizeof *job);
    if (!job) return -1;
    wchar_t p[PATH_CAP];
    int32_t rc = -1;
    // One place is kept free: SHFileOperation wants a list ending in two zeros.
    if (wpath(p, path, path_len) == 0) {
        DWORD n = GetFullPathNameW(p, PATH_CAP - 1, job->path, NULL);
        if (n > 0 && n < PATH_CAP - 1) {
            job->path[n + 1] = 0;
            job->rc = -1;
            HANDLE t = CreateThread(NULL, 0, run, job, 0, NULL);
            if (t) {
                WaitForSingleObject(t, INFINITE);
                CloseHandle(t);
                rc = job->rc;
            }
        }
    }
    free(job);
    return rc;
}

static DWORD WINAPI trash_thread(void *arg) {
    ShellJob *job = arg;
    HRESULT com = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    SHFILEOPSTRUCTW op = { 0 };
    op.wFunc = FO_DELETE;
    op.pFrom = job->path;
    // Asks first where there is no Recycle Bin and the file would be gone for good.
    op.fFlags = FOF_ALLOWUNDO | FOF_NOCONFIRMATION | FOF_WANTNUKEWARNING | FOF_SILENT | FOF_NOERRORUI;
    job->rc = SHFileOperationW(&op) == 0 && !op.fAnyOperationsAborted ? 0 : -1;
    if (SUCCEEDED(com)) CoUninitialize();
    return 0;
}

static DWORD WINAPI reveal_thread(void *arg) {
    ShellJob *job = arg;
    HRESULT com = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    PIDLIST_ABSOLUTE item = NULL;
    if (SUCCEEDED(SHParseDisplayName(job->path, NULL, &item, 0, NULL))) {
        if (SUCCEEDED(SHOpenFolderAndSelectItems(item, 0, NULL, 0))) job->rc = 0;
        CoTaskMemFree(item);
    }
    if (SUCCEEDED(com)) CoUninitialize();
    return 0;
}

int32_t lathe_trash(const uint8_t *path, size_t path_len) { return on_shell_thread(trash_thread, path, path_len); }

int32_t lathe_reveal(const uint8_t *path, size_t path_len) { return on_shell_thread(reveal_thread, path, path_len); }

// ---- The "Export STL" dialog. Its thread fills `chosen` before it sets the state.

enum { SHEET_IDLE = 0, SHEET_OPEN = 1, SHEET_CHOSEN = 2, SHEET_CANCELLED = 3 };

static volatile LONG g_sheet = SHEET_IDLE;
static wchar_t g_chosen[PATH_CAP];
static wchar_t g_dir[PATH_CAP];
static wchar_t g_name[PATH_CAP];
static HWND g_owner;

static DWORD WINAPI sheet_thread(void *arg) {
    (void)arg;
    LONG result = SHEET_CANCELLED;
    HRESULT com = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
    IFileSaveDialog *d = NULL;
    if (SUCCEEDED(CoCreateInstance(&CLSID_FileSaveDialog, NULL, CLSCTX_INPROC_SERVER, &IID_IFileSaveDialog, (void **)&d))) {
        COMDLG_FILTERSPEC stl = { L"STL file (*.stl)", L"*.stl" };
        IFileSaveDialog_SetTitle(d, L"Export STL");
        IFileSaveDialog_SetOkButtonLabel(d, L"Export");
        IFileSaveDialog_SetFileTypes(d, 1, &stl);
        IFileSaveDialog_SetDefaultExtension(d, L"stl");
        IFileSaveDialog_SetFileName(d, g_name);
        FILEOPENDIALOGOPTIONS o = 0;
        if (SUCCEEDED(IFileSaveDialog_GetOptions(d, &o))) IFileSaveDialog_SetOptions(d, o | FOS_FORCEFILESYSTEM | FOS_OVERWRITEPROMPT);
        IShellItem *dir = NULL;
        if (g_dir[0] && SUCCEEDED(SHCreateItemFromParsingName(g_dir, NULL, &IID_IShellItem, (void **)&dir))) {
            IFileSaveDialog_SetFolder(d, dir);
            IShellItem_Release(dir);
        }
        IShellItem *item = NULL;
        if (SUCCEEDED(IFileSaveDialog_Show(d, g_owner)) && SUCCEEDED(IFileSaveDialog_GetResult(d, &item))) {
            PWSTR p = NULL;
            if (SUCCEEDED(IShellItem_GetDisplayName(item, SIGDN_FILESYSPATH, &p)) && wcslen(p) < PATH_CAP) {
                wcscpy(g_chosen, p);
                result = SHEET_CHOSEN;
            }
            CoTaskMemFree(p);
            IShellItem_Release(item);
        }
        IFileSaveDialog_Release(d);
    }
    if (SUCCEEDED(com)) CoUninitialize();
    InterlockedExchange(&g_sheet, result);
    return 0;
}

// Opens the dialog; see native/appkit.m, also for LATHE_SAVE_AS.
int32_t lathe_export_sheet_begin(const uint8_t *dir, size_t dir_len, const uint8_t *name, size_t name_len) {
    if (InterlockedCompareExchange(&g_sheet, SHEET_IDLE, SHEET_IDLE) == SHEET_OPEN) return 0;
    wchar_t fake[PATH_CAP];
    DWORD n = GetEnvironmentVariableW(L"LATHE_SAVE_AS", fake, PATH_CAP);
    if (n > 0 && n < PATH_CAP) {
        int cancel = wcscmp(fake, L"cancel") == 0;
        if (!cancel) wcscpy(g_chosen, fake);
        InterlockedExchange(&g_sheet, cancel ? SHEET_CANCELLED : SHEET_CHOSEN);
        return 1;
    }
    g_owner = app_window();
    if (!g_owner) return 0;
    g_dir[0] = 0;
    wchar_t p[PATH_CAP];
    if (wpath(p, dir, dir_len) == 0) {
        DWORD full = GetFullPathNameW(p, PATH_CAP, g_dir, NULL);
        if (full == 0 || full >= PATH_CAP) g_dir[0] = 0;
    }
    // The dialog refuses names with these characters.
    int w = widen(g_name, name, name_len);
    if (w == 0) wcscpy(g_name, L"part.stl");
    for (int i = 0; i < w; i++) {
        if (g_name[i] < 32 || wcschr(L"<>:\"/\\|?*", g_name[i])) g_name[i] = L'-';
    }
    InterlockedExchange(&g_sheet, SHEET_OPEN);
    HANDLE t = CreateThread(NULL, 0, sheet_thread, NULL, 0, NULL);
    if (!t) { InterlockedExchange(&g_sheet, SHEET_IDLE); return 0; }
    CloseHandle(t);
    return 1;
}

int64_t lathe_export_sheet_poll(uint8_t *out, size_t out_cap) {
    switch (InterlockedCompareExchange(&g_sheet, SHEET_IDLE, SHEET_IDLE)) {
        case SHEET_OPEN: return -2;
        case SHEET_CANCELLED: InterlockedExchange(&g_sheet, SHEET_IDLE); return 0;
        case SHEET_CHOSEN: InterlockedExchange(&g_sheet, SHEET_IDLE); return give_path(g_chosen, out, out_cap);
        default: return -3;
    }
}
