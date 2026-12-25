/* a5s_keybag FILE: gives the SEP a system keybag without a passcode, which it needs before it stores a fingerprint. Creates the bag once, keeps the
 * blob (usable by this phone's SEP only) in FILE, loads it on later starts. The rest of iOS 6 keeps talking to the stub key store: only selectors
 * 0x100+n reach the real one (tools/make_nosep.py). An existing FILE is never replaced: fingerprints belong to it. */
#include <IOKit/IOKitLib.h>
#include <fcntl.h>
#include <stdio.h>
#include <sys/stat.h>
#include <unistd.h>
static io_connect_t c;
static int call(int sel, const uint64_t *in, int nin, const void *si, size_t nsi, uint64_t *out, uint32_t nout, void *so, size_t *nso) {
    int r = IOConnectCallMethod(c, 0x100 + sel, in, nin, si, nsi, out, out ? &nout : 0, so, nso); printf("sel %d -> %#x\n", sel, r); return r; }
int main(int n, char **v) {
    setvbuf(stdout, 0, _IONBF, 0); if (n < 2) return 2;
    static uint8_t b[0x8000]; size_t z = sizeof b; uint64_t h = 0, type = 0; struct stat st; int r, fd;
    io_service_t s = IOServiceGetMatchingService(0, IOServiceMatching("AppleKeyStore"));
    if (!s || IOServiceOpen(s, mach_task_self(), 0, &c)) { printf("no key store\n"); return 1; }
    if (call(0, 0, 0, 0, 0, 0, 0, 0, 0)) return 1;
    if (stat(v[1], &st) == 0) {
        fd = open(v[1], O_RDONLY); ssize_t k = read(fd, b, sizeof b); close(fd); if (k <= 0) { printf("%s unreadable\n", v[1]); return 1; }
        if (call(6, 0, 0, b, k, &h, 1, 0, 0)) return 1;
        printf("loaded, handle %d\n", (int)h);
    } else {
        if (call(2, &type, 1, 0, 0, &h, 1, 0, 0)) return 1;
        printf("created, handle %d\n", (int)h);
        if (call(3, &h, 1, 0, 0, 0, 0, b, &z)) return 1;
        fd = open(v[1], O_WRONLY | O_CREAT | O_EXCL, 0600); if (fd < 0 || write(fd, b, z) != (ssize_t)z || fsync(fd)) { printf("could not keep the bag\n"); unlink(v[1]); return 1; }
        close(fd); printf("kept %zu bytes\n", z);
    }
    if ((r = call(5, &h, 1, 0, 0, 0, 0, 0, 0))) return 1;
    call(9, 0, 0, 0, 0, 0, 0, 0, 0);   /* unlock, empty passcode */
    h = 0; z = sizeof b; if (!call(17, &h, 1, 0, 0, 0, 0, b, &z)) for (size_t i = 0; i + 8 <= z; i++) if (b[i] == 0x0c && b[i+1] == 3 && b[i+2] == 's' && b[i+3] == 'l' && b[i+4] == 's') printf("lock state %d (0 unlocked, 1 locked, 3 no passcode)\n", b[i+7]);
    return 0;
}
