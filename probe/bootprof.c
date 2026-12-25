/* bootprof SECS: what the phone does while it starts. Every 0.5 s: busy processes (CPU of one core, MB read/written) and where the main threads of the
 * programs you look at are waiting (32-bit frame walk, addresses resolved later by tools/bootprof.py). Only reads other processes. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
int proc_pidinfo(int, int, uint64_t, void *, int); int proc_listallpids(void *, int); int proc_name(int, void *, uint32_t); int proc_pid_rusage(int, int, void *);
kern_return_t mach_vm_read_overwrite(task_t, uint64_t, uint64_t, uint64_t, uint64_t *);
struct ti { uint64_t vs, rs, user, sys, tu, ts; int32_t r[12]; };
static const char *watch[] = {"SpringBoard", "backboardd", "MobileMail", "MobilePhone", "Preferences", "mediaserverd", "lockdownd", "CommCenter", "skeuse_commcent", 0};
static struct { int pid; task_t t; } tk[64];
static task_t task(int pid) { int f = -1; for (int i = 0; i < 64; i++) { if (tk[i].pid == pid) return tk[i].t; if (!tk[i].pid && f < 0) f = i; }
    task_t t = 0; if (f < 0 || task_for_pid(mach_task_self(), pid, &t)) return 0; tk[f].pid = pid; tk[f].t = t; return t; }
static void bt(int pid, const char *nm) { task_t t = task(pid); thread_act_array_t th; mach_msg_type_number_t n; if (!t || task_threads(t, &th, &n)) { printf("  %s(%d) no task\n", nm, pid); return; }
    uint32_t s[17] = {0}; mach_msg_type_number_t c = 17; kern_return_t r = thread_get_state(th[0], 1, (thread_state_t)s, &c);
    if (r) printf("  %s(%d) state %d\n", nm, pid, r); else { printf("  %s(%d) pc=%x lr=%x", nm, pid, s[15], s[14]); uint32_t fp = s[7], f[2];
        for (int i = 0; i < 22 && fp > 0x1000 && !(fp & 3); i++) { uint64_t g = 0; if (mach_vm_read_overwrite(t, fp, 8, (uint64_t)f, &g) || g != 8) break; printf(" %x", f[1]); if (f[0] <= fp) break; fp = f[0]; } printf("\n"); }
    for (unsigned i = 0; i < n; i++) mach_port_deallocate(mach_task_self(), th[i]); vm_deallocate(mach_task_self(), (vm_address_t)th, n * sizeof *th); }
int main(int c, char **v) {
    setvbuf(stdout, 0, _IOLBF, 0); double secs = c > 1 ? atof(v[1]) : 60; mach_timebase_info_data_t tb; mach_timebase_info(&tb); static int p[1024]; static struct { int pid; uint64_t a, rd, wr; } o[1024], z[1024]; int no = 0;
    uint64_t t0 = mach_absolute_time(), last = t0;
    for (;;) { uint64_t now = mach_absolute_time(); double el = (double)(now - t0) * tb.numer / tb.denom / 1e9, dt = now - last; int n = proc_listallpids(p, sizeof p); if (n > 1024) n = 1024; printf("T %.1f (up %.1f) procs %d\n", el, (double)now * tb.numer / tb.denom / 1e9, n); int nz = 0;
        for (int i = 0; i < n; i++) { struct ti t = {0}; if (proc_pidinfo(p[i], 4, 0, &t, sizeof t) <= 0) continue; uint64_t ru[40] = {0}; proc_pid_rusage(p[i], 2, ru); char nm[64] = ""; proc_name(p[i], nm, 64);
            z[nz].pid = p[i]; z[nz].a = t.user + t.sys; z[nz].rd = ru[18]; z[nz].wr = ru[19]; uint64_t a = 0, rd = 0, wr = 0; for (int j = 0; j < no; j++) if (o[j].pid == p[i]) { a = o[j].a; rd = o[j].rd; wr = o[j].wr; }
            double u = dt > 0 ? (z[nz].a - a) / dt * 100 : 0; double r = (z[nz].rd - rd) / 1e6, w = (z[nz].wr - wr) / 1e6; if (last != t0 && (u > 4 || r > 0.5 || w > 0.5)) printf("  %4.0f%% r%.1f w%.1f %s(%d)\n", u, r, w, nm, p[i]); nz++;
            for (int k = 0; watch[k]; k++) if (!strcmp(watch[k], nm)) bt(p[i], nm); }
        memcpy(o, z, sizeof o[0] * nz); no = nz; last = now; if (el > secs) break; usleep(500000); }
    return 0; }
