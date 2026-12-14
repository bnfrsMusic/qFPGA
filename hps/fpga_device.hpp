// fpga_device.hpp
// the only code that touches hardware addresses (Step 5 driver)
#pragma once
#include <cstdint>
#include <cstdio>
#include <stdexcept>
#include <vector>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>
#include "fixed_model.hpp"

struct RunResult { uint32_t cycles = 0, gates = 0, sat = 0, err = 0, err_pc = 0, status = 0; bool ok = false, timeout = false; };

class FpgaDevice {
public:
    // ---- address map (must match Platform Designer) ----
    static constexpr off_t    LW_BASE = 0xFF200000, H2F_BASE = 0xC0000000;
    static constexpr size_t   LW_SPAN = 0x90000,    H2F_SPAN = 0x70000;
    static constexpr uint32_t CSR = 0x80000;                         // register block, inside the lightweight bridge
    static constexpr uint32_t A_RE = 0x10000, A_IM = 0x20000, B_RE = 0x30000, B_IM = 0x40000;   // state RAMs
    static constexpr uint32_t INSTR_LO = 0x50000, INSTR_HI = 0x60000;                           // instruction RAMs
    // ---- registers (byte offsets from CSR) ----
    enum Reg : uint32_t { ID = 0x00, CONTROL = 0x04, STATUS = 0x08, N_QUBITS = 0x0C, PROG_LEN = 0x10,
                          CYCLE_COUNT = 0x14, GATE_COUNT = 0x18, SAT_COUNT = 0x1C, RESULT_BANK = 0x20,
                          ERR_CODE = 0x24, ERR_PC = 0x28, MATRIX_TABLE = 0x200 };
    static constexpr uint32_t EXPECT_ID = 0x51460500;

    FpgaDevice() {
        fd_ = open("/dev/mem", O_RDWR | O_SYNC);
        if (fd_ < 0) throw std::runtime_error("cannot open /dev/mem (run with sudo)");
        lw_  = (volatile uint32_t*)mmap(nullptr, LW_SPAN,  PROT_READ | PROT_WRITE, MAP_SHARED, fd_, LW_BASE);
        h2f_ = (volatile uint32_t*)mmap(nullptr, H2F_SPAN, PROT_READ | PROT_WRITE, MAP_SHARED, fd_, H2F_BASE);
        if (lw_ == MAP_FAILED || h2f_ == MAP_FAILED) throw std::runtime_error("mmap failed");
        if (readReg(ID) != EXPECT_ID) {
            char b[96]; snprintf(b, sizeof b, "ID_VERSION is 0x%08x, expected 0x%08x", readReg(ID), EXPECT_ID);
            throw std::runtime_error(b);
        }
    }
    ~FpgaDevice() { if (fd_ >= 0) close(fd_); }

    uint32_t readReg(uint32_t off)           { return lw_[(CSR + off) / 4]; }
    void     writeReg(uint32_t off, uint32_t v) { lw_[(CSR + off) / 4] = v; }

    void reset() { writeReg(CONTROL, 2); }                                   // SOFT_RESET: counters cleared, state bank = A

    // ---- matrix table: 16 entries x 8 words ----
    void loadMatrix(int slot, const MatrixFix& m) {
        const int32_t w[8] = { m.u00.re, m.u00.im, m.u01.re, m.u01.im, m.u10.re, m.u10.im, m.u11.re, m.u11.im };
        for (int k = 0; k < 8; k++) writeReg(MATRIX_TABLE + 32 * slot + 4 * k, (uint32_t)w[k] & 0x3FFFF);
    }
    MatrixFix readMatrix(int slot) {
        int32_t w[8]; for (int k = 0; k < 8; k++) w[k] = sx18(readReg(MATRIX_TABLE + 32 * slot + 4 * k));
        return {{w[0], w[1]}, {w[2], w[3]}, {w[4], w[5]}, {w[6], w[7]}};
    }
    void loadStandardGates() { for (int s = 0; s < 8; s++) loadMatrix(s, standardMatrix(s)); }

    // ---- program memory: instruction k = low word in INSTR_LO + 4k, high word in INSTR_HI + 4k ----
    void loadProgram(const std::vector<uint64_t>& words) {
        if (words.size() > 1024) throw std::runtime_error("program longer than 1024 instructions");
        for (size_t k = 0; k < words.size(); k++) {
            h2f_[(INSTR_LO + 4 * k) / 4] = (uint32_t)(words[k] & 0xFFFFFFFFu);
            h2f_[(INSTR_HI + 4 * k) / 4] = (uint32_t)(words[k] >> 32);
        }
        prog_len_ = (uint32_t)words.size();
    }
    uint64_t readInstruction(int k) { return ((uint64_t)h2f_[(INSTR_HI + 4 * k) / 4] << 32) | h2f_[(INSTR_LO + 4 * k) / 4]; }
    bool verifyProgram(const std::vector<uint64_t>& words) {                // read-back check
        for (size_t k = 0; k < words.size(); k++) if (readInstruction((int)k) != words[k]) return false;
        return true;
    }
    void setProgLen(uint32_t n) { prog_len_ = n; }

    // ---- run ----
    RunResult run(int n, uint64_t max_polls = 20000000) {
        writeReg(N_QUBITS, n);
        writeReg(PROG_LEN, prog_len_);
        writeReg(CONTROL, 1);                                                // START (a one-tick pulse in hardware)
        RunResult r; uint64_t polls = 0;
        while (!(readReg(STATUS) & 2)) if (++polls > max_polls) { r.timeout = true; break; }   // DONE is sticky
        r.status = readReg(STATUS); r.cycles = readReg(CYCLE_COUNT); r.gates = readReg(GATE_COUNT);
        r.sat = readReg(SAT_COUNT); r.err = readReg(ERR_CODE); r.err_pc = readReg(ERR_PC);
        r.ok = !r.timeout && !(r.status & 4);
        return r;
    }
    int resultBank() { return readReg(RESULT_BANK) & 1; }

    // ---- state: the window of the bank that currently holds it ----
    std::vector<AmpFix> readState(int n) {
        uint32_t re = resultBank() ? B_RE : A_RE, im = resultBank() ? B_IM : A_IM;
        std::vector<AmpFix> s(1u << n);
        for (size_t k = 0; k < s.size(); k++) s[k] = { sx18(h2f_[(re + 4 * k) / 4]), sx18(h2f_[(im + 4 * k) / 4]) };
        return s;
    }
    void writeState(const std::vector<AmpFix>& s) {
        uint32_t re = resultBank() ? B_RE : A_RE, im = resultBank() ? B_IM : A_IM;
        for (size_t k = 0; k < s.size(); k++) {
            h2f_[(re + 4 * k) / 4] = (uint32_t)s[k].re & 0x3FFFF;
            h2f_[(im + 4 * k) / 4] = (uint32_t)s[k].im & 0x3FFFF;
        }
    }
    static int32_t sx18(uint32_t w) { int32_t v = w & 0x3FFFF; if (v & 0x20000) v -= 0x40000; return v; }

private:
    int fd_ = -1;
    volatile uint32_t* lw_ = nullptr;      // volatile: the compiler must really read/write the hardware
    volatile uint32_t* h2f_ = nullptr;
    uint32_t prog_len_ = 0;
};
