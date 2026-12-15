// grover.cpp
//
//to compile: g++ -O1 -std=c++11 -Wall -o grover grover.cpp
//Examples:
//./grover --n 4 --marked 11 --shots 1000     one search, histogram, cycle count
//./grover --n 3 --all                        every marked item for n=3, one row each
//./grover --n 4 --marked 5 --overshoot       success chance vs number of rounds (too many rounds is worse)
//./grover --scale 11                         n = 2..11, best rounds each, timing table
// Options:  --rounds R   --seed S   --model (no hardware: use the bit-accurate model only)
//           --dump N MARKED ROUNDS   print the program as hex words and exit (for checking the compiler)
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <random>
#include <string>
#include <vector>
#include <algorithm>
#include "fpga_device.hpp"
#include "grover_lib.hpp"

typedef std::chrono::steady_clock Clock;
static double msSince(Clock::time_point t0) { return std::chrono::duration<double, std::milli>(Clock::now() - t0).count(); }

struct Outcome {
    std::vector<AmpFix> state;
    uint32_t cycles, gates, sat;
    bool exact;          // hardware state and counters equal the bit-accurate model
    double wall_ms;      // time on the ARM around run() and the state read-back
    Outcome() : cycles(0), gates(0), sat(0), exact(false), wall_ms(0) {}
};

// Run a compiled circuit on the FPGA (dev != NULL) or only in the model (dev == NULL).
// The model always runs too, so every hardware result is checked bit for bit.
static Outcome execute(FpgaDevice* dev, const Compiled& cp) {
    Outcome o; int n = cp.n; int len = (int)cp.words.size();
    ModelState ms; ms.state.assign(1u << n, AmpFix());
    ModelResult mr = modelRun(ms, n, cp.words, len, cp.table);
    if (mr.err) throw std::runtime_error("the model rejected the program (error " + std::to_string(mr.err) + ")");
    if (!dev) { o.state = ms.state; o.cycles = predictCycles(n, cp.words, len); o.gates = mr.gates; o.sat = mr.sat; o.exact = true; return o; }
    dev->reset();
    for (int s = 0; s < 16; s++) dev->loadMatrix(s, cp.table[s]);
    dev->loadProgram(cp.words);
    Clock::time_point t0 = Clock::now();
    RunResult r = dev->run(n);
    if (r.timeout || r.err) throw std::runtime_error("hardware stopped with error code " + std::to_string(r.err) + " at instruction " + std::to_string(r.err_pc));
    o.state = dev->readState(n);
    o.wall_ms = msSince(t0);
    o.cycles = r.cycles; o.gates = r.gates; o.sat = r.sat;
    o.exact = (o.state == ms.state) && (int)r.gates == mr.gates && (int)r.sat == mr.sat;
    return o;
}

static std::vector<double> probabilities(const std::vector<AmpFix>& s, double& sum) {
    // sum is reported BEFORE normalising, so the fixed-point rounding drift stays visible;
    // the returned probabilities are divided by it so they add up to exactly 1.
    std::vector<double> p(s.size()); sum = 0;
    for (size_t k = 0; k < s.size(); k++) { double re = s[k].re / 65536.0, im = s[k].im / 65536.0; p[k] = re * re + im * im; sum += p[k]; }
    for (size_t k = 0; k < p.size(); k++) p[k] /= sum;
    return p;
}
static std::string bits(uint32_t v, int n) { std::string s; for (int q = n - 1; q >= 0; q--) s += ((v >> q) & 1) ? '1' : '0'; return s; }
static std::string bar(double frac, int width) { int k = (int)(frac * width + 0.5); return std::string(k < 0 ? 0 : k, '#'); }

struct Options {
    int n; long marked; int shots; int rounds; unsigned seed;
    bool model, all, overshoot, dump; int scale; int dn, dr; long dm;
    Options() : n(4), marked(-1), shots(1000), rounds(-1), seed(1), model(false), all(false), overshoot(false), dump(false), scale(0), dn(0), dr(0), dm(0) {}
};

static void singleRun(FpgaDevice* dev, const Options& op, std::mt19937& rng) {
    int n = op.n; uint32_t marked = op.marked >= 0 ? (uint32_t)op.marked : (uint32_t)(rng() % (1u << n));
    int rounds = op.rounds >= 0 ? op.rounds : groverRounds(n);
    Compiled cp = compile(groverCircuit(n, marked, rounds));//compile into instruction words and matrix table
    
    Outcome o = execute(dev, cp);//run on fpga
    double sum; std::vector<double> p = probabilities(o.state, sum);
    size_t best = (size_t)(std::max_element(p.begin(), p.end()) - p.begin());


    //print out the results
    std::printf("Grover search: n = %d (%u items), marked = %u (%s), rounds = %d\n", n, 1u << n, marked, bits(marked, n).c_str(), rounds);
    std::printf("Program      : %zu instructions, %u gates run, %u clamp events\n", cp.words.size(), o.gates, o.sat);
    std::printf("%s: %u cycles = %.1f us at 50 MHz", dev ? "FPGA        " : "Model (est.)", o.cycles, o.cycles * 0.02);
    if (dev) std::printf("   (ARM wall time for run + read-back: %.2f ms)", o.wall_ms);
    std::printf("\nExact success: %.4f   ideal %.4f   %s\n", p[marked], groverIdeal(n, rounds),
                o.exact ? (dev ? "hardware state is bit-exact with the model" : "model only") : "MISMATCH with the model");
    std::printf("Probability sum before normalising: %.4f (fixed-point rounding drift %+.4f)\n", sum, sum - 1.0);
    std::mt19937 srng(op.seed); std::discrete_distribution<int> dist(p.begin(), p.end());
    std::vector<int> count(p.size(), 0); for (int s = 0; s < op.shots; s++) count[dist(srng)]++;
    std::printf("Shots: %d, most frequent outcome %zu (%s), marked found %d times (%.1f%%)\n\n", op.shots, best, bits((uint32_t)best, n).c_str(), count[marked], 100.0 * count[marked] / op.shots);
    std::vector<size_t> order(p.size()); for (size_t k = 0; k < order.size(); k++) order[k] = k;
    if (n > 4) { std::sort(order.begin(), order.end(), [&](size_t a, size_t b) { return count[a] > count[b]; }); order.resize(8); }
    for (size_t k = 0; k < order.size(); k++) { size_t v = order[k];
        std::printf("  %*zu %s %5d  %s%s\n", n > 3 ? 4 : 2, v, bits((uint32_t)v, n).c_str(), count[v], bar((double)count[v] / op.shots, 40).c_str(), v == marked ? "  <- marked" : ""); }
    if (n > 4) std::printf("  (top 8 of %u outcomes shown)\n", 1u << n);
}

//Run every marked item for n qubits, print a table of success chances and cycle counts
static int allMarked(FpgaDevice* dev, const Options& op) {
    int n = op.n, rounds = op.rounds >= 0 ? op.rounds : groverRounds(n); int bad = 0; double minP = 1;
    std::printf("n = %d, rounds = %d, ideal success %.4f\n  marked  bits   exact P   |P-ideal|  bit-exact  cycles\n", n, rounds, groverIdeal(n, rounds));
    for (uint32_t m = 0; m < (1u << n); m++) {
        Outcome o = execute(dev, compile(groverCircuit(n, m, rounds)));
        double sum; std::vector<double> p = probabilities(o.state, sum); minP = std::min(minP, p[m]);
        size_t best = (size_t)(std::max_element(p.begin(), p.end()) - p.begin());
        if (!o.exact || best != m) bad++;
        std::printf("  %5u  %s  %.4f   %.4f     %s       %u\n", m, bits(m, n).c_str(), p[m], std::fabs(p[m] - groverIdeal(n, rounds)), o.exact ? "yes" : "NO ", o.cycles);
    }
    std::printf("lowest success chance: %.4f   %s\n", minP, bad ? "PROBLEMS FOUND" : "every item found, every run bit-exact");
    return bad != 0;
}

static void overshoot(FpgaDevice* dev, const Options& op, std::mt19937& rng) {
    int n = op.n; uint32_t m = op.marked >= 0 ? (uint32_t)op.marked : (uint32_t)(rng() % (1u << n)); int best = groverRounds(n);
    std::printf("n = %d, marked = %u: success chance for each number of rounds (best = %d)\n  rounds  exact P   ideal\n", n, m, best);
    for (int r = 0; r <= best + 3; r++) {
        Outcome o = execute(dev, compile(groverCircuit(n, m, r))); double sum; std::vector<double> p = probabilities(o.state, sum);
        std::printf("  %5d   %.4f   %.4f  %-40s%s\n", r, p[m], groverIdeal(n, r), bar(p[m], 40).c_str(), r == best ? " <- best" : "");
    }
}

static int scale(FpgaDevice* dev, const Options& op, std::mt19937& rng) {
    int bad = 0;
    std::printf("  n  items  rounds  instrs   exact P   ideal    cycles       time   bit-exact\n");
    for (int n = 2; n <= op.scale; n++) {
        uint32_t m = (uint32_t)(rng() % (1u << n)); int r = groverRounds(n);
        Compiled cp = compile(groverCircuit(n, m, r)); Outcome o = execute(dev, cp);
        double sum; std::vector<double> p = probabilities(o.state, sum); if (!o.exact) bad++;
        std::printf("  %2d  %5u  %5d  %6zu   %.4f   %.4f  %9u  %7.2f ms   %s\n", n, 1u << n, r, cp.words.size(), p[m], groverIdeal(n, r), o.cycles, o.cycles * 0.00002, o.exact ? "yes" : "NO");
    }
    return bad != 0;
}

int main(int argc, char** argv) {
    Options op;
    for (int i = 1; i < argc; i++) {
        std::string a = argv[i]; bool more = i + 1 < argc;
        if (a == "--n" && more) op.n = atoi(argv[++i]);
        else if (a == "--marked" && more) op.marked = atol(argv[++i]);
        else if (a == "--shots" && more) op.shots = atoi(argv[++i]);
        else if (a == "--rounds" && more) op.rounds = atoi(argv[++i]);
        else if (a == "--seed" && more) op.seed = (unsigned)atoi(argv[++i]);
        else if (a == "--scale" && more) op.scale = atoi(argv[++i]);
        else if (a == "--model") op.model = true;
        else if (a == "--all") op.all = true;
        else if (a == "--overshoot") op.overshoot = true;
        else if (a == "--dump" && i + 3 < argc) { op.dump = true; op.dn = atoi(argv[i + 1]); op.dm = atol(argv[i + 2]); op.dr = atoi(argv[i + 3]); i += 3; }
        else { std::fprintf(stderr, "unknown or incomplete option: %s\n(see the top of grover.cpp)\n", a.c_str()); return 2; }
    }
    try {
        if (op.dump) { Compiled cp = compile(groverCircuit(op.dn, (uint32_t)op.dm, op.dr)); for (size_t k = 0; k < cp.words.size(); k++) std::printf("%016llx\n", (unsigned long long)cp.words[k]); return 0; }
        if (op.n < 2 || op.n > N_MAX) { std::fprintf(stderr, "--n must be 2..%d\n", N_MAX); return 2; }
        FpgaDevice* dev = NULL; if (!op.model) dev = new FpgaDevice();
        std::mt19937 rng(op.seed); int rc = 0;
        if (op.scale) rc = scale(dev, op, rng);
        else if (op.all) rc = allMarked(dev, op);
        else if (op.overshoot) overshoot(dev, op, rng);
        else singleRun(dev, op, rng);
        delete dev; return rc;
    } catch (const std::exception& e) { std::fprintf(stderr, "ERROR: %s\n", e.what()); return 2; }
}
