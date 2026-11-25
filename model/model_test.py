## Quick program to test the Grover model implementation against Qiskit Aer simulator, Just a sanity check

import math
import numpy as np
from qiskit import QuantumCircuit
from qiskit_aer import AerSimulator


INV_SQRT2 = 1.0 / math.sqrt(2.0)

H_MAT = np.array([[INV_SQRT2, INV_SQRT2], [INV_SQRT2, -INV_SQRT2]], dtype=np.complex128)
X_MAT = np.array([[0.0, 1.0], [1.0, 0.0]], dtype=np.complex128)
Z_MAT = np.array([[1.0, 0.0], [0.0, -1.0]], dtype=np.complex128)
MZ_MAT = np.array([[-1.0, 0.0], [0.0, 1.0]], dtype=np.complex128)


class FloatStateSim:
    def __init__(self, n_qubits: int):
        self.n = n_qubits
        self.dim = 1 << n_qubits
        self.state = np.zeros(self.dim, dtype=np.complex128)
        self.state[0] = 1.0 + 0.0j

    def apply_1q(self, mat: np.ndarray, target: int, ctrl_mask: int = 0, ctrl_val: int = 0):
        nxt = self.state.copy()
        lower_mask = (1 << target) - 1
        bit_t = 1 << target
        for i in range(self.dim >> 1):
            low = i & lower_mask
            high = i & ~lower_mask
            idx0 = (high << 1) | low
            idx1 = idx0 | bit_t
            if (idx0 & ctrl_mask) == ctrl_val:
                a0, a1 = self.state[idx0], self.state[idx1]
                nxt[idx0] = mat[0, 0] * a0 + mat[0, 1] * a1
                nxt[idx1] = mat[1, 0] * a0 + mat[1, 1] * a1
        self.state = nxt

    def h_all(self):
        for q in range(self.n):
            self.apply_1q(H_MAT, q)

    def mc_z(self, target: int, ctrl_mask: int, ctrl_val: int, minus: bool = False):
        mat = MZ_MAT if minus else Z_MAT
        self.apply_1q(mat, target, ctrl_mask=ctrl_mask, ctrl_val=ctrl_val)


def run_grover_3q(marked: int, iterations: int = 2) -> np.ndarray:
    n = 3
    sim = FloatStateSim(n)
    sim.h_all()

    all_mask = (1 << n) - 1
    target = 0
    ctrl_mask = all_mask & ~(1 << target)
    marked_ctrl_val = marked & ctrl_mask
    marked_target_bit = (marked >> target) & 1

    for _ in range(iterations):
        # Oracle: flip sign of |marked> using Z if target bit is 1, else -Z
        sim.mc_z(target=target, ctrl_mask=ctrl_mask, ctrl_val=marked_ctrl_val,
                 minus=(marked_target_bit == 0))

        # Diffusion: H^n -> multi-controlled -Z on |000> -> H^n
        sim.h_all()
        sim.mc_z(target=target, ctrl_mask=ctrl_mask, ctrl_val=0, minus=True)
        sim.h_all()

    return np.abs(sim.state) ** 2


def run_aer_grover_3q(marked: int, iterations: int = 2) -> np.ndarray:
    n = 3
    qc = QuantumCircuit(n)
    qc.h(range(n))

    controls = [q for q in range(n) if q != 0]
    for _ in range(iterations):
#        Oracle for |marked> in little-endian (qubit j is bit j of `marked`)
        zero_bits = [q for q in range(n) if ((marked >> q) & 1) == 0]
        for q in zero_bits:
            qc.x(q)
        qc.mcp(math.pi, controls, 0)
        for q in zero_bits:
            qc.x(q)

        # Diffusion around |000>
        qc.h(range(n))
        qc.x(range(n))
        qc.mcp(math.pi, controls, 0)
        qc.x(range(n))
        qc.h(range(n))

    qc.save_statevector()
    sim = AerSimulator(method="statevector")
    result = sim.run(qc).result()
    sv = np.asarray(result.get_statevector(qc))
    return np.abs(sv) ** 2


if __name__ == "__main__":
    for marked_state in range(8):
        p_model = run_grover_3q(marked_state, iterations=2)
        p_aer = run_aer_grover_3q(marked_state, iterations=2)
        max_diff = np.max(np.abs(p_model - p_aer))
        print(f"Marked={marked_state} | max |P_model - P_aer| = {max_diff:.2e} | "
              f"P(marked)={p_model[marked_state]:.4f}")