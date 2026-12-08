// Step 3C board test: H on qubit 0 using the temporary runner.
//takes args for num of qubits (max 11)
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>

// ---- addresses (must match Platform Designer) ----
static const off_t LW_BASE   = 0xFF200000;   // lightweight bridge
static const off_t LW_SPAN   = 0x10000;
static const off_t H2F_BASE  = 0xC0000000;   // HPS-to-FPGA bridge
static const off_t H2F_SPAN  = 0x50000;
static const uint32_t RUN_CTRL_OFF   = 0x6000;   // run_ctrl_pio
static const uint32_t RUN_STATUS_OFF = 0x7000;   // run_status_pio
static const uint32_t A_RE_OFF = 0x10000, A_IM_OFF = 0x20000;
static const uint32_t B_RE_OFF = 0x30000, B_IM_OFF = 0x40000;

static const uint32_t ST_BUSY = 1, ST_DONE = 2, ST_SAT = 4;

static volatile uint32_t* lw;
static volatile uint32_t* h2f;

static inline void wr(volatile uint32_t* base, uint32_t byteoff, uint32_t v) { base[byteoff / 4] = v; }
static inline uint32_t rd(volatile uint32_t* base, uint32_t byteoff) { return base[byteoff / 4]; }

static inline int32_t sx18(uint32_t w) {            // sign-extend the low 18 bits
    int32_t v = w & 0x3FFFF;
    if (v & 0x20000) v -= 0x40000;
    return v;
}
static void writeAmp(uint32_t base_re, uint32_t base_im, int k, int32_t re, int32_t im) {
    wr(h2f, base_re + 4 * k, (uint32_t)re & 0x3FFFF);
    wr(h2f, base_im + 4 * k, (uint32_t)im & 0x3FFFF);
}
static void readAmp(uint32_t base_re, uint32_t base_im, int k, int32_t& re, int32_t& im) {
    re = sx18(rd(h2f, base_re + 4 * k));
    im = sx18(rd(h2f, base_im + 4 * k));
}

int main(int argc, char** argv) {
    int n = (argc > 1) ? atoi(argv[1]) : 4;
    if (n < 1 || n > 11) { fprintf(stderr, "n must be 1..11\n"); return 1; }
    const int M = 1 << n;

    int fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (fd < 0) { perror("open /dev/mem (need sudo)"); return 1; }
    lw  = (volatile uint32_t*)mmap(nullptr, LW_SPAN,  PROT_READ | PROT_WRITE, MAP_SHARED, fd, LW_BASE);
    h2f = (volatile uint32_t*)mmap(nullptr, H2F_SPAN, PROT_READ | PROT_WRITE, MAP_SHARED, fd, H2F_BASE);
    if (lw == MAP_FAILED || h2f == MAP_FAILED) { perror("mmap"); return 1; }

    // Step 0: sanity check of the new RAM windows (write/read back)
    writeAmp(A_RE_OFF, A_IM_OFF, 3, -12345, 54321);
    int32_t r, i;
    readAmp(A_RE_OFF, A_IM_OFF, 3, r, i);
    printf("RAM window check: wrote (-12345, 54321) read (%d, %d) %s\n", r, i,
           (r == -12345 && i == 54321) ? "OK" : "BAD");

    // Step 1: load |00..0> into bank A, and fill bank B with a marker so we can see real writes
    for (int k = 0; k < M; k++) {
        writeAmp(A_RE_OFF, A_IM_OFF, k, 0, 0);
        writeAmp(B_RE_OFF, B_IM_OFF, k, 0x1BEEF, 0x1BEEF & 0x3FFFF);
    }
    writeAmp(A_RE_OFF, A_IM_OFF, 1, 65536, 0);

    // Step 2: start. run_ctrl bit0 is edge triggered: write it low, then high.
    uint32_t ctrl = (uint32_t)n << 1;
    wr(lw, RUN_CTRL_OFF, ctrl);          // bit0 = 0
    wr(lw, RUN_CTRL_OFF, ctrl | 1);      // rising edge -> start
    int spins = 0;
    while (!(rd(lw, RUN_STATUS_OFF) & ST_DONE)) {     // poll the sticky DONE bit
        if (++spins > 10000000) { fprintf(stderr, "timeout waiting for DONE\n"); return 2; }
    }
    wr(lw, RUN_CTRL_OFF, ctrl);          // drop bit0 so the next run sees an edge
    uint32_t st = rd(lw, RUN_STATUS_OFF);
    printf("status = 0x%x (busy=%u done=%u sat=%u)\n", st, st & 1, (st >> 1) & 1, (st >> 2) & 1);

    // Step 3: read bank B
    int bad = 0;
    for (int k = 0; k < M; k++) {
        readAmp(B_RE_OFF, B_IM_OFF, k, r, i);
        int32_t er = (k < 2) ? 46341 : 0;      // expected for H on qubit 0 of |0...0>
        bool ok = (r == er && i == 0);
        if (!ok) bad++;
        printf("B[%2d] = (%6d, %6d)  0x%05x  %s\n", k, r, i, (uint32_t)r & 0x3FFFF, ok ? "" : "<-- MISMATCH");
    }
    printf(bad ? "FAIL: %d mismatches\n" : "PASS: H on qubit 0 matches (0xB505, 0xB505, zeros)\n", bad);
    return bad != 0;
}
