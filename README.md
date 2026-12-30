# Machine-Verified Cauchy–Floquet Bounds, Sparse Floquet-QCQP & Realizable 2D Varactor Metagratings

**Release:** `v1.0.0` (December 30, 2026)  
**Repository:** `https://github.com/kitdev-ai/spacetime-em-floquet-bounds`  
**Interactive Showcase:** [https://floquet.pages.dev](https://floquet.pages.dev) (custom domain: `https://floquet.kitdev.ai`)  
**Paper PDF:** [paper/spacetime_em_floquet_bounds.pdf](paper/spacetime_em_floquet_bounds.pdf) (8 pages, two-column; arXiv source bundle in [paper/arxiv_source.tar.gz](paper/arxiv_source.tar.gz))  
**Licenses:** Code & Lean 4 proofs under Apache-2.0 (`LICENSE` / `LICENSE-APACHE`); manuscript, figures, and documentation under CC-BY-4.0 (`LICENSE-CC-BY-4.0`).

---

## Overview

This repository provides a **100% CPU-reproducible** computational, convex-duality, and standalone **Lean 4.36.0** formal-verification framework resolving when periodic spacetime electromagnetic modulation can—and cannot—surpass classical linear time-invariant (LTI) bandwidth limits (the wavelength-domain **Rozanov bound** $I_{\mathrm{Roz}} \le 2\pi^2$ and the frequency-domain **Bode–Fano limit** $I_{\mathrm{BF}} \le \pi/C$).

### Headline Verified Results (`v1.0.0`)

| Contribution | Exact Audited Result (`results/*.json`) | Independent Verification |
|---|---|---|
| **Cauchy–Floquet Non-Magnetic CW No-Go** | Non-magnetic ($\mu \equiv 1$): $\mu_{\mathrm{eff}} \equiv 1.000000000$ ($\max|\mu_{\mathrm{eff}}-1| = 1.06 \times 10^{-9}$) for all $\Omega d \in [0.01, 20]$; modulated $\mu(t)$ interpolates $\bar{\mu}=2.0 \to \langle\mu^{-1}\rangle^{-1}=1.6$ only as $\Omega d \to \infty$. | Direct FDFD + sub-threshold gain counterexample ($\rho=0.9266, N_{\mathrm{UHP}}=0, \max|S_{00}|=1.1006>1$) proving $|S_{00}|\le 1$ is independent. |
| **4-Regime Cross-Validated Taxonomy** | **1B CW Cooling:** $w_{\mathrm{pump}} \in [-0.00547, -0.00070] < 0$ across `[0.4, 4.0]`. **2P Zero-Pump Pulse:** peak $21.913$ ($1.110\times$), 16-phase avg $14.092$ ($0.714\times < 1$), CW $14.828$ ($0.751\times$), spectral wings up to $5.25$. **3A/3A-hi $R\parallel C(t)$:** $2.715\times / 1.889\times$ and $3.095\times / 2.044\times$ (finite $\Omega=0.25$). **4 Non-Foster:** $4.947\times$ ($I_{\mathrm{net}}=19.78$). | 3-way solvers (FDFD, $D$–$B$ CN-Yee, SBP-RK4), IEEE 1597.1 FSV $\max\mathrm{GDM} \le 0.0206$, energy balance $< 5\times 10^{-15}$, converged `k=640` monodromies, 5-layer audit PASS. |
| **Realistic $4\times/6\times/10\times$ 2D Varactor Metagrating** | Fixed matched load $G_{\mathrm{eff}} = 1.0$, normalized to $\pi$ and $\pi/C_{\mathrm{tot}} = 2.9803$. At $C_{\max}/C_{\min} = 10\times$, smooth **3-harmonic non-binary** beats $\pi$ on **CW carrier (`1.690×`) & CW total (`1.185×`, `+18.4%` vs sinusoid `1.001×`)** while obeying CW Rozanov (`0.992× <= 1`, $\mu_{\mathrm{eff,2D}} = 1.0000000$). | 2D TM modal-Galerkin Bloch–Floquet (825 channels; diffractive check at $\omega=90>\omega_{\mathrm{WR}}=78.54$, bal. $1.11\times 10^{-16}$) vs CN-TD verifier ($\mathrm{GDM} = 0.00380/0.00536$, $\rho=0.1535$, $N_{\mathrm{UHP}}=0$). |
| **Strictly Monotonic 1D & 2D Sparse Floquet-QCQP** | **0% monotonicity violations** across 12-pt 1D atlas ($1.01\times\text{–}1.54\times$ gaps, $+10.82\%$ $K=4$ tightening) and 6-pt 2D atlas ($1.000\times\text{–}1.129\times$ gaps, $+13.48\%$ $K=3$ tightening). | Exact Schur projection, descending warm-start L-BFGS, Gate 4 PASS, $\max w_{\mathrm{pump}} \le 4.8\times 10^{-17}$ at $P_{\max}=0$. |
| **Standalone Lean 4.36.0 Certification (`lean_c19/`)** | **43 audited theorems** (`7,092` build jobs, `0 sorry`, `0 native_decide`, standard axioms only): `StaticLTI` ($\le 0.597$), exact **$n_t=4$ Gaussian-integer DFT** `FloquetQCQP` ($\le 0.611$, `max|eq(E_bg)| = 1.78e-15`), `ChordalClique` ($\le 0.774$), and converged `k=640` $32\times 32$ `LyapunovChampionCert` ($\|M_{\mathrm{true}}x\|_P \le 0.348\|x\|_P$). | Standalone `lakefile.toml` pinning upstream `mathlib` `v4.36.0` + vendored `EMBounds`; verified live via `lake env lean scripts/check_axioms.lean`. |

---

## Quick CPU-Only Verification (`~30 s`, Zero GPU Required)

All scripts run strictly on CPU (`< 2.5 GiB` RAM, zero GPU usage).

```bash
# 1. Install minimal Python dependencies
python3 -m pip install -r requirements.txt

# 2. Run the end-to-end verification script (P0 physics audits + JSON monotonicity + Lean 4 build & 43-theorem axiom check)
bash verify_all.sh
```

### Full Solver Regeneration (`< 6 min`, Single CPU Core)

```bash
export CUDA_VISIBLE_DEVICES="" OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1

# Gate 0: Fresnel 2nd-order convergence, Manley-Rowe, literature anchors & 3-way stability (~75 s)
python3 campaigns/c19_spacetime_rozanov/gate0_verify.py

# P0 Referee Physics Audits: finite-Omega mu(t), sub-threshold gain, 16-phase Regime 2P, k_steps convergence (~17 s)
python3 campaigns/c19_spacetime_rozanov/run_referee_p0_audits.py

# Wave 2: Strictly monotonic 1D Sparse Floquet-QCQP Dual SDP Atlas & Verlan blueprints (~155 s)
python3 campaigns/c19_spacetime_rozanov/run_wave2_qcqp_atlas.py

# 2D Periodic Varactor Metagrating (4x/6x/10x sweep) + CN Verifier + Monotonic 2D QCQP (~97 s)
python3 campaigns/c19_spacetime_rozanov/metagrating_2d_floquet.py

# Wave 3: Exact-rational Lean 4 certificate export + standalone kernel build + 43-theorem axiom audit
python3 campaigns/c19_spacetime_rozanov/export_lean_certificates.py
cd lean_c19
lake exe cache get   # first time only on a fresh machine
lake build
lake env lean scripts/check_axioms.lean

# Regenerate all 4 vector PDF figures directly from results/*.json
python3 campaigns/c19_spacetime_rozanov/paper/generate_figures.py
```

---

## Realistic 2D Varactor Metagrating Summary (`G_eff = 1.0`, Commercial $4\times\text{–}10\times$ Ratios)

| Target Ratio | Waveform | SH Ceiling | CW Carrier $I_{\mathrm{BF},0}$ ($\times\pi$ / $\times\pi/C_{\mathrm{tot}}$) | CW Total $I_{\mathrm{BF,tot}}$ ($\times\pi$ / $\times\pi/C_{\mathrm{tot}}$) | CW Rozanov $I_{\mathrm{Roz},0}$ ($\times 2\pi^2$) | CW Rozanov $I_{\mathrm{Roz,tot}}$ ($\times 2\pi^2$) |
|---|---|---:|---:|---:|---:|---:|
| Static $1\times$ | Constant | $1.000\times$ | $2.915$ ($0.928\times$ / $0.978\times$) | $2.915$ ($0.928\times$ / $0.978\times$) | $19.568$ ($0.991\times$) | $19.568$ ($0.991\times$) |
| $4.0\times$ | Pure Sinusoid ($M=0.600$) | $1.250\times$ | $3.496$ ($1.113\times$ / $1.173\times$) | $2.704$ ($0.861\times$ / $0.907\times$) | $19.585$ ($0.992\times$) | $15.025$ ($0.761\times$) |
| $4.0\times$ | 3-Harmonic Non-Binary | $1.359\times$ | $3.743$ ($1.191\times$ / $1.256\times$) | $2.794$ ($0.889\times$ / $0.938\times$) | $19.585$ ($0.992\times$) | $14.487$ ($0.734\times$) |
| $6.0\times$ | Pure Sinusoid ($M=0.714$) | $1.429\times$ | $3.857$ ($1.228\times$ / $1.294\times$) | $2.843$ ($0.905\times$ / $0.954\times$) | $19.584$ ($0.992\times$) | $14.296$ ($0.724\times$) |
| $6.0\times$ | 3-Harmonic Non-Binary | $1.628\times$ | $4.285$ ($1.364\times$ / $1.438\times$) | $3.058$ ($0.973\times$ / **$1.026\times$**) | $19.582$ ($0.992\times$) | $13.972$ ($0.708\times$) |
| $10.0\times$ | Pure Sinusoid ($M=0.818$) | $1.739\times$ | $4.426$ ($1.409\times$ / $1.485\times$) | $3.145$ ($1.001\times$ / $1.055\times$) | $19.582$ ($0.992\times$) | $14.125$ ($0.716\times$) |
| **$10.0\times$ (Flagship)** | **3-Harmonic Non-Binary** | **$2.069\times$** | **$5.309$ ($1.690\times$ / $1.782\times$)** | **$3.723$ ($1.185\times$ / $1.249\times$)** | **$19.583$ ($0.992\times$)** | **$13.560$ ($0.687\times$)** |
| $10.0\times$ (Ref.) | 5-Harmonic Smooth Square | $2.274\times$ | $5.509$ ($1.754\times$ / $1.849\times$) | $3.757$ ($1.196\times$ / $1.261\times$) | $19.583$ ($0.992\times$) | $13.850$ ($0.702\times$) |

---

## Lean 4.36.0 Trusted Computing Base (TCB) & Scope Transparency

All 43 theorems audited in `lean_c19/scripts/check_axioms.lean` depend exclusively on `[propext, Classical.choice, Quot.sound]` (`0 sorry`, `0 native_decide`, `0` custom axioms).

| Lean 4 Module | Machine-Checked Inside Lean 4 Kernel | Explicit Premises / TCB Outside Kernel |
|---|---|---|
| `ShlivinskiHadadCheck.lean` (7 thms) | Rozanov constant bounds, parallel $RL$ equivalence, harmonic $\le$ arithmetic mean, $|S_{00}| \le R_{\mathrm{tot}}$ log hierarchy, exact discrete $D$–$B$ Yee energy conservation. | Identification of discrete Yee fields with continuum Maxwell fields. |
| `CauchyFloquetNoGo.lean` (22 thms — *proof skeleton*) | Discrete Faraday+PEC induction, $O(\omega_0)$ telescoping ($S'_{00}(0) = -2id\mu_{\mathrm{eff}}$), Blaschke factor algebra, Lebesgue `MeasureTheory.setIntegral` finite-band hierarchy, and syntactically wired `(a) -> (b) -> (c)` composition. | Complex-analytic Cauchy–Blaschke sum-rule identity (`hCauchy`), Floquet operator injectivity (`hStable`), independent passive-scattering hypothesis (`hNoGain`: $0 < \|S_{00}\| \le 1$ on $\mathbb{R}$), and constant-flux $\Omega d \to \infty$ scope for modulated $\mu(t)$. |
| `FloquetQCQPCert.lean` + `StaticLTIBoundCert`, `FloquetQCQPBoundCert`, `ChordalCliqueBoundCert` (7 thms) | Exact weak duality (`bound_of_certMatrix_psd`), exact integer Rump–Gershgorin strict diagonal dominance and chordal scatter identity via pure kernel `decide`, exact rational upper bounds on `IntMixedQCQP`. | Python export of discrete Yee–Floquet FDFD matrices (`Obj, Eq, Le`); $n_t = 4$ exact Gaussian-integer DFT ensures zero quantization defect (`< 1e-13`) and exact `E_bg` feasibility (`1.78e-15`). |
| `LyapunovStabilityCert.lean` + `LyapunovChampionCert.lean` (7 thms) | Exact integer Rump–Gershgorin proofs of $P \succ 0$, $\alpha I \prec P \prec \beta I$, $\hat{\rho}^2 P - \hat{M}^T P \hat{M} \succ 0$, exponential decay, and Weyl perturbation contraction $\|M_{\mathrm{true}} x\|_P \le (348/1000)\|x\|_P$. | SciPy FP64 assembly of converged `k=640` CN monodromy $M_{\mathrm{true}}$ and operator-2-norm rounding bound `hDelta` ($\|M_{\mathrm{true}} - \hat{M}\|_2 \le 33/100000$). |

---

## Citation

See `CITATION.cff` or cite release `v1.0.0`:

```bibtex
@software{kitdevai2026floquetbounds,
  author  = {Mohit (kitdev-ai)},
  title   = {Machine-Verified Cauchy--Floquet Bounds, Sparse Floquet-QCQP, and Realizable 2D Varactor Metagratings Beyond Classical Limits},
  version = {v1.0.0},
  year    = {2026},
  url     = {https://github.com/kitdev-ai/spacetime-em-floquet-bounds}
}
```
