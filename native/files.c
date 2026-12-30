// macOS file access for the app (native/windows.c has the Windows version), usable inside the ui loop, where std.sys.Fs isn't available. Paths arrive as (bytes, length), not NUL-terminated.
// Results: >= 0 for success (a size, a length or 0), negative errno on failure.
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static int cpath(char out[4096], const uint8_t *p, size_t n) {
    if (!p || n == 0 || n >= 4096 || memchr(p, 0, n)) return -EINVAL;
    memcpy(out, p, n);
    out[n] = 0;
    return 0;
}

// Size in bytes of a regular file, or -errno (-ENOENT when missing).
int64_t lathe_file_size(const uint8_t *path, size_t path_len) {
    char p[4096];
    if (cpath(p, path, path_len)) return -EINVAL;
    struct stat st;
    if (stat(p, &st) != 0) return -errno;
    if (!S_ISREG(st.st_mode)) return -EISDIR;
    return (int64_t)st.st_size;
}

// Last-modified time in Unix seconds, or -errno.
int64_t lathe_file_mtime(const uint8_t *path, size_t path_len) {
    char p[4096];
    if (cpath(p, path, path_len)) return -EINVAL;
    struct stat st;
    if (stat(p, &st) != 0) return -errno;
    return (int64_t)st.st_mtimespec.tv_sec;
}

// Reads up to `cap` bytes of a file into `out`; returns the byte count, -ERANGE when the file
// is bigger than `cap`, or -errno.
int64_t lathe_read_file(const uint8_t *path, size_t path_len, uint8_t *out, size_t cap) {
    char p[4096];
    if (cpath(p, path, path_len)) return -EINVAL;
    int fd = open(p, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return -errno;
    size_t off = 0;
    for (;;) {
        if (off == cap) {
            char extra;
            ssize_t more = read(fd, &extra, 1);
            close(fd);
            return more > 0 ? -ERANGE : (int64_t)off;
        }
        ssize_t n = read(fd, out + off, cap - off);
        if (n < 0) {
            if (errno == EINTR) continue;
            int e = errno;
            close(fd);
            return -e;
        }
        if (n == 0) break;
        off += (size_t)n;
    }
    close(fd);
    return (int64_t)off;
}

// Names of the regular files in a directory, one per line (no order), into `out`. Returns
// the length, -ERANGE when they don't fit, or -errno (-ENOENT when the folder is missing).
int64_t lathe_list_dir(const uint8_t *path, size_t path_len, uint8_t *out, size_t cap) {
    char p[4096];
    if (cpath(p, path, path_len)) return -EINVAL;
    DIR *d = opendir(p);
    if (!d) return -errno;
    size_t off = 0;
    struct dirent *ent;
    while ((ent = readdir(d)) != NULL) {
        if (ent->d_name[0] == '.') continue;
        if (ent->d_type != DT_REG && ent->d_type != DT_UNKNOWN) continue;
        size_t n = strlen(ent->d_name);
        if (off + n + 1 > cap) { closedir(d); return -ERANGE; }
        memcpy(out + off, ent->d_name, n);
        off += n;
        out[off++] = '\n';
    }
    closedir(d);
    return (int64_t)off;
}

// mkdir -p. Returns 0 or -errno.
int32_t lathe_make_dirs(const uint8_t *path, size_t path_len) {
    char p[4096];
    if (cpath(p, path, path_len)) return -EINVAL;
    for (char *s = p + 1; *s; s++) {
        if (*s != '/') continue;
        *s = 0;
        if (mkdir(p, 0755) != 0 && errno != EEXIST) { int e = errno; *s = '/'; return -e; }
        *s = '/';
    }
    if (mkdir(p, 0755) != 0 && errno != EEXIST) return -errno;
    return 0;
}

// Renames `from` to `to`, failing with -EEXIST instead of replacing an existing file.
int32_t lathe_rename(const uint8_t *from, size_t from_len, const uint8_t *to, size_t to_len) {
    char a[4096], b[4096];
    if (cpath(a, from, from_len) || cpath(b, to, to_len)) return -EINVAL;
    if (renamex_np(a, b, RENAME_EXCL) != 0) return -errno;
    return 0;
}

// Removes a file or an empty folder. Returns 0 or -errno.
int32_t lathe_remove(const uint8_t *path, size_t path_len) {
    char p[4096];
    if (cpath(p, path, path_len)) return -EINVAL;
    if (remove(p) != 0) return -errno;
    return 0;
}

// Writes `data` to `<path>.tmp`, then renames it over `path`, so a failed write never leaves a
// partial file. Returns 0 or -errno.
int32_t lathe_write_file(const uint8_t *path, size_t path_len, const uint8_t *data, size_t data_len) {
    char p[4096], tmp[4100];
    if (cpath(p, path, path_len)) return -EINVAL;
    snprintf(tmp, sizeof tmp, "%s.tmp", p);
    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd < 0) return -errno;
    size_t off = 0;
    while (off < data_len) {
        ssize_t n = write(fd, data + off, data_len - off);
        if (n < 0) {
            if (errno == EINTR) continue;
            int e = errno;
            close(fd);
            unlink(tmp);
            return -e;
        }
        off += (size_t)n;
    }
    if (close(fd) != 0) { int e = errno; unlink(tmp); return -e; }
    if (rename(tmp, p) != 0) { int e = errno; unlink(tmp); return -e; }
    return 0;
}

// Current time in Unix seconds.
int64_t lathe_now(void) { return (int64_t)time(NULL); }

// The user's Documents folder; its length, or -errno.
int64_t lathe_documents(uint8_t *out, size_t cap) {
    const char *home = getenv("HOME");
    if (!home || !home[0]) return -ENOENT;
    int n = snprintf((char *)out, cap, "%s/Documents", home);
    return n < 0 || (size_t)n >= cap ? -ERANGE : n;
}

// Only Windows needs these.
void lathe_use_console(void) {}
void lathe_center_window(void) {}
