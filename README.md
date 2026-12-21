# qFPGA

**A hardware quantum state simulator built on the Terasic DE10-Standard Cyclone V SoC.**

qFPGA uses the ARM processor to prepare circuits and the FPGA to process each quantum gate. The FPGA reads pairs of amplitudes from on-chip memory, applies a 2 × 2 complex gate matrix, and writes the results into a second memory bank.

The project includes:

- An 18-bit fixed-point quantum state model.
- A pipelined SystemVerilog gate engine.
- Controlled gates, address generation, and ping-pong state memory.
- FPGA instruction memory and a sequencer.
- C++ drivers for the HPS-to-FPGA bridges.
- Grover search programs from 2 to 11 qubits.
- Quartus project files. A generated FPGA bitstream stays outside source control.

![Platform](https://img.shields.io/badge/Platform-DE10--Standard-blue)
![FPGA](https://img.shields.io/badge/FPGA-Cyclone%20V%20SoC-blue)
![Language](https://img.shields.io/badge/RTL-SystemVerilog-purple)
![Software](https://img.shields.io/badge/Software-C%2B%2B11-orange)

---

## What This Project Does

A quantum state is stored as a list of complex amplitudes.

For `n` qubits, there are `2^n` amplitudes. Each amplitude has a real part and an imaginary part. Qubit `0` is the lowest bit of the state index.

Example:

```text
n = 3
state[0] = amplitude of |000>
state[5] = amplitude of |101>
```

The ARM side builds a circuit and sends it to the FPGA.

The FPGA:

1. Fetches each gate instruction.
2. Finds every pair of amplitudes affected by the target qubit.
3. Reads those amplitudes from one state bank.
4. Applies the selected 2 × 2 complex matrix.
5. Writes the new amplitudes into the other state bank.
6. Swaps the source and destination banks.

This lets the ARM act as the project manager. The FPGA acts as the compute engine.

---

## System Architecture

```mermaid
flowchart LR
    A["ARM HPS<br/>Circuit API and compiler"] --> B["Lightweight bridge<br/>Control and status"]
    A --> C["HPS-to-FPGA bridge<br/>Program and state memory"]
    B --> D["CSR and matrix table"]
    C --> E["Instruction memory"]
    C --> F["State memory banks"]
    D --> G["Sequencer"]
    E --> G
    G --> H["Address generator"]
    H --> I["Gate engine"]
    F <--> I
    I --> F
```

The HPS and FPGA communicate through memory-mapped bridges.

The lightweight bridge holds control registers, status counters, and the gate matrix table.

The heavy HPS-to-FPGA bridge exposes instruction memory and the state-vector memory window.

---

## Number Format

qFPGA uses Q2.16 fixed-point numbers.

- Real and imaginary values use 18 signed bits.
- The stored value is divided by `65536`.
- `65536` represents `1.0`.
- `46341` represents approximately `1 / sqrt(2)`.
- Values range from `-2.0` to nearly `+2.0`.

The gate engine:

1. Multiplies 18-bit signed values.
2. Produces 36-bit products.
3. Adds the complex product terms.
4. Adds a rounding bias.
5. Shifts by 16 fractional bits.
6. Saturates values outside the 18-bit range.
7. Records clamp events.

The fixed-point model follows the same rules as the hardware.

---

## Major Components

### Gate Engine

The gate engine is in [rtl/gateEngine.sv](rtl/gateEngine.sv).

It applies one pair of amplitudes per pipeline item. Its pipeline registers:

1. Input amplitudes, coefficients, address tag, and bypass flag.
2. The 16 signed 18 × 18 multiplications.
3. Partial sums for each real and imaginary component.
4. Rounded and saturated output values.

The engine is separate from memory. This makes its arithmetic easier to test by itself.

### Address Generator

The address generator is in [rtl/addressGen.sv](rtl/addressGen.sv).

For target qubit `t`, it creates the pair:

```text
idx0 = i with a zero inserted at bit t
idx1 = idx0 with bit t set
```

It also checks the control mask and control value for each pair.

### State Memory and Ping-Pong Banks

The state memory uses two copies:

- Bank A
- Bank B

Each bank stores real and imaginary values in separate memory blocks.

The sweeper reads from the source bank. It writes the results to the destination bank. After a gate finishes, the banks swap roles.

This design avoids read and write collisions. It also keeps the host bridge and FPGA memory access separate.

[rtl/bankPorts.sv](rtl/bankPorts.sv) routes reads and writes to the correct bank.

[rtl/sweeper.sv](rtl/sweeper.sv) controls one complete gate sweep.

### Sequencer

The sequencer is in [rtl/sequencer.sv](rtl/sequencer.sv).

It reads 64-bit instructions and runs them as a small program:

```text
INIT_BASIS
APPLY_1Q
APPLY_1Q
HALT
```

It also checks instruction fields and reports invalid programs.

Supported instruction opcodes are:

| Opcode | Action |
|---:|---|
| `0` | NOP |
| `1` | Initialize one basis state |
| `2` | Apply one-qubit or controlled gate |
| `3` | HALT |

### Control and Status Registers

[rtl/csr.sv](rtl/csr.sv) provides the FPGA dashboard.

The main registers include:

| Register | Purpose |
|---|---|
| `ID_VERSION` | Confirms that the FPGA bridge is connected |
| `CONTROL` | Starts a run or resets the state |
| `STATUS` | Reports busy, done, and error state |
| `N_QUBITS` | Sets the active state size |
| `PROG_LEN` | Sets the program length |
| `CYCLE_COUNT` | Counts execution cycles |
| `GATE_COUNT` | Counts completed gates |
| `SAT_COUNT` | Counts clamped output values |
| `ERR_CODE` | Reports instruction errors |
| `MATRIX_TABLE` | Stores 16 user-loadable gate matrices |

### Matrix Table

The hardware contains 16 matrix slots.

The C++ software loads standard matrices for:

- Identity
- Hadamard
- X
- Y
- Z
- S
- T
- Minus Z

CNOT, CZ, Toffoli, and controlled-on-zero gates use the same matrix engine with control fields.

---

## C++ Software

The ARM software is in [hps/](hps).

### FPGA Device Interface

[hps/fpga_device.hpp](hps/fpga_device.hpp) is the hardware driver.

It:

- Maps `/dev/mem`.
- Loads gate matrices.
- Reads and writes instruction memory.
- Starts runs.
- Polls the status register.
- Reads the final state vector.
- Sign-extends 18-bit values.

The pointer variables are marked `volatile`. This forces the compiler to read status values instead of caching them.

### Fixed-Point Model

[hps/fixed_model.hpp](hps/fixed_model.hpp) mirrors the hardware arithmetic.

It includes:

- Q2.16 conversion.
- Complex pair multiplication.
- Round-half-up behavior.
- Saturation.
- Gate sweeping.
- Program execution.
- Cycle prediction.

The model is a reference for the real FPGA output.

### Circuit Compiler

[hps/grover_lib.hpp](hps/grover_lib.hpp) provides:

- A small circuit API.
- Single-qubit and controlled gates.
- Custom matrix support.
- 64-bit instruction encoding.
- Grover circuit construction.
- Ideal success probability calculations.

### Grover Application

[hps/grover.cpp](hps/grover.cpp) is the main demonstration program.

It can:

- Run one marked-item search.
- Test every marked item.
- Show an overshoot comparison.
- Scale across multiple qubit counts.
- Print program words.
- Model the circuit without hardware.

Common commands:

```bash
g++ -O1 -std=c++11 -Wall -o grover hps/grover.cpp

./grover --n 4 --marked 11 --shots 1000
./grover --n 3 --all
./grover --n 4 --marked 5 --overshoot
./grover --scale 11
./grover --model --n 4 --marked 11
```

---

## Python Reference Model

[model/model_test.py](model/model_test.py) compares a NumPy quantum model with Qiskit Aer.

It checks the 3-qubit Grover circuit for every possible marked state.

The model uses NumPy complex numbers. Aer gives a separate statevector reference. This catches qubit-order and oracle mistakes.

Run it with:

```bash
python model/model_test.py
```

The environment needs NumPy, Qiskit, and Qiskit Aer.

---

## Repository Layout

```text
qFPGA/
├── README.md
├── model/
│   └── model_test.py
├── rtl/
│   ├── addressGen.sv
│   ├── bankPorts.sv
│   ├── csr.sv
│   ├── gateEngine.sv
│   ├── sequencer.sv
│   ├── sweeper.sv
│   └── tb.sv
├── hps/
│   ├── fixed_model.hpp
│   ├── fpga_device.hpp
│   ├── grover_lib.hpp
│   ├── grover.cpp
│   ├── step2.cpp
│   ├── step3.cpp
│   └── test_lwh2f.cpp
└── quartus/
    ├── DE10_Standard_GHRD.qpf
    ├── DE10_Standard_GHRD.sdc
    ├── DE10_Standard_GHRD.v
    ├── soc_system.qsys
    └── output_files/
```

---

## How It Works

### 1. Prepare the circuit

The C++ circuit API creates quantum gates. The compiler packs each gate into a 64-bit instruction.

### 2. Load the design

The ARM loads:

- The standard gate matrices.
- The compiled instruction list.
- The active qubit count.
- The program length.

### 3. Initialize the state

An `INIT_BASIS` instruction writes amplitude `65536` to the selected basis state.

It writes zero to every other state.

### 4. Run each gate

The sequencer reads the next instruction.

The address generator visits every pair for the target qubit.

The gate engine applies the matrix.

The result is written into the destination bank.

### 5. Read the result

The final `DONE` state becomes visible to the ARM.

The driver reads the current state bank and converts the fixed-point values to real amplitudes.

The probability of state `k` is:

```text
probability[k] = (real[k] / 65536)^2 + (imaginary[k] / 65536)^2
```

---

## Grover Search

Grover search marks the correct answer and boosts its amplitude.

Each round has two stages:

1. **Oracle:** Flip the sign of the marked state.
2. **Diffusion:** Reflect every amplitude around the average and boost the marked state.

The C++ library builds the oracle and diffusion with standard H, Z, and minus-Z matrices.

Typical measured targets:

| Qubits | Items | Recommended rounds | Ideal success |
|---:|---:|---:|---:|
| 2 | 4 | 1 | 100% |
| 3 | 8 | 2 | About 94.5% |
| 4 | 16 | 3 | About 96.1% |

The software normalizes probabilities slightly after fixed-point rounding. It also reports raw probability drift before normalization.

---

## Building the FPGA Project

The checked-in project was built with **Quartus Prime 18.0 Lite Edition**.

Open:

```text
quartus/DE10_Standard_GHRD.qpf
```

Then compile in Quartus Prime.

After a local Quartus build, the generated bitstream is stored at:

```text
quartus/output_files/DE10_Standard_GHRD.sof
```

The project also includes the Platform Designer system in [quartus/soc_system.qsys](quartus/soc_system.qsys).

---

## Running on the Board

The HPS programs use memory-mapped hardware addresses. They should run on the DE10-Standard ARM Linux environment.

Compile for the board:

```bash
g++ -O1 -std=c++11 -Wall -o grover hps/grover.cpp
```

Run a basic bridge test:

```bash
sudo ./test_lwh2f
```

Run the Grover demo:

```bash
sudo ./grover --n 4 --marked 11 --shots 1000
```

Common board checks:

- [hps/step2.cpp](hps/step2.cpp) tests the state RAM window.
- [hps/step3.cpp](hps/step3.cpp) tests an H gate on qubit 0.
- [hps/test_lwh2f.cpp](hps/test_lwh2f.cpp) tests the lightweight bridge.
- [hps/grover.cpp](hps/grover.cpp) runs the complete demonstration.

---

## Verification

The project uses multiple verification levels.

| Level | What is checked |
|---|---|
| Python model | Qiskit comparison and Grover probabilities |
| Fixed-point C++ model | Exact rounding, saturation, and state transitions |
| RTL units | Address generation, memory routing, gate arithmetic, and sequencer behavior |
| RTL integration | Full instruction programs in simulation |
| Board run | Bridge access and fixed-point state output |

The gate engine and simulation files include reset behavior, valid data tracking, and delayed tags.

This makes it possible to compare simulation output, model output, and board output.

---


## Tools

- Intel Quartus Prime Lite 18.0
- Platform Designer
- SystemVerilog
- Questa or ModelSim
- C++11
- GCC
- Python 3
- NumPy
- Qiskit and Qiskit Aer
- Terasic Linux environment

---

## Acknowledgments
I would like to express my special thanks to my project advisor, Dr. Anthony Choi, and to Dr. Anita Bhagat for their guidance and support throughout this project.
