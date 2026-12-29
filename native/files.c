// Atomic file write for the editor loop (ui's update closure can't hold std.sys.Fs).
// Writes `data` to `<path>.tmp` then renames it over `path`. Returns 0 on success, errno otherwise.
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

int32_t lathe_write_file(const uint8_t *path, size_t path_len, const uint8_t *data, size_t data_len) {
    char p[4096], tmp[4100];
    if (!path || path_len == 0 || path_len >= sizeof p) return EINVAL;
    memcpy(p, path, path_len);
    p[path_len] = 0;
    if (memchr(p, 0, path_len)) return EINVAL;
    snprintf(tmp, sizeof tmp, "%s.tmp", p);
    int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd < 0) return errno;
    size_t off = 0;
    while (off < data_len) {
        ssize_t n = write(fd, data + off, data_len - off);
        if (n < 0) {
            if (errno == EINTR) continue;
            int e = errno;
            close(fd);
            unlink(tmp);
            return e;
        }
        off += (size_t)n;
    }
    if (close(fd) != 0) { int e = errno; unlink(tmp); return e; }
    if (rename(tmp, p) != 0) { int e = errno; unlink(tmp); return e; }
    return 0;
}
