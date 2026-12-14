// fixed_model.hpp  --  the numbers contract + a bit-accurate model of the whole machine
// Everything here mirrors the hardware exactly: Q2.16 numbers in 18-bit range, round half up,
#pragma once
#include <cstdint>
#include <cmath>
#include <string>
#include <vector>

struct AmpFix { int32_t re = 0, im = 0; bool operator==(const AmpFix& o) const { return re == o.re && im == o.im; } };
struct MatrixFix { AmpFix u00, u01, u10, u11; };

constexpr int N_MAX = 11;
constexpr int32_t FIX_ONE = 65536;
constexpr int64_t SAT_HI = 131071, SAT_LO = -131072;

inline int32_t toFix(double x) { return (int32_t)std::llround(x * 65536.0); }

// ---------------- standard gates (table slots) ----------------
enum Slot { SLOT_I = 0, SLOT_H = 1, SLOT_X = 2, SLOT_Y = 3, SLOT_Z = 4, SLOT_S = 5, SLOT_T = 6, SLOT_NEGZ = 7 };
inline MatrixFix standardMatrix(int slot) {
    const int32_t one = toFix(1.0), h = toFix(1.0 / std::sqrt(2.0));
    switch (slot) {
        case SLOT_I:    return {{one,0},{0,0},{0,0},{one,0}};
        case SLOT_H:    return {{h,0},{h,0},{h,0},{-h,0}};
        case SLOT_X:    return {{0,0},{one,0},{one,0},{0,0}};
        case SLOT_Y:    return {{0,0},{0,-one},{0,one},{0,0}};
        case SLOT_Z:    return {{one,0},{0,0},{0,0},{-one,0}};
        case SLOT_S:    return {{one,0},{0,0},{0,0},{0,one}};
        case SLOT_T:    return {{one,0},{0,0},{0,0},{h,h}};
        default:        return {{-one,0},{0,0},{0,0},{one,0}};   // NEG_Z = diag(-1, +1)
    }
}

// ---------------- instruction format (64 bits) ----------------
enum Op { OP_NOP = 0, OP_INIT = 1, OP_APPLY = 2, OP_HALT = 3 };
inline uint64_t encode(uint64_t op, uint64_t mid, uint64_t t, uint64_t mask, uint64_t val, uint64_t imm) {
    return op << 60 | mid << 56 | t << 52 | mask << 36 | val << 20 | imm;   // 64-bit casts before shifting
}
inline uint64_t iNOP()                       { return encode(OP_NOP, 0, 0, 0, 0, 0); }
inline uint64_t iHALT()                      { return encode(OP_HALT, 0, 0, 0, 0, 0); }
inline uint64_t iINIT(uint32_t basis)        { return encode(OP_INIT, 0, 0, 0, 0, basis); }
inline uint64_t iAPPLY(int slot, int target, uint32_t mask = 0, uint32_t val = 0) { return encode(OP_APPLY, slot, target, mask, val, 0); }

// ---------------- the math ----------------
inline int64_t roundShift(int64_t a) { return (a + 32768) >> 16; }                    // arithmetic shift, round half up
inline int64_t satClamp(int64_t v, bool& s) { if (v > SAT_HI) { s = true; return SAT_HI; } if (v < SAT_LO) { s = true; return SAT_LO; } return v; }

inline void applyPair(const MatrixFix& U, AmpFix a0, AmpFix a1, AmpFix& o0, AmpFix& o1, bool& s) {
    auto acc = [&](AmpFix u0, AmpFix u1, int64_t& re, int64_t& im) {
        re = (int64_t)u0.re*a0.re - (int64_t)u0.im*a0.im + (int64_t)u1.re*a1.re - (int64_t)u1.im*a1.im;
        im = (int64_t)u0.re*a0.im + (int64_t)u0.im*a0.re + (int64_t)u1.re*a1.im + (int64_t)u1.im*a1.re;
    };
    int64_t r0, i0, r1, i1; acc(U.u00, U.u01, r0, i0); acc(U.u10, U.u11, r1, i1);
    s = false;
    o0 = { (int32_t)satClamp(roundShift(r0), s), (int32_t)satClamp(roundShift(i0), s) };
    o1 = { (int32_t)satClamp(roundShift(r1), s), (int32_t)satClamp(roundShift(i1), s) };
}
// returns how many pairs had a clamp (what SAT_COUNT counts)
inline int applyGate(std::vector<AmpFix>& st, const MatrixFix& U, int t, int n, uint32_t mask, uint32_t val) {
    std::vector<AmpFix> out = st; int sats = 0;
    for (uint32_t i = 0; i < (1u << (n - 1)); i++) {
        uint32_t low = i & ((1u << t) - 1), high = i >> t;
        uint32_t i0 = (high << (t + 1)) | low, i1 = i0 | (1u << t);
        if ((i0 & mask) == val) { bool s; applyPair(U, st[i0], st[i1], out[i0], out[i1], s); sats += s; }
    }
    st = out; return sats;
}

// ---------------- the sequencer, as a model ----------------
struct ModelState { std::vector<AmpFix> state; int src_bank = 0; };
struct ModelResult { int err = 0; int err_pc = 0; int gates = 0; int sat = 0; };

// One START. Updates ms (state and src_bank persist between runs, exactly like the hardware).
inline ModelResult modelRun(ModelState& ms, int n, const std::vector<uint64_t>& prog, int prog_len, const std::vector<MatrixFix>& table) {
    ModelResult r;
    if (n == 0 || n > N_MAX) { r.err = 5; return r; }
    for (int pc = 0;; pc++) {
        if (pc >= prog_len || pc >= 1024) { r.err = 6; r.err_pc = pc; return r; }
        uint64_t w = pc < (int)prog.size() ? prog[pc] : 0;               // unwritten memory reads as 0 = NOP
        int op = w >> 60, mid = (w >> 56) & 15, t = (w >> 52) & 15;
        uint32_t mask = (w >> 36) & 0xFFFF, val = (w >> 20) & 0xFFFF, imm = w & 0xFFFFF;
        if (op == OP_NOP) continue;
        if (op == OP_HALT) return r;
        if (op == OP_INIT) {
            if (imm >= (1u << n)) { r.err = 7; r.err_pc = pc; return r; }
            ms.state.assign(1u << n, AmpFix{}); ms.state[imm] = {FIX_ONE, 0};
        } else if (op == OP_APPLY) {
            int code = 0;
            if (t >= n) code = 2;
            else if ((mask >> t) & 1) code = 3;
            else if ((mask >> n) != 0 || (val & ~mask & 0xFFFF) != 0) code = 4;
            if (code) { r.err = code; r.err_pc = pc; return r; }
            r.sat += applyGate(ms.state, table[mid], t, n, mask, val); r.gates++; ms.src_bank ^= 1;
        } else { r.err = 1; r.err_pc = pc; return r; }
    }
}

// cycle count for a successful program (measured in simulation, matches exactly):
//   HALT 4, NOP 4, INIT 4 + 2^n, APPLY 2^n + 17
inline uint32_t predictCycles(int n, const std::vector<uint64_t>& prog, int prog_len) {
    uint32_t c = 0;
    for (int pc = 0; pc < prog_len && pc < (int)prog.size(); pc++) {
        int op = prog[pc] >> 60;
        if (op == OP_NOP) c += 4;
        else if (op == OP_INIT) c += 4 + (1u << n);
        else if (op == OP_APPLY) c += (1u << n) + 17;
        else if (op == OP_HALT) { c += 4; break; }
    }
    return c;
}
