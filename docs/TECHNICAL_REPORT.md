# Technical Report — Spacetime-Modulated Electromagnetic Absorbers Beyond Classical Bounds (`v1.0.1`)

**Title:** Spacetime-Modulated Electromagnetic Absorbers Beyond Classical Bounds: Conditional Cauchy–Floquet Limits, Sparse Floquet-QCQP Duals, and Lean-Checked Certificates  
**Release:** `v1.0.1` (December 30, 2026)  
**Repository:** `https://github.com/kitdev-ai/spacetime-em-floquet-bounds`  
**Interactive Showcase & Paper PDF:** `https://floquet.pages.dev/`

---

## Executive Summary

This technical report documents the full computational, analytical, convex-duality, and standalone Lean 4.36.0 verification suite for release `v1.0.1`:

1. **Multi-Solver Cross-Validation & 5-Layer Stability Suite (`gate0_verify.py`, `results/gate0_verification.json`):**
   - Three independent 1D solvers: coupled-harmonic Block-Thomas Floquet FDFD (exact causal radiation boundary condition $\mathrm{sgn}(\omega_n)$ including negative-frequency channels $\omega_n < 0$), exact energy-conserving $D$–$B$ Crank–Nicolson (CN) Yee FDTD, and 4th-order SBP-RK4 (`floquet_solvers.py`, `stability_audit.py`).
   - Verified 2nd-order spatial convergence against 4-layer Fresnel ($p = 2.00017$), lossless traveling-wave Manley–Rowe conservation to $4.31 \times 10^{-15}$, CW $\mu_{\mathrm{eff}} = 0.9999999$, balance $6.44 \times 10^{-15}$, and stability ($\rho(M) = 0.6972$ at $k = 48$, $N_{\mathrm{UHP}} = 0$) on the Hayran–Monticone modulated Drude parameters (checking CW stability and $\mu_{\mathrm{eff}}$, not reproducing their pulsed beyond-Rozanov integral), Shlivinski–Hadad $R \parallel C(t)$ scaling, and 3-way agreement at FSV-like $\max \mathrm{GDM} = 0.00241$ (40%-FFT split inspired by IEEE 1597.1, not a literal implementation of the standard's energy-breakpoint algorithm).

2. **Conditional Cauchy–Floquet Non-Magnetic CW Ceiling & Literature Positioning (`run_referee_p0_audits.py`, `results/referee_p0_audits.json`):**
   - Explicitly distinguishes CW steady-state scattering from pulsed effective reflection $\Gamma_{\mathrm{eff}}(\omega) = V_{\mathrm{ref}}/V_{\mathrm{inc}}$ used in Hayran–Monticone (2024, `arXiv:2305.07235`) and Wang, Li, Mirmoosa, and Wang (Nov 2026, `arXiv:2611.38686`, experimental varactor metasurface reaching `40.93` vs. `19.74`).
   - **Proposition 1 (1D Non-Magnetic Conditional CW Ceiling):** For 1D local, non-bianisotropic, non-magnetic ($\mu \equiv 1$), damped-Drude ($\gamma > 0$), Floquet-stable PEC-backed slabs, DC Faraday integration locks $\mu_{\mathrm{eff}} \equiv 1$ at all finite $\Omega$ (verified to $1.06 \times 10^{-9}$ across $\Omega d \in [0.01, 20]$). Under the explicit passive-scattering condition $|S_{00}(\omega)| \le 1$ on $\mathbb{R}$, every measurable band $B \subseteq (0, \infty)$ obeys $I_{\mathrm{tot}}(B) \le I_0(B) \le 2\pi^2$.
   - **Non-Monotonic Finite-$\Omega$ $\mu(t)$ Interpolation:** Modulated permeability $\mu(t) = 2(1 + 0.6 \cos \Omega t)$ ($\bar{\mu} = 2.000$, harmonic mean $1.600$) drives nonzero $E_\perp$ at $\omega_0 = 0$; $\mu_{\mathrm{eff}}(\Omega)$ starts at $1.9999$, **dips non-monotonically to $1.5231$ below $1.600$ at $\Omega d = 1.0$**, rises to $1.6243$, and approaches $1.6059 \to 1.600$ only as $\Omega d \to \infty$.
   - **Sub-Threshold Gain Counterexample:** Strictly Floquet-stable ($\rho(M) = 0.9266 < 1$ at $k = 640$, $N_{\mathrm{UHP}} = 0$) slab with $\max|S_{00}| = 1.1006 > 1$, proving $|S_{00}| \le 1$ is an independent hypothesis.

3. **2D Periodic Lossless-Varactor Metagrating Realization (`metagrating_2d_floquet.py`, `results/metagrating_2d_floquet_results.json`):**
   - Provides a 2D periodic numerical realization of the Shlivinski–Hadad (`arXiv:2612.38205`) harmonic-mean CW Bode–Fano ceiling at commercial hyperabrupt varactor ratios $C_{\max}/C_{\min} \in \{4\times, 6\times, 10\times\}$ with fixed matched load $G_{\mathrm{eff}} = 1.0$ (lossless-varactor model omitting diode $R_s, C_p$).
   - Leading with the strictest all-sideband total metric at $10\times$, a smooth 3-harmonic waveform reaches **$I_{\mathrm{BF,tot}} = 3.723$ ($1.185\times\pi$ / $1.249\times\pi/C_{\mathrm{tot}}$)** — $+18.4\%$ above a pure sinusoid, which barely breaks even on all-sideband total reflection ($1.001\times\pi$) — and $I_{\mathrm{BF},0} = 5.309$ ($1.690\times\pi$) on carrier reflection, while strictly obeying CW Rozanov ($I_{\mathrm{Roz},0} = 0.992\times \le 1$, $\mu_{\mathrm{eff,2D}} = 1.0000000$, $\rho(M_{2\mathrm{D}}) = 0.1535$ at $k = 1600$, $N_{\mathrm{UHP}} = 0$, FSV-like GDM `0.00380 / 0.00536`).

4. **Strictly Monotonic 1D & 2D Sparse Floquet-QCQP Dual SDPs (`run_wave2_qcqp_atlas.py`, `results/wave2_qcqp_atlas.json`):**
   - 0% monotonicity violations across all 12 1D rows and 6 2D rows; $+10.82\%$ (1D $K=4$) and $+13.48\%$ (2D $K=3$) multi-frequency shared-medium tightening.
   - **Honest $B_{\mathrm{LTI}}$ Comparison:** None of the exhibited 1D (`A_ref / B_LTI` in `[0.9945, 1.0000]`) or 2D (`[0.9835, 1.0000]`) refined designs exceeds the static bound $B_{\mathrm{LTI}}$ (confirmed by a 12-start $M=2$ harmonic L-BFGS-B test at `0.40`). The `1.0002×` gap at 2D `0.30` closes onto a static-achievable point, while larger budgets (`1.23×–1.54×` in 1D, `1.04×–1.13×` in 2D) exhibit open bound–design gaps.

5. **Standalone Lean 4.36.0 Package (`lean_c19/`, 43 Audited Theorems, `0 sorry`, `0 native_decide`, Standard Axioms Only):**
   - Compact **`Fin 24` / `Fin 8`** rational QCQP certificates (3–8% looser than $D^*$, not the full Section 4 atlases): `StaticLTIBoundCert` ($\le 0.597$), `FloquetQCQPBoundCert` ($n_t = 4$ Gaussian-integer DFT, $\le 0.611$, physical $E_{\mathrm{bg}}$ residual `1.78e-15`; theorem applies to exact solutions of the rounded rational constraints), and `ChordalCliqueBoundCert` ($\le 0.774$).
   - $32 \times 32$ Lyapunov Weyl contraction proof on the exported SciPy FP64 `k = 640` CN monodromy $M_{640}$ of `champion_2a_pulse` ($\|M_{640} x\|_P \le 0.348 \|x\|_P$; `hDelta` covers rounding margin only, not PDE time-discretization error).
   - `CauchyFloquetNoGo.lean` (22 theorems): explicitly scoped as an algebraic and measure-theoretic proof skeleton.

---

## 1. Literature Comparison (CW vs. Pulsed Regimes)

| Work | Excitation | Reflection Quantity | Band / Domain | Modulated Parameter | Key Result / Scope |
|---|---|---|---|---|---|
| Hayran & Monticone (2024, `arXiv:2305.07235`) | Broadband pulse | Input-dependent pulsed $R_{\mathrm{eff}}(\omega)$ | Normalized / optical ($d\lambda/d$) | Drude $\omega_p(t)$ | Beyond-Rozanov pulsed absorption; Gate 0 checks CW $\mu_{\mathrm{eff}}$, balance, stability on their Drude parameters. |
| Wang, Li, Mirmoosa & Wang (Nov 2026, `arXiv:2611.38686`) | Broadband pulse (exp. waveguide) | Coherent harmonic-sum pulsed $\Gamma_{\mathrm{eff}}(\omega) = V_{\mathrm{ref}}/V_{\mathrm{inc}}$ | 0.5–1.5 GHz ($d\lambda/d$) | Non-binary varactor $C(t)$ | Experimental mushroom metasurface: `40.93` vs. `19.74` ($2.07\times$ Rozanov). |
| Shlivinski & Hadad (2018; Dec 2026, `arXiv:2612.38205`) | Short pulse (2018); CW LTV (2026) | Carrier $S_{00}$ and total $R_{\mathrm{tot}}$ via Zadeh function | Frequency domain ($d\omega$) | Lumped $R \parallel C(t)$ / $R \parallel L(t)$ | Universal harmonic-mean CW bounds on carrier and total reflection. |
| **This work (`v1.0.1`)** | CW steady state + 16-phase pulse audit | Carrier $|S_{00}|$, total $R_{\mathrm{tot}}$, Ohmic, & pulsed $R_{\mathrm{eff}}$ | Both $d\lambda/d$ and $d\omega$ | 1D $\varepsilon,\sigma,\mu(t)$; 2D slot $C(t)$ | Conditional CW ceiling (`|S_00|<=1`), 2D realization of Shlivinski–Hadad, Floquet-QCQP duals, compact Lean 4 certs. |

---

## 2. Gate 0 Verification & Monodromy Convergence

| Benchmark / Champion | `k=64` | `k=80` | `k=320` | `k=640` | `k=1280` / Other | $N_{\mathrm{UHP}}$ | Energy Bal. | Key Metric |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Gate 0 1A: 4-Layer Fresnel | — | — | — | — | — | 0 | $5.6 \times 10^{-14}$ | $p = 2.00017$ |
| Gate 0 2: Manley–Rowe | — | — | — | — | — | 0 | $4.4 \times 10^{-15}$ | MR $4.3 \times 10^{-15}$ |
| Gate 0 3A: Drude Params | — | — | — | — | `0.6972` (`k=48`) | 0 | $6.4 \times 10^{-15}$ | $\mu_{\mathrm{eff}} = 1.0000$ |
| Gate 0 4: 3-Way Travel. | — | `0.4852` | — | — | — | 0 | $3.5 \times 10^{-15}$ | FSV-like GDM `0.00241` |
| `champion_1a_cw` ($n_x=16$) | `0.5371` | `0.4455` | `0.2050` | **`0.1976`** | `0.1957` | 0 | $2.9 \times 10^{-15}$ | FSV-like GDM `0.0181` |
| `champion_1b_cw_cool` | `0.2976` | `0.2210` | `0.1419` | **`0.1358`** | `0.1340` | 0 | $1.7 \times 10^{-15}$ | FSV-like GDM `0.0206` |
| `champion_2p_resist` | `0.3138` | — | `0.0376` | **`0.0309`** | — | 0 | $8.7 \times 10^{-15}$ | FSV-like GDM `0.0066` |
| `champion_2a_pulse` ($n_x=24$) | `0.4417` | `0.3888` | `0.2803` | **`0.274425`** | `0.274423` | 0 | $3.3 \times 10^{-15}$ | FSV-like GDM `0.0053` |
| `champion_2a_pulse` ($n_x=16$) | `0.3490` | `0.3200` | `0.274413` | **`0.274406`** | `0.274405` | 0 | Lean cert. | $\rho_{\mathrm{rig}} \le 0.348$ |
| 2D Varactor $10\times$ Flag. | — | — | — | — | **`0.1535`** (`k=1600`) | 0 | $4.4 \times 10^{-16}$ | FSV-like GDM `0.00380` |

`k=640` matches `k=1280` within ~1% (2–3 significant digits) on `1A`/`1B` and to 5 digits on `2A`.

---

## 3. Finite-$\Omega$ Modulated $\mu(t)$ & Four Physical Regimes

### 3.1 Non-Monotonic Finite-$\Omega$ $\mu(t)$ Interpolation (`results/referee_p0_audits.json`)

| $\Omega$ | $\Omega d$ | Modulated $\mu(t)$: $\mu_{\mathrm{eff}}(\Omega)$ | $\|E_\perp(\omega_0=0)\|$ | Non-Magnetic $\mu \equiv 1$: $\mu_{\mathrm{eff}}(\Omega)$ |
|---:|---:|---:|---:|---:|
| $0.05$ | $0.01$ | **$1.999899$** ($\to \bar{\mu} = 2.000$) | $6.31 \times 10^{-2}$ | $1.000000000$ |
| $0.50$ | $0.10$ | $1.990470$ | $6.29 \times 10^{-1}$ | $1.000000000$ |
| $2.00$ | $0.40$ | $1.887225$ | $2.47$ | $1.000000000$ |
| $5.00$ | $1.00$ | **$1.523129$** *(non-monotonic dip below $1.600$)* | $5.17$ | $1.000000000$ |
| $20.00$ | $4.00$ | $1.624286$ | $4.56$ | $1.000000000$ |
| $100.00$ | $20.00$ | **$1.605903$** ($\to \langle\mu^{-1}\rangle^{-1} = 1.600$) | $6.49$ | $1.000000000$ |

### 3.2 Master Regime Comparison Table

| Regime & Champion | Exc. & Band | $I_0$ ($\eta_0$) [Static Twin] | $I_{\mathrm{tot}}$ ($\eta_{\mathrm{tot}}$) | $I_{\mathrm{ohm}}$ / $Q_{\mathrm{ohm}}$ | $w_{\mathrm{pump}}$ (avg/max) | $\beta_{\mathrm{OOB}}$ | $\rho(M)$ (`k=640`) | FSV-like GDM |
|---|---|---|---|---|---|---|---|---|
| **1A** CW Multi-Harm. (nar.) | CW `[0.4, 4.0]` | $16.059$ ($0.814\times$) [`16.047`] | $16.047$ ($0.813\times$) | $16.042$ ($0.813\times$) | $+0.00033 / +0.0011$ | $0.00028$ | $0.1976$ | `0.0181` (3-way) |
| **1A** CW Multi-Harm. (wide) | CW `[0.05, 40]` | $19.444$ ($0.985\times$) [`19.422`] | $19.377$ ($0.982\times$) | $19.373$ ($0.981\times$) | $+0.00031 / +0.0087$ | $0.00373$ | $0.1976$ | `0.0181` (3-way) |
| **1B** CW Param. Cool. (nar.) | CW `[0.4, 4.0]` | $15.848$ ($0.803\times$) [`15.628`] | $15.670$ ($0.794\times$) | $15.080$ ($0.764\times$) | **$-0.00547 / -0.00070$** | $0.00394$ | $0.1358$ | `0.0206` (3-way) |
| **1B** CW Param. Cool. (wide) | CW `[0.05, 40]` | $19.455$ ($0.986\times$) [`19.426`] | $19.119$ ($0.969\times$) | $18.494$ ($0.937\times$) | **$-0.00313$** $/ +0.0032$ | $0.01444$ | $0.1358$ | `0.0206` (3-way) |
| **2P** Zero-Pump Pulse ($\sigma(t)$) | Sync. Pulse | Peak **$21.913$ ($1.110\times$)**; avg **$14.092$** | CW `14.83 / 13.84` | $Q_{\mathrm{ohm}}/E_{\mathrm{in}}=0.714$ | **$0.00000$** (exact) | — | $0.0309$ | `0.0066` (Y/SBP) |
| **2A** Cooling Pulse (dedup.) | Sync. `[0.5, 5]` | $18.537$ ($0.939\times$) | CW `11.62` | $Q_{\mathrm{ohm}}/E_{\mathrm{in}}=0.568$ | **$-0.04078$** ($-4.1\%$) | $0.0650$ | **$0.2744$** | `0.0053 / 0.0126` |
| **3A** $R \parallel C(t)$ 3-Harm. | CW $d\omega$ | **$8.531$ ($2.715\times$)** | **$5.936$ ($1.889\times$)** | **$5.942$ ($1.892\times$)** | $+0.00808$ | $0.0342$ | $3.1\times 10^{-75}$ | `0.00003` (HB/RK) |
| **3A-hi** $M=0.95$ ($\Omega=0.25$) | CW $d\omega$ | **$9.722$ ($3.095\times$)** | **$6.423$ ($2.044\times$)** | **$6.431$ ($2.047\times$)** | $+0.00588$ | — | $1.2\times 10^{-70}$ | `0.00010 / 0.00003` |
| **4** Min.-Phase Non-Foster | CW $d\lambda/d$ | **$97.65$ ($4.947\times$)** | $I_{\mathrm{net}}=19.78$ | Gain $-77.87$ | Active | — | LHP poles | Exact rational |

Note: In Regime 1, modulation provides **no net CW absorption gain** over static twins (`1A` differs by $\le 0.11\%$; `1B` wide total `19.119` is below static `19.426`).

---

## 4. 2D Lossless-Varactor Metagrating & Sparse Floquet-QCQP Atlases

### 4.1 2D Lossless-Varactor Sweep (`G_eff = 1.0`, $R_s, C_p$ Omitted)

| Target Ratio | Waveform | SH Ceiling | CW Total $I_{\mathrm{BF,tot}}$ ($\times\pi$ / $\times\pi/C_{\mathrm{tot}}$) | CW Carrier $I_{\mathrm{BF},0}$ ($\times\pi$ / $\times\pi/C_{\mathrm{tot}}$) | CW Rozanov $I_{\mathrm{Roz},0}$ ($\times 2\pi^2$) | CW Rozanov $I_{\mathrm{Roz,tot}}$ ($\times 2\pi^2$) |
|---|---|---:|---:|---:|---:|---:|
| Static $1\times$ | Constant | $1.000\times$ | $2.915$ ($0.928\times$ / $0.978\times$) | $2.915$ ($0.928\times$ / $0.978\times$) | $19.568$ ($0.991\times$) | $19.568$ ($0.991\times$) |
| $4.0\times$ | Pure Sinusoid ($M=0.600$) | $1.250\times$ | $2.704$ ($0.861\times$ / $0.907\times$) | $3.496$ ($1.113\times$ / $1.173\times$) | $19.585$ ($0.992\times$) | $15.025$ ($0.761\times$) |
| $4.0\times$ | 3-Harmonic Non-Binary | $1.359\times$ | $2.794$ ($0.889\times$ / $0.938\times$) | $3.743$ ($1.191\times$ / $1.256\times$) | $19.585$ ($0.992\times$) | $14.487$ ($0.734\times$) |
| $6.0\times$ | Pure Sinusoid ($M=0.714$) | $1.429\times$ | $2.843$ ($0.905\times$ / $0.954\times$) | $3.857$ ($1.228\times$ / $1.294\times$) | $19.584$ ($0.992\times$) | $14.296$ ($0.724\times$) |
| $6.0\times$ | 3-Harmonic Non-Binary | $1.628\times$ | $3.058$ ($0.973\times$ / **$1.026\times$**) | $4.285$ ($1.364\times$ / $1.438\times$) | $19.582$ ($0.992\times$) | $13.972$ ($0.708\times$) |
| $10.0\times$ | Pure Sinusoid ($M=0.818$) | $1.739\times$ | $3.145$ ($1.001\times$ / $1.055\times$) | $4.426$ ($1.409\times$ / $1.485\times$) | $19.582$ ($0.992\times$) | $14.125$ ($0.716\times$) |
| **$10.0\times$ (Flag.)** | **3-Harmonic Non-Binary** | **$2.069\times$** | **$3.723$ ($1.185\times$ / $1.249\times$)** | **$5.309$ ($1.690\times$ / $1.782\times$)** | **$19.583$ ($0.992\times$)** | **$13.560$ ($0.687\times$)** |
| $10.0\times$ (Ref.) | 5-Harmonic Smooth Sq. | $2.274\times$ | $3.757$ ($1.196\times$ / $1.261\times$) | $5.509$ ($1.754\times$ / $1.849\times$) | $19.583$ ($0.992\times$) | $13.850$ ($0.702\times$) |

### 4.2 Strictly Monotonic 1D & 2D Sparse Floquet-QCQP Atlases (With Explicit $A_{\mathrm{ref}}/B_{\mathrm{LTI}}$)

Every row passes Gate 4 with 0% monotonicity violations; **no exhibited refined design exceeds $B_{\mathrm{LTI}}$**:

| Atlas / Regime | Budget | $P_{\mathrm{pump}}^{\max}$ | $B_{\mathrm{LTI}}$ | $B_{\mathrm{Floquet}}$ | $A_{\mathrm{ref}}$ | $A_{\mathrm{ref}}/B_{\mathrm{LTI}}$ | $B_{\mathrm{Flq}}/A_{\mathrm{ref}}$ | $\max w_{\mathrm{pump}}$ / $\rho$ |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1D Slab ($n_x=8, K=3$) | 0.10 | 0.00 | 0.4671 | 0.4704 | 0.4671 | 1.0000 | $1.007\times$ | $1.7\times 10^{-17}$ / 0.271 |
| 1D Slab ($n_x=8, K=3$) | 0.10 | 0.05 | 0.4671 | 0.4828 | 0.4671 | 0.9999 | $1.034\times$ | $1.2\times 10^{-5}$ / 0.237 |
| 1D Slab ($n_x=8, K=3$) | 0.10 | 0.20 | 0.4671 | 0.5200 | 0.4671 | 0.9999 | $1.113\times$ | $7.7\times 10^{-7}$ / 0.269 |
| 1D Slab ($n_x=8, K=3$) | 0.20 | 0.00 | 0.4710 | 0.4857 | 0.4709 | 0.9998 | $1.031\times$ | $4.8\times 10^{-17}$ / 0.336 |
| 1D Slab ($n_x=8, K=3$) | 0.20 | 0.05 | 0.4710 | 0.5160 | 0.4710 | 1.0000 | $1.095\times$ | $1.1\times 10^{-6}$ / 0.301 |
| 1D Slab ($n_x=8, K=3$) | 0.20 | 0.20 | 0.4710 | 0.6004 | 0.4708 | 0.9995 | $1.275\times$ | $1.2\times 10^{-4}$ / 0.352 |
| 1D Slab ($n_x=8, K=3$) | 0.30 | 0.00 | 0.4748 | 0.5227 | 0.4746 | 0.9996 | $1.101\times$ | $2.6\times 10^{-17}$ / 0.312 |
| 1D Slab ($n_x=8, K=3$) | 0.30 | 0.05 | 0.4748 | 0.5476 | 0.4745 | 0.9995 | $1.154\times$ | $1.4\times 10^{-5}$ / 0.272 |
| 1D Slab ($n_x=8, K=3$) | 0.30 | 0.20 | 0.4748 | 0.6389 | 0.4747 | 0.9997 | $1.346\times$ | $1.4\times 10^{-5}$ / 0.301 |
| 1D Slab ($n_x=8, K=3$) | 0.40 | 0.00 | 0.4806 | 0.5883 | 0.4779 | 0.9945 | $1.231\times$ | $1.7\times 10^{-17}$ / 0.404 |
| 1D Slab ($n_x=8, K=3$) | 0.40 | 0.05 | 0.4806 | 0.6188 | 0.4780 | 0.9947 | $1.295\times$ | $1.9\times 10^{-5}$ / 0.375 |
| 1D Slab ($n_x=8, K=3$) | 0.40 | 0.20 | 0.4806 | 0.7361 | 0.4780 | 0.9947 | $1.540\times$ | $4.3\times 10^{-5}$ / 0.373 |
| 2D Metagrating ($K=2$) | 0.30 | 0.00 | 0.7118 | 0.7120 | 0.7118 | 1.0000 | $1.0002\times$ | $3.3\times 10^{-18}$ |
| 2D Metagrating ($K=2$) | 0.30 | 0.05 | 0.7118 | 0.7120 | 0.7118 | 1.0000 | $1.0002\times$ | $3.3\times 10^{-18}$ |
| 2D Metagrating ($K=2$) | 0.60 | 0.00 | 0.7445 | 0.7534 | 0.7394 | 0.9931 | $1.019\times$ | $5.7\times 10^{-18}$ |
| 2D Metagrating ($K=2$) | 0.60 | 0.05 | 0.7445 | 0.7759 | 0.7394 | 0.9931 | $1.049\times$ | $-1.2\times 10^{-18}$ |
| 2D Metagrating ($K=2$) | 0.85 | 0.00 | 0.7706 | 0.7903 | 0.7581 | 0.9837 | $1.043\times$ | $-1.1\times 10^{-17}$ |
| 2D Metagrating ($K=2$) | 0.85 | 0.05 | 0.7706 | 0.8557 | 0.7579 | 0.9835 | $1.129\times$ | $3.0\times 10^{-11}$ |

---

## 5. Standalone Lean 4.36.0 Certificates & TCB (`lean_c19/`)

All 43 theorems in `lean_c19/scripts/check_axioms.lean` depend exclusively on `[propext, Classical.choice, Quot.sound]` (`0 sorry`, `0 native_decide`, `0` custom axioms).

| Certificate Theorem | Compact Instance Certified | Dim / Scale | Quant. / $E_{\mathrm{bg}}$ Res. | Cont. Opt. | Lean 4 Cert. Bound |
|---|---|---|---|---|---|
| `staticLTI_cert_bound` | Static LTI (`Fin 24`, $n_x=6, K=2$) | $25\times 25$, `1e4` | `2.9e-15` / `2.8e-14` | $D^* = 0.5655$ | $\le 597/1000 = 0.597$ |
| `floquetCool_cert_bound` | Floquet (`Fin 24`, $n_t=4$ DFT, $P\le 0$) | $25\times 25$, `1.6e5` | `4.7e-14` / `1.8e-15` | $D^* = 0.5922$ | $\le 611/1000 = 0.611$ |
| `chordal_cert_bound` | Sparse 2-clique (`Fin 8`, `SparsePSD`) | $2\times 7\times 7$ | `2.9e-15` / `3.5e-15` | $D^* = 0.7183$ | $\le 774/1000 = 0.774$ |
| `champion_lyapunov_...` | Champ. `2A` FP64 $M_{640}$ (`k=640`) | $32\times 32$ ($\times 4$) | $\delta = 3.16\mathrm{e}{-4} < 3.3\mathrm{e}{-4}$ | $\rho = 0.2744$ | $\|M_{640}x\|_P \le 0.348\|x\|_P$ |

*(QCQP theorems apply to exact solutions of the rounded rational constraints on compact `Fin 24`/`Fin 8` instances; `hDelta` covers rational-export rounding of SciPy's FP64 $M_{640}$ matrix, not PDE discretization error.)*

---

## 6. Verification Commands (CPU-Only)

```bash
# Prerequisite: Python 3.12+ and Lean toolchain manager `elan`
python3 -m pip install -r requirements.txt
bash verify_all.sh   # ~30 s after first-time Mathlib cache setup
```
