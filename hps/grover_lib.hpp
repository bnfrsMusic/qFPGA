// grover_lib.hpp
// circuit API, compiler and Grover's algorithm
//
//   Circuit    a list of gates with friendly helpers: h(q), x(q), cx(c,t), ccx(a,b,t), mcz({..},t) ...
//   compile()  turns a Circuit into 64-bit instruction words plus the 16-entry matrix table
//   grover*    the Grover circuit builder, the best number of rounds, and the ideal success chance
//
#pragma once
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <string>
#include <vector>
#include "fixed_model.hpp"

// ---------------------------------------------------------------------------------------------
// Circuit
// ---------------------------------------------------------------------------------------------
struct GateOp {
    int      slot;// 0..7 standard matrix, or -1 = a custom matrix
    int      custom;// index into the custom list when slot == -1
    int      target;
    uint32_t mask; // control qubits (one bit each)
    uint32_t val; // value the controls must have
};

class Circuit {
public:
    explicit Circuit(int n) : n_(n), has_init_(true), init_basis_(0) {
        if (n < 1 || n > N_MAX) throw std::invalid_argument("qubit count must be 1.." + std::to_string(N_MAX));
    }
    int qubits() const { return n_; }

    // start state: |basis>  (default |0...0>).  noInit() = use whatever state host loaded.
    Circuit& init(uint32_t basis) { has_init_ = true; init_basis_ = basis; return *this; }
    Circuit& noInit() { has_init_ = false; return *this; }

    //single-qubit gates
    Circuit& i(int q) { return add(SLOT_I, q, 0, 0); }
    Circuit& h(int q) { return add(SLOT_H, q, 0, 0); }
    Circuit& x(int q) { return add(SLOT_X, q, 0, 0); }
    Circuit& y(int q) { return add(SLOT_Y, q, 0, 0); }
    Circuit& z(int q) { return add(SLOT_Z, q, 0, 0); }
    Circuit& s(int q) { return add(SLOT_S, q, 0, 0); }
    Circuit& t(int q) { return add(SLOT_T, q, 0, 0); }
    // controlled gates (controls must all be 1)
    Circuit& cx(int c, int t_) { return add(SLOT_X, t_, bit(c), bit(c)); }
    Circuit& cz(int c, int t_) { return add(SLOT_Z, t_, bit(c), bit(c)); }
    Circuit& ccx(int c1, int c2, int t_) { return add(SLOT_X, t_, bit(c1) | bit(c2), bit(c1) | bit(c2)); }
    Circuit& mcx(const std::vector<int>& c, int t_) { uint32_t m = maskOf(c); return add(SLOT_X, t_, m, m); }
    Circuit& mcz(const std::vector<int>& c, int t_) { uint32_t m = maskOf(c); return add(SLOT_Z, t_, m, m); }
    // the general form: any standard slot, any control mask and required values (controlled-on-zero too)
    Circuit& apply(int slot, int target, uint32_t mask, uint32_t val) { return add(slot, target, mask, val); }
    // any 2x2 matrix, for example a rotation (up to 8 different custom matrices per circuit)
    Circuit& custom(const MatrixFix& m, int target, uint32_t mask = 0, uint32_t val = 0) {
        check(target, mask, val);
        GateOp g; g.slot = -1; g.custom = (int)customs_.size(); g.target = target; g.mask = mask; g.val = val;
        customs_.push_back(m); ops_.push_back(g); return *this;
    }

    const std::vector<GateOp>& ops() const { return ops_; }
    const std::vector<MatrixFix>& customs() const { return customs_; }
    bool hasInit() const { return has_init_; }
    uint32_t initBasis() const { return init_basis_; }

private:
    int n_; bool has_init_; uint32_t init_basis_;
    std::vector<GateOp> ops_; std::vector<MatrixFix> customs_;

    static uint32_t bit(int q) { return 1u << q; }
    uint32_t maskOf(const std::vector<int>& c) const { uint32_t m = 0; for (size_t k = 0; k < c.size(); k++) { range(c[k]); m |= bit(c[k]); } return m; }
    void range(int q) const { if (q < 0 || q >= n_) throw std::invalid_argument("qubit " + std::to_string(q) + " is outside 0.." + std::to_string(n_ - 1)); }
    void check(int target, uint32_t mask, uint32_t val) const {
        range(target);
        if (mask >> n_) throw std::invalid_argument("control mask has bits at or above n");
        if (mask & bit(target)) throw std::invalid_argument("a qubit cannot control itself");
        if (val & ~mask) throw std::invalid_argument("control value has bits outside the mask");
    }
    Circuit& add(int slot, int target, uint32_t mask, uint32_t val) {
        if (slot < 0 || slot > 7) throw std::invalid_argument("standard slot must be 0..7");
        check(target, mask, val);
        GateOp g; g.slot = slot; g.custom = -1; g.target = target; g.mask = mask; g.val = val;
        ops_.push_back(g); return *this;
    }
};

// ---------------------------------------------------------------------------------------------
// Compiler: Circuit -> instruction words + matrix table
// ---------------------------------------------------------------------------------------------
struct Compiled {
    int n;
    std::vector<uint64_t> words;       // the program: [INIT] gates... HALT
    std::vector<MatrixFix> table;      // 16 entries: 0..7 standard gates, 8..15 custom matrices (identity if unused)
};

inline Compiled compile(const Circuit& c) {
    Compiled out; out.n = c.qubits();
    for (int s = 0; s < 8; s++) out.table.push_back(standardMatrix(s));
    for (int s = 8; s < 16; s++) out.table.push_back(standardMatrix(SLOT_I));
    std::vector<int> slotOfCustom;                         // custom index -> table slot (equal matrices share a slot)
    int nextFree = 8;
    for (size_t k = 0; k < c.customs().size(); k++) {
        const MatrixFix& m = c.customs()[k]; int found = -1;
        for (int s = 8; s < nextFree; s++) {
            const MatrixFix& o = out.table[s];
            if (o.u00 == m.u00 && o.u01 == m.u01 && o.u10 == m.u10 && o.u11 == m.u11) { found = s; break; }
        }
        if (found < 0) { if (nextFree > 15) throw std::runtime_error("more than 8 different custom matrices"); out.table[nextFree] = m; found = nextFree++; }
        slotOfCustom.push_back(found);
    }
    if (c.hasInit()) {
        if (c.initBasis() >= (1u << c.qubits())) throw std::invalid_argument("init basis state does not fit in n qubits");
        out.words.push_back(iINIT(c.initBasis()));
    }
    for (size_t k = 0; k < c.ops().size(); k++) {
        const GateOp& g = c.ops()[k];
        int slot = g.slot >= 0 ? g.slot : slotOfCustom[g.custom];
        out.words.push_back(iAPPLY(slot, g.target, g.mask, g.val));
    }
    out.words.push_back(iHALT());
    if (out.words.size() > 1024) throw std::runtime_error("program is longer than the 1024-instruction memory");
    return out;
}

// ---------------------------------------------------------------------------------------------
// Grover's algorithm
// ---------------------------------------------------------------------------------------------
const double GROVER_PI = 3.14159265358979323846;//hardcoded pi

// angle theta with sin(theta) = 1/sqrt(N)
inline double groverTheta(int n) { return std::asin(1.0 / std::sqrt(std::ldexp(1.0, n))); }
// best number of rounds: round(pi / (4 theta) - 1/2).   n=2:1  n=3:2  n=4:3  n=8:12  n=11:35
inline int groverRounds(int n) { return (int)std::lround(GROVER_PI / (4.0 * groverTheta(n)) - 0.5); }
// success chance of an ideal (exact arithmetic) Grover search after `rounds` rounds
inline double groverIdeal(int n, int rounds) { double s = std::sin((2 * rounds + 1) * groverTheta(n)); return s * s; }

//One Grover round
//oracle: sign flip of the marked state = Z (or -Z) on the top qubit, controlled by all other qubits
//diffusion: H on all, sign flip of |0...0> (-Z controlled on zero), H on all
inline void groverOracle(Circuit& c, uint32_t marked) {
    int n = c.qubits(), t = n - 1;
    uint32_t others = ((1u << n) - 1) & ~(1u << t);
    c.apply(((marked >> t) & 1) ? SLOT_Z : SLOT_NEGZ, t, others, marked & others);
}
inline void groverDiffusion(Circuit& c) {
    int n = c.qubits(), t = n - 1;
    uint32_t others = ((1u << n) - 1) & ~(1u << t);
    for (int q = 0; q < n; q++) c.h(q);
    c.apply(SLOT_NEGZ, t, others, 0);
    for (int q = 0; q < n; q++) c.h(q);
}
inline Circuit groverCircuit(int n, uint32_t marked, int rounds) {
    if (n < 2) throw std::invalid_argument("Grover needs at least 2 qubits");
    if (marked >= (1u << n)) throw std::invalid_argument("marked item does not fit in n qubits");
    Circuit c(n); c.init(0);
    for (int q = 0; q < n; q++) c.h(q);
    for (int r = 0; r < rounds; r++) { groverOracle(c, marked); groverDiffusion(c); }
    return c;
}
