# Spacetime-Modulated Electromagnetic Absorbers Beyond Classical Bounds

**Conditional Cauchy–Floquet Limits, Sparse Floquet-QCQP Duals, and Lean-Checked Certificates**

- **Release:** `v1.0.1` (December 30, 2026)
- **Repository:** `https://github.com/kitdev-ai/spacetime-em-floquet-bounds`
- **Interactive Showcase:** `https://floquet.pages.dev/`
- **Paper PDF:** `paper/spacetime_em_floquet_bounds.pdf` (8 pages, two-column; arXiv LaTeX bundle in `paper/arxiv_source.tar.gz`)
- **Licenses:** Code & Lean 4 proofs under Apache-2.0 (`LICENSE`); manuscript, figures, and documentation under CC-BY-4.0 (`LICENSES/CC-BY-4.0.txt`).

---

## Overview

This repository provides a **100% CPU-reproducible** analytical, multi-solver, convex-duality, and standalone **Lean 4.36.0** verification pipeline clarifying when periodic spacetime electromagnetic modulation can—and cannot—surpass classical linear time-invariant (LTI) bandwidth limits (the wavelength-domain **Rozanov bound** $I_{\mathrm{Roz}} \le 2\pi^2$ and the frequency-domain **Bode–Fano limit** $I_{\mathrm{BF}} \le \pi/C$).

### Relationship to Closest Literature

| Work | Excitation | Reflection Quantity | Band / Domain | Modulated Parameter | Key Result / Scope |
|---|---|---|---|---|---|
| **Hayran & Monticone** (Phys. Rev. Appl. 2024, `arXiv:2305.07235`) | Broadband pulse | Input-dependent pulsed effective reflection $R_{\mathrm{eff}}(\omega)$ | Normalized / optical ($d\lambda/d$) | Drude plasma frequency $\omega_p(t)$ | Beyond-Rozanov pulsed absorption; Gate 0 here checks CW $\mu_{\mathrm{eff}}$, balance, and stability on their Drude parameters (not reproducing their pulsed integral). |
| **Wang, Li, Mirmoosa & Wang** (Nov 2026, `arXiv:2611.38686`) | Broadband pulse (waveguide experiment) | Coherent harmonic-sum pulsed $\Gamma_{\mathrm{eff}}(\omega) = V_{\mathrm{ref}}/V_{\mathrm{inc}}$ | 0.5–1.5 GHz ($d\lambda/d$) | Non-binary varactor capacitance $C(t)$ | Experimental varactor mushroom metasurface: measured integral **40.93** vs. **19.74** ($2.07\times$ Rozanov). Pulsed definition does not contradict passive CW bounds. |
| **Shlivinski & Hadad** (PRL 2018; `arXiv:2612.38205`, Dec 2026) | Short pulse (2018); CW LTV (2026) | Carrier $S_{00}$ and total $R_{\mathrm{tot}}$ via Zadeh function | Frequency domain ($d\omega$) | Lumped $R \parallel C(t)$ / $R \parallel L(t)$ | Proves universal harmonic-mean CW bounds for periodic reactance modulation. |
| **This work (`v1.0.1`)** | CW steady state + 16-phase pulse audit | Carrier $|S_{00}|$, total $R_{\mathrm{tot}}$, Ohmic, and pulsed $R_{\mathrm{eff}}$ side-by-side | Both $d\lambda/d$ and $d\omega$ | 1D $\varepsilon(x,t), \sigma(x,t), \mu(t)$; 2D slot $C(t)$ | Conditional CW ceiling ($|S_{00}| \le 1$), 2D periodic realization of Shlivinski–Hadad's ceiling, monotonic Floquet-QCQP duals, compact Lean 4 certificates. |

### Headline Verified Results (`v1.0.1`)

| Contribution | Exact Audited Result (`results/*.json`) | Independent Verification & Scope |
|---|---|---|
| **Conditional Cauchy–Floquet CW Ceiling (Prop. 1)** | For 1D non-magnetic ($\mu \equiv 1$) slabs, DC Faraday gives $\mu_{\mathrm{eff}} \equiv 1.000000000$ ($\max|\mu_{\mathrm{eff}}-1| = 1.06 \times 10^{-9}$) for all $\Omega d \in [0.01, 20]$; modulated $\mu(t)$ exhibits **non-monotonic interpolation** ($2.000 \to 1.523$ dip below $1.600 \to 1.624 \to 1.606 \to 1.600$ as $\Omega d \to \infty$). | Sub-threshold gain counterexample ($\rho(M)=0.9266, N_{\mathrm{UHP}}=0, \max|S_{00}|=1.1006>1$) proves passive scattering $|S_{00}| \le 1$ is an independent condition for finite-band CW bounds. |
| **4-Regime Cross-Validated Taxonomy** | **1A/1B CW Slabs:** no net CW absorption gain over static twins (`1A` within $0.11\%$, `1B` total lower); `1B` achieves broadband CW parametric cooling ($w_{\mathrm{pump}} \in [-0.00547, -0.00070]$). **2P Zero-Pump Pulse:** peak $21.913$ ($1.110\times$), 16-phase avg $14.092$ ($0.714\times < 1$), CW $14.828$ ($0.751\times$), spectral wings up to $5.25$. **3A/3A-hi $R\parallel C(t)$:** $1.889\times$ / $2.044\times$ total ($2.715\times$ / $3.095\times$ carrier). **4 Non-Foster:** $4.947\times$ ($I_{\mathrm{net}}=19.78$). | 3-way solvers (FDFD, $D$–$B$ CN-Yee, SBP-RK4), **FSV-like GDM** $\le 0.0206$ (40%-FFT split inspired by IEEE 1597.1), energy balance $< 5\times 10^{-15}$, monodromies at `k=640` (within ~1% of `k=1280` on `1A/1B`, 5 digits on `2A`). |
| **2D Periodic Varactor Metagrating (Realization of Shlivinski–Hadad)** | Lossless-varactor model ($R_s, C_p$ omitted), fixed matched load $G_{\mathrm{eff}} = 1.0$, normalized strictly to $\pi/\bar{C}_{\mathrm{eff}} = 3.142$ (with $\pi/C_{\mathrm{tot}} = 2.980$ and static twin $2.915$ reported alongside). At $C_{\max}/C_{\min} = 10\times$, smooth **3-harmonic non-binary** achieves **$1.185\times\pi$ CW all-sideband total** ($+18.4\%$ over a pure sinusoid, which barely breaks even at $1.001\times\pi$) and $1.690\times\pi$ carrier while obeying CW Rozanov ($0.992\times \le 1$). | 2D TM modal-Galerkin Bloch–Floquet (825 channels; diffractive check at $\omega=90>\omega_{\mathrm{WR}}=78.54$, bal. $1.11\times 10^{-16}$) vs. quasi-static evanescent CN-TD verifier (FSV-like GDM `0.00380/0.00536`, $\rho=0.1535$ at `k=1600`, $N_{\mathrm{UHP}}=0$). |
| **Strictly Monotonic 1D & 2D Sparse Floquet-QCQP** | **0% monotonicity violations** across 12-pt 1D atlas ($+10.82\%$ $K=4$ tightening) and 6-pt 2D atlas ($+13.48\%$ $K=3$ tightening). **Honest $B_{\mathrm{LTI}}$ comparison:** no exhibited refined design exceeds the static bound $B_{\mathrm{LTI}}$ (`A_ref / B_LTI <= 1.0000` across all 1D/2D rows; `1.0002×` at 2D `0.30` closes onto a static-achievable point, leaving open `1.01×–1.54×` gaps at larger budgets). | Exact Schur projection, descending warm-start L-BFGS, Gate 4 PASS, $\max w_{\mathrm{pump}} \le 4.8\times 10^{-17}$ at $P_{\max}=0$. Confirmed with 12-start $M=2$ harmonic L-BFGS-B check at `(0.40, P=0..10)`. |
| **Standalone Lean 4.36.0 Certificates (`lean_c19/`)** | **43 audited theorems** (`7,092` build jobs, `0 sorry`, `0 native_decide`, standard axioms only): compact **`Fin 24` / `Fin 8`** QCQP instances (`StaticLTI <= 0.597`, `$n_t=4$ DFT FloquetQCQP <= 0.611` with $E_{\mathrm{bg}}$ residual `1.78e-15`, `ChordalClique <= 0.774`), $32\times 32$ Lyapunov bound on FP64 monodromy $M_{640}$ ($\|M_{640}x\|_P \le 0.348\|x\|_P$), and the `CauchyFloquetNoGo` proof skeleton. | Standalone `lakefile.toml` pinning upstream `mathlib` `v4.36.0` + vendored `EMBounds`; verified live via `lake env lean scripts/check_axioms.lean`. |

---

## Quick CPU-Only Verification (`~30 s` After First-Time Mathlib Cache Setup)

**Prerequisites:**
1. Python 3.12+ (`pip install -r requirements.txt`)
2. Lean 4 toolchain manager [`elan`](https://github.com/leanprover/elan) (which automatically fetches Lean `v4.36.0` from `lean_c19/lean-toolchain`)

All scripts run strictly on CPU (`< 2.5 GiB` RAM, zero GPU usage). On a fresh machine, `verify_all.sh` automatically runs `lake exe cache get` once (~1–2 min download, a few GB disk) to fetch prebuilt Mathlib `.olean` artifacts; subsequent runs complete in **~30 s**:

```bash
# 1. Install minimal Python dependencies
python3 -m pip install -r requirements.txt

# 2. Run the end-to-end verification script (physics audits + JSON checks + Lean 4 build & 43-theorem axiom check)
bash verify_all.sh
```

### Full Solver Regeneration (`< 6 min`, Single CPU Core)

```bash
export CUDA_VISIBLE_DEVICES="" OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1

# Gate 0: Fresnel 2nd-order convergence, Manley-Rowe, Drude stability/mu_eff & 3-way checks (~75 s)
python3 campaigns/c19_spacetime_rozanov/gate0_verify.py

# Physics Audits: non-monotonic finite-Omega mu(t), sub-threshold gain, 16-phase Regime 2P, k_steps (~17 s)
python3 campaigns/c19_spacetime_rozanov/run_referee_p0_audits.py

# Wave 2: Strictly monotonic 1D Sparse Floquet-QCQP Dual SDP Atlas & Verlan blueprints (~155 s)
python3 campaigns/c19_spacetime_rozanov/run_wave2_qcqp_atlas.py

# 2D Periodic Varactor Metagrating (4x/6x/10x sweep) + CN Verifier + Monotonic 2D QCQP (~97 s)
python3 campaigns/c19_spacetime_rozanov/metagrating_2d_floquet.py

# Wave 3: Compact rational Lean 4 certificate export + standalone kernel build + 43-theorem axiom audit
python3 campaigns/c19_spacetime_rozanov/export_lean_certificates.py
cd lean_c19
lake exe cache get   # first time only on a fresh machine
lake build
lake env lean scripts/check_axioms.lean

# Regenerate all 4 vector PDF figures directly from results/*.json
python3 paper/generate_figures.py
```

---

## 2D Lossless-Varactor Metagrating Summary (`G_eff = 1.0`, Commercial $4\times\text{–}10\times$ Ratios)

*(Lossless-varactor model omitting diode series resistance $R_s$ and package capacitance $C_p$; normalized strictly to $\pi/\bar{C}_{\mathrm{eff}} = 3.142$ and $\pi/C_{\mathrm{tot}} = 2.980$, with static 2D twin $2.915$.)*

| Target Ratio | Waveform | SH Ceiling | CW All-Sideband Total $I_{\mathrm{BF,tot}}$ ($\times\pi$ / $\times\pi/C_{\mathrm{tot}}$) | CW Carrier $I_{\mathrm{BF},0}$ ($\times\pi$ / $\times\pi/C_{\mathrm{tot}}$) | CW Rozanov $I_{\mathrm{Roz},0}$ ($\times 2\pi^2$) | CW Rozanov $I_{\mathrm{Roz,tot}}$ ($\times 2\pi^2$) |
|---|---|---:|---:|---:|---:|---:|
| Static $1\times$ | Constant | $1.000\times$ | $2.915$ ($0.928\times$ / $0.978\times$) | $2.915$ ($0.928\times$ / $0.978\times$) | $19.568$ ($0.991\times$) | $19.568$ ($0.991\times$) |
| $4.0\times$ | Pure Sinusoid ($M=0.600$) | $1.250\times$ | $2.704$ ($0.861\times$ / $0.907\times$) | $3.496$ ($1.113\times$ / $1.173\times$) | $19.585$ ($0.992\times$) | $15.025$ ($0.761\times$) |
| $4.0\times$ | 3-Harmonic Non-Binary | $1.359\times$ | $2.794$ ($0.889\times$ / $0.938\times$) | $3.743$ ($1.191\times$ / $1.256\times$) | $19.585$ ($0.992\times$) | $14.487$ ($0.734\times$) |
| $6.0\times$ | Pure Sinusoid ($M=0.714$) | $1.429\times$ | $2.843$ ($0.905\times$ / $0.954\times$) | $3.857$ ($1.228\times$ / $1.294\times$) | $19.584$ ($0.992\times$) | $14.296$ ($0.724\times$) |
| $6.0\times$ | 3-Harmonic Non-Binary | $1.628\times$ | $3.058$ ($0.973\times$ / **$1.026\times$**) | $4.285$ ($1.364\times$ / $1.438\times$) | $19.582$ ($0.992\times$) | $13.972$ ($0.708\times$) |
| $10.0\times$ | Pure Sinusoid ($M=0.818$) | $1.739\times$ | $3.145$ ($1.001\times$ / $1.055\times$) | $4.426$ ($1.409\times$ / $1.485\times$) | $19.582$ ($0.992\times$) | $14.125$ ($0.716\times$) |
| **$10.0\times$ (Flagship)** | **3-Harmonic Non-Binary** | **$2.069\times$** | **$3.723$ ($1.185\times$ / $1.249\times$)** | **$5.309$ ($1.690\times$ / $1.782\times$)** | **$19.583$ ($0.992\times$)** | **$13.560$ ($0.687\times$)** |
| $10.0\times$ (Ref.) | 5-Harmonic Smooth Square | $2.274\times$ | $3.757$ ($1.196\times$ / $1.261\times$) | $5.509$ ($1.754\times$ / $1.849\times$) | $19.583$ ($0.992\times$) | $13.850$ ($0.702\times$) |

---

## Lean 4.36.0 Trusted Computing Base (TCB) & Scope Transparency

All 43 theorems audited in `lean_c19/scripts/check_axioms.lean` depend exclusively on `[propext, Classical.choice, Quot.sound]` (`0 sorry`, `0 native_decide`, `0` custom axioms).

| Lean 4 Module | Machine-Checked Inside Lean 4 Kernel | Explicit Premises / TCB Outside Kernel |
|---|---|---|
| `ShlivinskiHadadCheck.lean` (7 thms) | Rozanov constant bounds, parallel $RL$ equivalence, harmonic $\le$ arithmetic mean, $|S_{00}| \le R_{\mathrm{tot}}$ log hierarchy, exact discrete $D$–$B$ Yee energy conservation. | Identification of discrete Yee fields with continuum Maxwell fields. |
| `CauchyFloquetNoGo.lean` (22 thms — *proof skeleton*) | Discrete Faraday+PEC induction, $O(\omega_0)$ telescoping ($S'_{00}(0) = -2id\mu_{\mathrm{eff}}$), Blaschke factor algebra, Lebesgue `MeasureTheory.setIntegral` finite-band hierarchy, syntactic `(a) -> (b) -> (c)` wiring. | Complex-analytic `hCauchy` (no `HasDerivAt` link or singular factor), `hStable`, `hNoGain` ($|S_{00}| \le 1$), $\mu = 1$ passed in `hFaraday1`, and $\Omega d \to \infty$ limit for modulated $\mu(t)$. |
| `FloquetQCQPCert.lean` + 3 Compact Certs (7 thms) | Weak duality (`bound_of_certMatrix_psd`), exact integer Rump–Gershgorin SDD and chordal scatter via kernel `decide`, exact rational bounds on compact **`Fin 24` / `Fin 8`** `IntMixedQCQP` instances (not the full 1D/2D atlases). | Python export of rounded rational matrices (`Obj, Eq, Le`); $n_t = 4$ DFT gives $E_{\mathrm{bg}}$ residual `1.78e-15` (the Lean theorem applies to exact solutions of the rounded rational constraints; no Lean feasibility witness). |
| `LyapunovStabilityCert.lean` + `LyapunovChampionCert.lean` (7 thms) | Exact integer Rump–Gershgorin proofs of $P \succ 0$, $\alpha I \prec P \prec \beta I$, $\hat{\rho}^2 P - \hat{M}^T P \hat{M} \succ 0$, exponential decay, and Weyl contraction $\|M_{640} x\|_P \le (348/1000)\|x\|_P$. | SciPy FP64 assembly of `k=640` CN monodromy $M_{640}$ and operator-2-norm rounding margin `hDelta` ($\le 33/100000$; covers rounding only, not PDE discretization error). |

---

## Repository Layout

- `paper/`: 8-page PDF (`spacetime_em_floquet_bounds.pdf`), arXiv bundle (`arxiv_source.tar.gz`), `main.typ`, `main.tex`, `main.bbl`, `references.bib`, `generate_figures.py`, and vector PDF figures.
- `campaigns/c19_spacetime_rozanov/`: 1D/2D Floquet solvers, stability audit, 1D/2D QCQP dual SDP scripts, Lean certificate exporter, and audited `results/*.json`.
- `lean_c19/`: Standalone Lean 4.36.0 + Mathlib `v4.36.0` package (`EMBounds`, `EMFloquetCert`, `scripts/check_axioms.lean`).
- `showcase/`: Static zero-dependency interactive explorer deployed at `https://floquet.pages.dev/`.
- `docs/TECHNICAL_REPORT.md`: Detailed technical summary of all verification checks and numerical tables.
- `verify_all.sh` & `requirements.txt`: Single-command CPU verification entry point.

---

## Citation

See `CITATION.cff` or cite release `v1.0.1`:

```bibtex
@software{kitdevai2026floquetbounds,
  author  = {Mohit (kitdev-ai)},
  title   = {Spacetime-Modulated Electromagnetic Absorbers Beyond Classical Bounds:
             Conditional Cauchy--Floquet Limits, Sparse Floquet-QCQP Duals, and Lean-Checked Certificates},
  version = {v1.0.1},
  year    = {2026},
  url     = {https://github.com/kitdev-ai/spacetime-em-floquet-bounds}
}
```
