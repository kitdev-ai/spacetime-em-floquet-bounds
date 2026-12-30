// Publication-grade 8-page PRL / Optica + ITP two-column Typst manuscript
// Compiled to paper/spacetime_em_floquet_bounds.pdf (100% content parity with paper/main.tex)

// Optional: add full author surname, affiliation, and email before arXiv submission
#let paper_author = "Mohit (kitdev-ai)"
#let paper_affil = "Independent Research / EM Discovery Lab"
#let paper_date = "December 30, 2026"
#let paper_release = "v1.0.1"
#let paper_repo = "https://github.com/kitdev-ai/spacetime-em-floquet-bounds"
#let paper_showcase = "https://floquet.pages.dev/"

#set page(
  paper: "us-letter",
  margin: (top: 0.58in, bottom: 0.60in, left: 0.58in, right: 0.58in),
  columns: 2,
  header: context {
    if counter(page).get().first() > 1 [
      #set text(size: 7.3pt, fill: luma(100))
      #grid(
        columns: (1fr, auto),
        [Conditional Cauchy--Floquet Limits, Sparse Floquet-QCQP Duals, and Lean-Checked Certificates],
        [Release #raw(paper_release)],
      )
      #v(-1pt)
      #line(length: 100%, stroke: 0.4pt + luma(195))
    ]
  },
  footer: context [
    #set align(center)
    #set text(size: 8pt, fill: luma(90))
    #counter(page).display("1")
  ],
)

#set columns(gutter: 12.5pt)
#set text(font: "New Computer Modern", size: 8.6pt, lang: "en")
#set par(justify: true, leading: 0.48em, first-line-indent: 1em, spacing: 0.46em)
#set math.equation(numbering: "(1)")
#set heading(numbering: "1.1")

#show heading.where(level: 1): it => {
  v(0.62em, weak: true)
  block(sticky: true)[
    #set text(size: 10.1pt, weight: "bold", fill: rgb("#0f172a"))
    #counter(heading).display() #h(0.35em) #it.body
  ]
  v(0.24em, weak: true)
}

#show heading.where(level: 2): it => {
  v(0.46em, weak: true)
  block(sticky: true)[
    #set text(size: 9.15pt, weight: "bold", fill: rgb("#1e3a5f"))
    #counter(heading).display() #h(0.3em) #it.body
  ]
  v(0.22em)
}

#show raw.where(block: false): it => text(font: "DejaVu Sans Mono", size: 7.1pt, fill: rgb("#1e293b"), it)
#show raw.where(block: true): it => block(
  fill: rgb("#f8fafc"),
  stroke: 0.5pt + rgb("#cbd5e1"),
  inset: (x: 6.5pt, y: 4.0pt),
  radius: 2.5pt,
  width: 100%,
  text(font: "DejaVu Sans Mono", size: 7.1pt, it),
)

#show figure.caption: it => {
  set text(size: 7.7pt, fill: rgb("#1e293b"))
  set par(leading: 0.44em, first-line-indent: 0pt, justify: true)
  it
}

#let propcounter = counter("proposition")
#let proposition(title, body) = {
  propcounter.step()
  v(0.28em)
  block(
    fill: rgb("#f8fafc"),
    stroke: (left: 2.2pt + rgb("#0f3d75"), rest: 0.4pt + rgb("#cbd5e1")),
    inset: (x: 6.5pt, y: 4.6pt),
    radius: (right: 2.5pt),
    width: 100%,
    breakable: false,
  )[
    #set par(first-line-indent: 0pt)
    *Proposition #context propcounter.display() (#title).* #emph(body)
  ]
  v(0.24em)
}

#let proofblock(body) = {
  block(width: 100%, inset: (left: 2pt, top: 1pt, bottom: 2pt))[
    #set par(first-line-indent: 0pt)
    _Proof._ #body #h(1fr) $square$
  ]
  v(0.24em)
}

#let Rset = $bb(R)$
#let Cset = $bb(C)$
#let Qset = $bb(Q)$
#let Zset = $bb(Z)$
#let cref(..nums) = {
  let arr = nums.pos()
  text(fill: rgb("#1d4ed8"))[\[#arr.map(n => link(label("ref" + str(n)))[#str(n)]).join([,])\]]
}

// =============================================================================
// Full-Width Title & Abstract Banner
// =============================================================================
#place(
  top + center,
  scope: "parent",
  float: true,
)[
  #set par(first-line-indent: 0pt)
  #align(center)[
    #block(width: 98%)[
      #text(size: 12.8pt, weight: "bold", fill: rgb("#0f172a"))[
        Spacetime-Modulated Electromagnetic Absorbers Beyond Classical Bounds: \ Conditional Cauchy--Floquet Limits, Sparse Floquet-QCQP Duals, and Lean-Checked Certificates
      ]
    ]
    #v(0.42em)
    #text(size: 9.8pt, weight: "semibold")[#paper_author] \
    #text(size: 8.3pt, style: "italic", fill: luma(75))[#paper_affil] \
    #v(0.12em)
    #text(size: 7.8pt, fill: luma(90))[#paper_date #h(0.45em) $dot.c$ #h(0.45em) Release #raw(paper_release) #h(0.45em) $dot.c$ #h(0.45em) #link(paper_repo)[#raw("github.com/kitdev-ai/spacetime-em-floquet-bounds")] #h(0.45em) $dot.c$ #h(0.45em) #link(paper_showcase)[#raw("floquet.pages.dev")]]
  ]
  #v(0.42em)
  #block(
    fill: rgb("#f8fafc"),
    stroke: 0.5pt + rgb("#cbd5e1"),
    inset: (x: 8.5pt, y: 6.5pt),
    radius: 3pt,
    width: 100%,
  )[
    #set text(size: 8.05pt)
    #set par(leading: 0.46em, justify: true, first-line-indent: 0pt)
    *Abstract.* Time-varying electromagnetic media challenge classical LTI bandwidth bounds—Rozanov ($I_"Roz" <= 2 pi^2$) and Bode--Fano ($I_"BF" <= pi slash C$)—yet beyond-limit claims often conflate continuous-wave (CW) scattering with pulsed effective reflection or omit gain and stability checks. We present a CPU-reproducible analytical, multi-solver, convex-duality, and Lean~4.36.0 framework clarifying when periodic modulation can and cannot beat classical bounds. First, we prove a *conditional* Cauchy--Floquet CW ceiling for 1D non-magnetic ($mu equiv 1$), local, damped-Drude PEC-backed slabs: DC Faraday integration gives $mu_"eff" equiv 1$ at all finite $Omega$ (err $<= 1.06 times 10^(-9)$), while modulated $mu(t)$ interpolates *non-monotonically* (dipping to $1.523$ below $1.600$ before approaching $1.600$ as $Omega d -> infinity$). A stable counterexample ($rho(M) = 0.927, N_"UHP" = 0, max|S_(00)| = 1.1006$) shows passive scattering ($|S_(00)| <= 1$) is an independent hypothesis. Second, across four regimes (FSV-like $max "GDM" <= 0.0206$), we quantify CW cooling, disclose 16-phase pulse synchronization (peak $1.110 times$ vs. avg $0.714 times$), and realize the Shlivinski--Hadad ceiling in a lossless-varactor 2D metagrating ($4 times$--$10 times$, $G_"eff" = 1$): at $10 times$, a 3-harmonic drive achieves $1.185 times pi$ CW total ($+18.4%$ over sinusoid $1.001 times pi$; carrier $1.690 times pi$) while obeying CW Rozanov ($0.992 times$). Third, 1D/2D Floquet-QCQP dual SDPs achieve `0%` monotonicity violations, though no exhibited design exceeds $B_"LTI"$. Finally, 43 Lean~4.36.0 theorems (`0 sorry`, standard axioms) certify compact `Fin 24`/`Fin 8` QCQPs ($n_t = 4$ DFT, $E_"bg"$ residual $1.78 times 10^(-15)$), a $32 times 32$ Lyapunov bound on FP64 $M_(640)$, and a Cauchy--Floquet proof skeleton.
  ]
  #v(0.42em)
]

// =============================================================================
// Section 1: Introduction & Literature Context
// =============================================================================
= Introduction <sec:intro>

Fundamental bounds on electromagnetic bandwidth and thickness govern every passive radar absorber, impedance-matching network, and metasurface. For any linear, time-invariant (LTI), causal, passive metal-backed slab of thickness $d$ and static relative permeability $mu_s$, Rozanov's sum rule~#cref(1) bounds the wavelength-integrated reflectance as
$ I_"Roz" := 1/d integral_0^infinity ln(1/(|r(lambda)|)) dif lambda <= 2 pi^2 mu_s, $ <eq:rozanov>
while for a lumped shunt load $R_L parallel C$ driven through a matched line, the Bode--Fano limit~#cref(2, 3) constrains the frequency-domain integral to $I_"BF" := integral_0^infinity ln(1 slash |r(omega)|) dif omega <= pi slash (R_L C)$. Both bounds follow from applying Cauchy's integral theorem to a reflection coefficient $r(omega)$ that is holomorphic and contractive ($|r| <= 1$) in the upper half-plane (UHP), combined with its asymptotic behavior at $omega -> 0$ (Rozanov) or $omega -> infinity$ (Bode--Fano).

Time-varying and spacetime-modulated media break time-translation invariance, coupling an incident frequency $omega_0$ to a discrete Floquet harmonic ladder $omega_n = omega_0 + n Omega$ governed by Manley--Rowe power relations~#cref(4, 5). Landmark studies have demonstrated temporal switching beyond Bode--Fano for short pulses~#cref(6), broadband pulsed absorption beyond Rozanov in temporally modulated Drude slabs~#cref(7), experimental metasurface absorption beyond Rozanov using a varactor-loaded mushroom metasurface under broadband pulsed excitation~#cref(8), and universal harmonic-mean sum rules for periodic linear time-varying (LTV) loads~#cref(9). Parallel advances in convex quadratic-constraint (QCQP) duality for LTI electromagnetism~#cref(10, 11, 12, 13) have yielded shape-independent numerical bounds, yet extensions to coupled-harmonic Floquet systems with parametric pump-power budgets and Lean-checked certificates remain largely unexplored.

Because pulsed effective reflection and CW steady-state scattering obey distinct sum rules, @tab:lit explicitly situates our results alongside the closest competing works~#cref(6, 7, 8, 9). In particular, both Hayran--Monticone~#cref(7) and Wang et~al.~#cref(8) evaluate an input-dependent *pulsed* effective reflection ratio $Gamma_"eff" (omega) = V_"ref" (omega) slash V_"inc" (omega)$ (coherent sum over harmonic channels excited by a broadband pulse); their measured or simulated beyond-Rozanov integrals (`40.93` vs. `19.74` in Ref.~#cref(8)) therefore do *not* contradict a passive CW carrier ceiling. Likewise, Shlivinski--Hadad~#cref(9) already established the harmonic-mean CW ceiling for lumped periodic $R parallel C(t)$ loads; Section~3 below provides a 2D periodic varactor-metagrating numerical realization of that ceiling rather than a new analytical limit.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Comparison of closely related time-modulated beyond-bound literature and this work, distinguishing excitation (CW vs. pulsed), reflection definition, band, and modulated parameter.],
)[
  #set text(size: 6.75pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.28fr, 0.85fr, 1.45fr, 0.88fr, 1.25fr, 1.38fr),
    inset: (x: 2.5pt, y: 2.4pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 5 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 4 { rgb("#f8fafc") } else { none },
    align: (left, left, left, left, left, left),
    [*Work*], [*Excitation*], [*Reflection Quantity*], [*Band / Domain*], [*Modulated Param.*], [*Key Result / Scope*],
    [Hayran & Monticone~#cref(7) (2024)], [Broadband pulse], [Input-dependent pulsed effective reflection $R_"eff" (omega)$], [Normalized / optical ($dif lambda slash d$)], [Drude plasma freq. $omega_p (t)$ (non-magnetic)], [Beyond-Rozanov pulsed absorption; input-dependent reflection.],
    [Wang et~al.~#cref(8) (Nov 2026)], [Broadband pulse (exp. waveguide)], [Coherent harmonic-sum pulsed $Gamma_"eff" (omega) = V_"ref" slash V_"inc"$], [0.5--1.5 GHz ($dif lambda slash d$)], [Non-binary varactor capacitance $C(t)$], [Experimental mushroom metasurface: `40.93` vs. `19.74` ($2.07 times$ Rozanov).],
    [Shlivinski & Hadad~#cref(6, 9) (2018, 2026)], [Short pulse (2018); CW LTV (2026)], [Carrier $S_(00)$ and total $R_"tot"$ via Zadeh function], [Frequency domain ($dif omega$)], [Lumped $R parallel C(t)$ or $R parallel L(t)$], [Universal harmonic-mean CW bounds on carrier & total reflection.],
    [*This work (`v1.0.1`)*], [CW steady state + 16-phase pulse audit], [Carrier $|S_(00)|$, total $R_"tot"$, Ohmic, and pulsed $R_"eff"$ side-by-side], [Both $dif lambda slash d$ and $dif omega$ (normalized)], [1D $epsilon(x,t), sigma(x,t), mu(t)$; 2D slot $C(t)$], [Conditional CW ceiling ($|S_(00)| <= 1$), 2D realization of~#cref(9), Floquet-QCQP duals, compact Lean~4 certs.],
  )
] <tab:lit>

In this work (release `v1.0.1`, repository #link(paper_repo)[`github.com/kitdev-ai/spacetime-em-floquet-bounds`], interactive explorer #link(paper_showcase)[`floquet.pages.dev`]), we address four recurring pitfalls—metric conflation, pulse synchronization vs. CW steady state, unrealizable modulation swings / denominator gaming, and unconverged stability or dual-bound artifacts:
- We state and prove *Proposition~1* (Section~2), a conditional Cauchy--Floquet CW ceiling for 1D non-magnetic ($mu equiv 1$) slabs, clarifying finite-$Omega$ non-monotonic $mu(t)$ homogenization and proving by counterexample that $|S_(00)| <= 1$ on $Rset$ is an independent hypothesis.
- We cross-validate four physical regimes across three solvers (FSV-like $max "GDM" <= 0.0206$) and a 5-layer stability audit, quantifying CW parametric cooling and 16-phase pulse synchronization (Section~2).
- We present a 2D periodic lossless-varactor metagrating realization of the Shlivinski--Hadad ceiling at $C_"max" slash C_"min" in {4 times, 6 times, 10 times}$ ($G_"eff" = 1.0$), showing that at $10 times$ a smooth 3-harmonic waveform reaches $1.185 times pi$ on CW all-sideband total reflection ($+18.4%$ over a pure sinusoid, which barely breaks even at $1.001 times pi$) while obeying CW Rozanov (Section~3).
- We solve strictly monotonic 1D and 2D sparse Floquet-QCQP dual SDPs (`0%` monotonicity violations), explicitly reporting $A_"verlan,ref" slash B_"LTI"$ and documenting that no exhibited refined design exceeds the static bound $B_"LTI"$ (Section~4).
- We ship 43 standalone Lean~4.36.0~#cref(16) theorems (`0 sorry`, `0 native_decide`, standard axioms only) certifying compact `Fin 24`/`Fin 8` QCQP instances ($n_t = 4$ Gaussian-integer DFT, $E_"bg"$ residual $1.78 times 10^(-15)$), a $32 times 32$ Lyapunov bound on the FP64 `k = 640` monodromy $M_(640)$, and a candid TCB table (Section~5).

// =============================================================================
// Section 2: Solvers, Stability & Conditional Cauchy-Floquet Ceiling
// =============================================================================
= Multi-Solver Verification & Conditional Cauchy--Floquet Ceiling <sec:nogo>

== Three-Way Solvers and 5-Layer Stability Audit <subsec:gate0>

Every 1D spacetime slab ($x in [0, d]$, PEC at $x = d$, free space at $x < 0$, modulation period $T = 2 pi slash Omega$) is checked across three independent numerical engines (normalized units $c = epsilon_0 = mu_0 = 1$): (1) *Inhomogeneous Coupled-Harmonic Floquet FDFD* with exact causal radiation boundary condition $H_n (0) = -op("sgn")(omega_n) E_n (0)$ including $omega_n < 0$; (2) *Exact Energy-Conserving $D$--$B$ Crank--Nicolson (CN) Yee FDTD* (discrete Poynting--Work residual $< 5 times 10^(-15)$); and (3) *4th-Order Summation-by-Parts Runge--Kutta (SBP-RK4)*. To compare 1D reflection spectra across solvers, we evaluate a custom *FSV-like GDM* metric (`compute_fsv_like` in `floquet_solvers.py`) inspired by IEEE~1597.1~#cref(17) using a fixed 40% FFT low/high-frequency split and normalized finite-difference derivatives (not a literal implementation of the IEEE~1597.1 energy-breakpoint algorithm).

Gate~0 validation (`results/gate0_verification.json`, @tab:gate0) confirms 2nd-order spatial convergence against 4-layer analytical Fresnel ($p = 2.00017$, max err $3.44 times 10^(-5)$), lossless traveling-wave Manley--Rowe conservation with active $omega_n < 0$ sidebands to $4.31 times 10^(-15)$, low-frequency $mu_"eff" = 0.9999999$, balance $6.44 times 10^(-15)$, and stability ($rho(M) = 0.6972$ at $k = 48$, $N_"UHP" = 0$) on the Hayran--Monticone~#cref(7) modulated Drude slab parameters (checking CW stability and $mu_"eff"$, *not* reproducing their pulsed beyond-Rozanov number), Shlivinski--Hadad $R parallel C(t)$ scaling~#cref(9), and 3-way solver agreement at FSV-like $max "GDM" = 0.00241$. Every candidate must pass a mandatory *5-layer stability audit*: (L1) converged CN Floquet monodromy $rho(M) < 0.95$; (L2) UHP Nyquist winding $N_"UHP" = 0$; (L3) 1000-cycle broadband white-noise decay $= 0.0$ and BIBO boundedness; (L4) energy balance $< 10^(-11)$; and (L5) 3-way FSV-like $max "GDM" < 0.05$.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Gate~0 solver verification (`gate0_verification.json`) and CN monodromy `k_steps` convergence (`referee_p0_audits.json`). Champions match `k = 1280` within `~1%` (2--3 significant digits) on `1A`/`1B` (`0.1976 vs. 0.1957`, `0.1358 vs. 0.1340`) and to 5 digits (`0.274406 vs. 0.274405`) on `2A`; `2p_resist` is evaluated up to `k = 640`, Gate~0 3A at `k = 48`, Gate~0 4 at `k = 80`, and the 2D flagship at `k = 1600`.],
)[
  #set text(size: 6.75pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.55fr, 0.64fr, 0.68fr, 0.72fr, 0.78fr, 1.02fr, 0.48fr, 0.88fr, 0.95fr),
    inset: (x: 2.4pt, y: 2.35pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 or y == 5 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 11 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 5 { rgb("#f8fafc") } else { none },
    align: (left, right, right, right, right, right, center, right, left),
    [*Benchmark / Champion*], [*`k=64`*], [*`k=80`*], [*`k=320`*], [*`k=640`*], [*`k=1280` / Other*], [*$N_"UHP"$*], [*Energy Bal.*], [*Key Metric*],
    [Gate~0 1A: 4-Layer Fresnel], [---], [---], [---], [---], [---], [0], [$5.6 times 10^(-14)$], [$p = 2.00017$],
    [Gate~0 2: Manley--Rowe], [---], [---], [---], [---], [---], [0], [$4.4 times 10^(-15)$], [MR $4.3 times 10^(-15)$],
    [Gate~0 3A: Drude Params], [---], [---], [---], [---], [`0.6972` (`k=48`)], [0], [$6.4 times 10^(-15)$], [$mu_"eff" = 1.0000$],
    [Gate~0 4: 3-Way Travel.], [---], [0.4852], [---], [---], [---], [0], [$3.5 times 10^(-15)$], [GDM `0.00241`],
    [`champion_1a_cw` ($n_x=16$)], [0.5371], [0.4455], [0.2050], [*0.1976*], [0.1957], [0], [$2.9 times 10^(-15)$], [GDM `0.0181`],
    [`champion_1b_cw_cool`], [0.2976], [0.2210], [0.1419], [*0.1358*], [0.1340], [0], [$1.7 times 10^(-15)$], [GDM `0.0206`],
    [`champion_2p_resist`], [0.3138], [---], [0.0376], [*0.0309*], [---], [0], [$8.7 times 10^(-15)$], [GDM `0.0066`],
    [`champion_2a_pulse` ($n_x=24$)], [0.4417], [0.3888], [0.2803], [*0.274425*], [0.274423], [0], [$3.3 times 10^(-15)$], [GDM `0.0053`],
    [`champion_2a_pulse` ($n_x=16$)], [0.3490], [0.3200], [0.274413], [*0.274406*], [0.274405], [0], [Lean cert.], [$rho_"rig" <= 0.348$],
    [2D Varactor $10 times$ Flag.], [---], [---], [---], [---], [*0.1535* (`k=1600`)], [0], [$4.4 times 10^(-16)$], [GDM `0.00380`],
  )
] <tab:gate0>

== Conditional Cauchy--Floquet Non-Magnetic CW Ceiling <subsec:thm1>

We state precisely why passive CW scattering on a 1D non-magnetic time-modulated slab cannot exceed the static Rozanov bound—and why the passive-scattering condition $|S_(00) (omega)| <= 1$ is indispensable.

#proposition("Conditional Cauchy--Floquet Non-Magnetic CW Ceiling")[
  Consider a 1D local, non-bianisotropic, non-magnetic ($mu equiv 1$) PEC-backed $T$-periodic slab of thickness $d$ with bounded positive $epsilon(x, t) in [epsilon_"min", epsilon_"max"] subset (0, infinity)$, $sigma(x, t) >= 0$, and damped Drude--Lorentz dispersion ($omega_p^2(x, t) >= 0$, strictly positive damping $gamma > 0$, excluding lossless London plasmas $gamma = 0$) under CW steady-state scattering with carrier reflection $S_(00) (omega)$ and total all-sideband reflectance $R_"tot" (omega) = (sum_n |S_(n 0) (omega)|^2)^(1/2)$:
  1. *(Static-Faraday Low-Frequency Invariant).* If the slab is Floquet-stable ($rho(M) < 1$, so the homogeneous non-DC Floquet Maxwell operator $A_perp$ at $omega_0 = 0$ is invertible), then $S_(00) (omega_0) = -1 - 2 i d omega_0 + O(omega_0^2)$, i.e., $mu_"eff" := -op("Im")(S'_(00) (0)) slash (2 d) equiv 1$ for all finite $Omega > 0$.
  2. *(Full-Spectrum Cauchy--Blaschke Ceiling).* If in addition $S_(00) (omega)$ is holomorphic in the UHP ($N_"UHP" = 0$) and bounded away from zero in the high-frequency semicircle limit ($ln|S_(00) (omega)| = o(|omega|)$ as $|omega| -> infinity$ in the UHP), then
     $ I_0^"full" &:= 1/d integral_0^infinity ln(1/(|S_(00) (lambda)|)) dif lambda \ &= 2 pi^2 - pi/d sum_k |op("Im") lambda_(z,k)| - Delta_"sing" <= 2 pi^2, $ <eq:cauchy_blaschke>
     where $lambda_(z,k)$ are the UHP zeros of $S_(00)$ and $Delta_"sing" >= 0$ is the non-negative contribution of any singular inner factor.
  3. *(Conditional Finite-Band CW Ceiling under $|S_(00) (omega)| <= 1$).* Under the explicit *passive-scattering condition* $|S_(00) (omega)| <= 1$ for all $omega in Rset$ (which is *not* implied by $epsilon > 0, sigma >= 0, rho(M) < 1$), every measurable band $B subset.eq (0, infinity)$ obeys $I_"tot" (B) <= I_0 (B) <= I_0^"full" <= 2 pi^2 approx 19.7392$.
]

#proofblock[
  *(1)* At $omega_0 = 0$, DC Faraday's law gives $partial_x E_0 = 0$; combined with PEC $E_0 (d) = 0$, this forces $E_0 equiv 0$. Because $mu equiv 1$ is static ($mu_n = 0$ for $n != 0$), the DC magnetic field $H_0$ contributes zero source to the $n != 0$ Faraday equations, so the non-DC harmonics obey $A_perp E_perp + C E_0 = 0 => E_perp = 0$ by invertibility of $A_perp$. (This $mu_"eff" = 1$ step is a direct consequence of static Faraday's law when $mu equiv 1$.) DC Ampère's law then gives $H_0 equiv 2$ ($S_(00) (0) = -1$), and integrating the $O(omega_0)$ Faraday equation $partial_x E'_0 = i H_0 = 2 i$ from $x = d$ ($E'_0 (d) = 0$) to $x = 0$ gives $S'_(00) (0) = E'_0 (0) = -2 i d$.
  *(2)* By causal Floquet stability ($rho(M) < 1$), $S_(00) (omega)$ is holomorphic in the UHP and obeys $S_(00) (-omega^*) = S_(00) (omega)^*$. For a bounded-variation time-modulated front face $epsilon(0^+, t) in [epsilon_"min", epsilon_"max"]$, the short-wavelength reflection remains bounded in logarithmic growth ($ln|S_(00) (omega)| = O(1) = o(|omega|)$), so the large semicircle vanishes in the contour integral of $omega^(-2) ln(-S_"out" (omega))$, where $S_(00) = B Sigma S_"out"$ is the canonical UHP inner--outer factorization into Blaschke product $B$, singular inner factor $Sigma$ (contributing $Delta_"sing" >= 0$), and zero-free outer factor $S_"out"$. Taking the residue at $omega = 0$ using $S'_(00) (0) slash S_(00) (0) = 2 i d$ and converting $dif omega = 2 pi dif lambda slash lambda^2$ gives @eq:cauchy_blaschke.
  *(3)* When $|S_(00) (omega)| <= 1$ on $Rset$, $ln(1 slash |S_(00)|) >= 0$ everywhere on $(0, infinity)$, so restricting to $B subset.eq (0, infinity)$ cannot increase the integral; $R_"tot" >= |S_(00)|$ then implies $I_"tot" (B) <= I_0 (B) <= I_0^"full" <= 2 pi^2$.
]

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig1_cauchy_floquet_nogo.pdf", width: 99%),
  caption: [(a) Direct 1D coupled-harmonic FDFD verification (`referee_p0_audits.json`): for non-magnetic slabs ($mu equiv 1$), $mu_"eff" equiv 1.000000000$ ($max|mu_"eff" - 1| = 1.06 times 10^(-9)$) across all finite $Omega d in [0.01, 20]$. By contrast, modulated permeability $mu(t) = 2(1 + 0.6 cos Omega t)$ drives nonzero $norm(E_perp ("DC")) in [0.063, 6.49]$ and exhibits *non-monotonic interpolation* from $overline(mu) = 2.0$ ($Omega d -> 0$), dipping to $1.523$ below $1.600$ at $Omega d = 1.0$ before returning toward $chevron.l mu^(-1) chevron.r^(-1) = 1.600$ (`1.624`, `1.606`) as $Omega d -> infinity$. Callout: sub-threshold parametric reflection gain ($max|S_(00)| = 1.1006 > 1$) at strict stability ($rho(M) = 0.927, N_"UHP" = 0$). (b) Regime~2P purely resistive zero-pump pulse ($W_"pump" equiv 0$): 16-phase arrival sweep showing synchronized peak $1.110 times$ ($21.91$) vs. trough $0.396 times$ ($7.81$) and phase average $0.714 times$ ($14.09$), tracking CW $0.751 times$ ($14.83$) at nearly constant Ohmic absorption $Q_"ohm" slash E_"in"$.],
) <fig:nogo>

Two physical subtleties are verified directly in @fig:nogo(a) (`referee_p0_audits.json`):
- *Non-Monotonic Finite-$Omega$ Modulated Permeability $mu(t)$:* For $mu(t) = 2(1 + 0.6 cos Omega t)$ ($overline(mu) = 2.000$, harmonic mean $1.600$), AC Faraday's law acquires a nonzero DC source $i n Omega mu_n H_0 != 0$ ($H_0 = 2$), driving $norm(E_perp (omega_0 = 0)) in [0.063, 6.49]$. Direct FDFD (`d = 0.2, nx = 40, N_H = 8, sig = 2.0`) exhibits *non-monotonic interpolation*: $mu_"eff" (Omega)$ starts at $1.9999 -> 2.0$ ($Omega d = 0.01$), dips to $1.5231$ *below* the harmonic mean $1.600$ at $Omega d = 1.0$, rises to $1.6243$ ($Omega d = 4.0$), and approaches $1.6059 -> 1.600$ only as $Omega d -> infinity$.
- *Sub-Threshold Parametric Reflection Gain (Counterexample to Unconditional No-Go):* For `d = 0.2, eps_0 = 4.0, eps_cos = 1.55, sig_0 = 0.35, Omega = 7.85`, converged monodromy ($k = 640$) confirms strict Floquet stability ($rho(M) = 0.9266 < 1, N_"UHP" = 0$) yet parametric pumping produces $max|S_(00)| = 1.1006 > 1$ at $omega = 3.868$ ($max R_"tot" = 1.2654$, $w_"pump" = +0.771$). Out-of-band gain yields $ln(1 slash |S_(00)|) < 0$, allowing finite-band $I_0 (B) > 2 pi^2$ via the global Cauchy trade-off unless $|S_(00)| <= 1$ is explicitly enforced.

== Four Cross-Verified Physical Regimes & Regime 2P Disclosure <subsec:regimes>

@tab:wave1 summarizes all four cross-validated regimes with separated narrow (`[0.4, 4.0]`) vs. wide (`[0.05, 40]`) integration bands, deduplicated `2A`, finite-$Omega$ HB+RK4 evaluation of `3A-hi`, and converged `k = 640` monodromies.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Master Wave~1 cross-verified regime taxonomy (`wave1_discovery_results.json`, `wave1_wave2_refinements.json`, `referee_p0_audits.json`). Narrow `[0.4, 4.0]` and wide `[0.05, 40]` CW bands are listed separately with static unmodulated twins in brackets; all monodromies are evaluated at `k = 640` (all audited 1D champions pass 5/5 stability layers with $N_"UHP" = 0$, 1000-cycle decay $= 0.0$, and energy balance $< 5 times 10^(-15)$).],
)[
  #set text(size: 6.75pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.50fr, 0.94fr, 1.34fr, 1.00fr, 0.92fr, 0.88fr, 0.54fr, 0.58fr, 0.86fr),
    inset: (x: 2.3pt, y: 2.45pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 10 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 5 or y == 7 { rgb("#f8fafc") } else { none },
    align: (left, left, right, right, right, right, right, right, left),
    [*Regime & Champion*], [*Exc. / Band*], [*$I_0$ ($eta_0$) [Stat.]*], [*$I_"tot"$ ($eta_"tot"$)*], [*$I_"ohm"$ / $Q_"ohm"$*], [*$w_"pump"$ (avg/max)*], [*$beta_"OOB"$*], [*$rho(M)$*], [*FSV-like GDM*],
    [*1A* CW Multi-Harm. (nar.)], [CW `[0.4,4.0]`], [16.059 (0.814$times$) [16.047]], [16.047 (0.813$times$)], [16.042 (0.813$times$)], [+0.00033 / +0.0011], [0.00028], [0.1976], [0.0181 (3-way)],
    [*1A* CW Multi-Harm. (wide)], [CW `[.05,40]`], [19.444 (0.985$times$) [19.422]], [19.377 (0.982$times$)], [19.373 (0.981$times$)], [+0.00031 / +0.0087], [0.00373], [0.1976], [0.0181 (3-way)],
    [*1B* CW Param. Cool. (nar.)], [CW `[0.4,4.0]`], [15.848 (0.803$times$) [15.628]], [15.670 (0.794$times$)], [15.080 (0.764$times$)], [*-0.00547 / -0.00070*], [0.00394], [0.1358], [0.0206 (3-way)],
    [*1B* CW Param. Cool. (wide)], [CW `[.05,40]`], [19.455 (0.986$times$) [19.426]], [19.119 (0.969$times$)], [18.494 (0.937$times$)], [*-0.00313* / +0.0032], [0.01444], [0.1358], [0.0206 (3-way)],
    [*2P* Zero-Pump Pulse ($sigma(t)$)], [Sync. Pulse], [*21.913 (1.110$times$)*; avg *14.092*], [CW 14.83 / 13.84], [$Q_"ohm" slash E_"in" = 0.714$], [*0.00000* (exact)], [---], [0.0309], [0.0066 (Y/SBP)],
    [*2A* Cooling Pulse (dedup.)], [Sync. `[.5,5]`], [18.537 (0.939$times$)], [CW 11.62], [$Q_"ohm" slash E_"in" = 0.568$], [*-0.04078* (-4.1%)], [0.0650], [*0.2744*], [0.0053 / 0.0126],
    [*3A* $R parallel C(t)$ 3-Harm.], [CW $dif omega$], [*8.531 (2.715$times$)*], [*5.936 (1.889$times$)*], [*5.942 (1.892$times$)*], [+0.00808], [0.0342], [$3.1e$-75], [0.00003 (HB/RK)],
    [*3A-hi* $M=0.95$ ($Omega=0.25$)], [CW $dif omega$], [*9.722 (3.095$times$)*], [*6.423 (2.044$times$)*], [*6.431 (2.047$times$)*], [+0.00588], [---], [$1.2e$-70], [0.00010 / 0.00003],
    [*4* Min.-Phase Non-Foster], [CW $dif lambda slash d$], [*97.65 (4.947$times$)*], [$I_"net" = 19.78$], [Gain $-77.87$], [Active], [---], [LHP poles], [Exact rational],
  )
] <tab:wave1>

Key physical findings across the four regimes:
- *Regime 1 (CW Spacetime Slabs):* Both `1A` and `1B` saturate near $98.5%$ of $2 pi^2$ on `[0.05, 40]` without exceeding $1.0 times$, consistent with Proposition~1. Notably, modulation provides *no net CW absorption gain* over static unmodulated twins here: `1A` differs from its static twin by $<= 0.11%$ (`16.059 vs. 16.047` narrow, `19.444 vs. 19.422` wide), while `1B` all-sideband total absorption (`19.119 vs. 19.426`) is slightly *lower* than its static twin. Instead, the distinctive physical effect in `1B` is strict broadband *CW parametric cooling* ($w_"pump" in [-0.00547, -0.00070] < 0$ across `[0.4, 4.0]`, wide-band mean $-0.00313$, 3-way FSV-like GDM $= 0.0206$).
- *Regime 2P (Synchronized Zero-Pump Pulse — Full Phase & Wing Disclosure):* Purely resistive switching ($sigma(x, t) >= 0$, static $epsilon$, exact $W_"pump" slash E_"in" = 0.00000$) reaches peak $I_"pulse" = 21.913$ ($1.110 times$ Rozanov; SBP-RK4 $21.894$, FSV-like GDM $= 0.0066$, $rho(M) = 0.0309$). Our 16-phase arrival-time sweep (@fig:nogo(b)) discloses two caveats: (i) shifting arrival time by $T slash 4$ drops $I_"pulse"$ by $38%$ ($21.913 -> 13.636 = 0.691 times$) at identical Ohmic absorption ($0.714$ vs. $0.715$), and the 16-phase average is $14.092$ ($0.714 times < 1$), tracking its CW integral $I_0^"CW" = 14.828$ ($0.751 times$); (ii) relaxing the $10%$ spectral cutoff (`[0.658, 5.0]`, $max|R_"eff"| = 0.702$) exposes spectral-wing redistribution spikes ($1.776$ at $1%$, $5.048$ at $0.1%$, $5.249$ on `[0.15, 20]`).
- *Regimes 3 & 4:* In CW Bode--Fano $R parallel C(t)$ (`3A` 3-harmonic, `3A-hi` $M = 0.95$ at finite $Omega = 0.25$ via HB + RK4, FSV-like GDM `0.00010 / 0.00003`), reactance modulation exceeds $pi$ on all-sideband total ($1.889 times$, $2.044 times$), Ohmic ($1.892 times$, $2.047 times$), and carrier ($2.715 times$, $3.095 times$) integrals with $rho(M) ~ 10^(-70)$. In Regime~4, a minimum-phase active non-Foster slab achieves $I_"pos" = 97.65$ ($4.947 times$) paid exactly by out-of-band gain $I_"neg" = -77.87$ ($I_"net" = 19.78 approx 2 pi^2$).

// =============================================================================
// Section 3: 2D Periodic Varactor Metagrating Realization
// =============================================================================
= 2D Periodic Varactor Metagrating Realization <sec:2d>

Shlivinski and Hadad~#cref(9) proved that periodic capacitance modulation enlarges the lumped CW Bode--Fano ceiling by the inverse harmonic mean $overline(C) slash chevron.l C(t)^(-1) chevron.r^(-1)$. Here we provide a _2D periodic numerical realization_ of that ceiling in a PEC-strip / varactor-slot metagrating (`p = 0.08`, slot width `g = 0.02`, backed by lossy dielectric spacer `d = 0.30`, $epsilon_"sub" = 1.0$, $sigma_"sub" = 0.25$ on a PEC ground plane) under normal TM incidence (`metagrating_2d_floquet.py`), evaluated at commercial hyperabrupt varactor capacitance ratios $C_"max" slash C_"min" in {4 times, 6 times, 10 times}$ in a *lossless-varactor model* (diode series resistance $R_s$ and shunt package capacitance $C_p$ are omitted here and remain future hardware-loss extensions).

== Solver Taxonomy and Strict Normalization Hierarchy <subsec:2d_tax>

- *Solver 1 (Frequency Domain):* Zero-thickness periodic PEC-strip / varactor-slot 2D TM modal-Galerkin Bloch--Floquet solver ($N_"slot" = 3$ pulse basis functions, $25$ spatial Bloch orders $q in [-12, 12] times 33$ temporal harmonics $n in [-16, 16] = 825$ space-time channels). Below Wood--Rayleigh cutoff ($omega in [0.04, 75.0] < omega_"WR" = 2 pi slash p = 78.54$), all $q != 0$ orders are evanescent ($max$ diffracted power $= 5.63 times 10^(-13)$), contributing $5.4%$ static 2D fringing capacitance ($C_"fringe,2D" = 0.0541$). An explicit diffractive check at $omega = 90.0 > 78.54$ verifies propagating $q = plus.minus 1$ diffraction ($|r_"diff"|^2 = 1.155 times 10^(-2)$, balance $1.11 times 10^(-16)$).
- *Solver 2 (Time-Domain Verifier — Scope Disclosure):* Coupled Floquet-mode / quasi-static evanescent-admittance CN verifier coupling a 1D $q = 0$ staggered Yee spacer line to static ($omega -> 0$) lumped evanescent matrices $C_"evan" parallel G_"evan"$ summed over $q != 0$ orders. Because Solver~2 shares the slot projection `P_slot` with Solver~1 and uses quasi-static evanescent admittances, it is a consistency verifier for $omega << omega_"WR"$ rather than an independent full-wave volumetric 2D FDTD/FEM check.
- *Normalization Definitions (Leading with the Strictest Ceiling):* Load conductance is fixed at $G_"eff" equiv 1.0$ with average slot capacitance $overline(C)_"eff" = 1.0$. Three reference baselines exist: (i) the strictest port-shunt ceiling *$pi slash overline(C)_"eff" = pi = 3.1416$* (used as our primary normalization below), (ii) the fringing-inclusive ceiling $pi slash C_"tot" = 2.9803$ ($C_"tot" = 1.0541$), and (iii) the realized static 2D LTI twin $I_"BF,stat" = 2.915$. Frequency-domain CW Bode--Fano ($dif omega$) and wavelength-domain CW Rozanov ($dif lambda slash d$ vs. $2 pi^2$) are always reported side-by-side.

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig2_varactor_metagrating_2d.pdf", width: 99%),
  caption: [(a) Lossless-varactor 2D metagrating sweep ($C_"max" slash C_"min" in {4 times, 6 times, 10 times}$, fixed matched load $G_"eff" equiv 1.0$) comparing pure sinusoid vs. smooth 3-harmonic non-binary waveforms on CW all-sideband total ($I_"BF,tot"$) and CW carrier ($I_("BF",0)$) Bode--Fano integrals against the strictest ceiling $pi slash overline(C)_"eff" = 3.142$ and fringing-inclusive $pi slash C_"tot" = 2.980$. At $10 times$, the 3-harmonic drive reaches $1.185 times pi$ all-sideband total ($+18.4%$ over sinusoid total $1.001 times pi$) and $1.690 times pi$ carrier while obeying CW Rozanov ($0.992 times <= 1$). (b) Flagship $10 times$ 3-harmonic comparison between 2D Bloch--Floquet FDFD and the CN-TD verifier (FSV-like GDM `0.00380 / 0.00536`, $rho(M_"2D") = 0.1535, N_"UHP" = 0$); inset compares one period of $C(t) slash overline(C)$.],
) <fig:2d>

== Multi-Harmonic $4 times$--$10 times$ Varactor Sweep <subsec:2d_sweep>

Commercial hyperabrupt varactors (e.g., GaAs/Si SMV-series) provide $C_"max" slash C_"min" approx 4 times$--$10 times$. Under lossless-varactor modeling (scaling normalized $omega = 1$ to $f_0 = 1$ GHz maps $Omega = 0.2317$ to $f_"mod" = 232$ MHz, so a 3-harmonic bias spans $232$--$695$ MHz), @tab:2d and @fig:2d demonstrate a clear advantage of *smooth 3-harmonic non-binary modulation* over a pure sinusoid at identical $C_"max" slash C_"min"$:
- Leading with the strictest all-sideband total metric at $10 times$ ($Omega = 0.2317$, $f_"mod" in [0.2885, 2.8848]$), duty-cycle shaping lowers the harmonic mean $C_H = 0.4833$ vs. $0.5750$ (raising the Shlivinski--Hadad ceiling from $1.739 times$ to $2.069 times$), achieving *$I_"BF,tot" = 3.723$ ($1.185 times pi$ / $1.249 times pi slash C_"tot"$)*—a *$+18.4%$ all-sideband gain* over the $10 times$ pure sinusoid, which barely breaks even on all-sideband total reflection ($3.145 = 1.001 times pi$). On carrier-only reflection, the 3-harmonic waveform reaches $I_("BF",0) = 5.309$ ($1.690 times pi$, vs. $1.409 times pi$ for the sinusoid).
- At $6 times$, the 3-harmonic drive already crosses the fringing-inclusive ceiling $pi slash C_"tot"$ on all-sideband total ($1.026 times$, $0.973 times pi$) whereas the sinusoid remains below unity ($0.954 times pi slash C_"tot"$). Across all ratios, CW Rozanov remains locked below unity ($I_("Roz",0) = 19.583 = 0.992 times <= 1.0$, $mu_"eff,2D" = 1.0000000$, $max R_"tot" = 0.99970 <= 1$, balance $4.44 times 10^(-16)$, $rho(M_"2D") = 0.1535$ at $k = 1600$, $N_"UHP" = 0$).

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [2D periodic lossless-varactor metagrating sweep across $C_"max" slash C_"min" in {4 times, 6 times, 10 times}$ with fixed $G_"eff" = 1.0$ (`metagrating_2d_floquet_results.json`, omitting diode $R_s, C_p$). Frequency-domain CW Bode--Fano all-sideband total ($I_"BF,tot"$) and carrier ($I_("BF",0)$) integrals (normalized to $pi$ and $pi slash C_"tot"$) are listed alongside wavelength-domain CW Rozanov ($dif lambda slash d$).],
)[
  #set text(size: 6.85pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (0.86fr, 1.50fr, 0.70fr, 1.50fr, 1.48fr, 0.94fr, 0.94fr),
    inset: (x: 2.6pt, y: 2.45pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 9 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 7 { rgb("#fff7ed") } else { none },
    align: (left, left, right, right, right, right, right),
    [*Ratio*], [*Waveform ($C_"max" slash C_"min"$)*], [*SH Ceil.*], [*$I_"BF,tot"$ ($times pi$ / $times pi slash C_"tot"$)*], [*$I_("BF",0)$ ($times pi$ / $times pi slash C_"tot"$)*], [*$I_("Roz",0)$ ($times 2pi^2$)*], [*$I_"Roz,tot"$ ($times 2pi^2$)*],
    [Static $1 times$], [Constant ($1.00 times$)], [1.000$times$], [2.915 (0.928$times$ / 0.978$times$)], [2.915 (0.928$times$ / 0.978$times$)], [19.568 (0.991$times$)], [19.568 (0.991$times$)],
    [*$4.0 times$*], [Sinusoid ($M=0.600$)], [1.250$times$], [2.704 (0.861$times$ / 0.907$times$)], [3.496 (1.113$times$ / 1.173$times$)], [19.585 (0.992$times$)], [15.025 (0.761$times$)],
    [*$4.0 times$*], [3-Harmonic Non-Binary], [1.359$times$], [2.794 (0.889$times$ / 0.938$times$)], [3.743 (1.191$times$ / 1.256$times$)], [19.585 (0.992$times$)], [14.487 (0.734$times$)],
    [*$6.0 times$*], [Sinusoid ($M=0.714$)], [1.429$times$], [2.843 (0.905$times$ / 0.954$times$)], [3.857 (1.228$times$ / 1.294$times$)], [19.584 (0.992$times$)], [14.296 (0.724$times$)],
    [*$6.0 times$*], [3-Harmonic Non-Binary], [1.628$times$], [3.058 (0.973$times$ / *1.026$times$*)], [4.285 (1.364$times$ / 1.438$times$)], [19.582 (0.992$times$)], [13.972 (0.708$times$)],
    [*$10.0 times$*], [Sinusoid ($M=0.818$)], [1.739$times$], [3.145 (1.001$times$ / 1.055$times$)], [4.426 (1.409$times$ / 1.485$times$)], [19.582 (0.992$times$)], [14.125 (0.716$times$)],
    [*$10.0 times$ (Flag.)*], [*3-Harmonic Non-Binary*], [*2.069$times$*], [*3.723 (1.185$times$ / 1.249$times$)*], [*5.309 (1.690$times$ / 1.782$times$)*], [*19.583 (0.992$times$)*], [*13.560 (0.687$times$)*],
    [*$10.0 times$ (Ref.)*], [5-Harmonic Smooth Sq.], [2.274$times$], [3.757 (1.196$times$ / 1.261$times$)], [5.509 (1.754$times$ / 1.849$times$)], [19.583 (0.992$times$)], [13.850 (0.702$times$)],
  )
] <tab:2d>

// =============================================================================
// Section 4: Sparse Floquet-QCQP Dual SDP
// =============================================================================
= Strictly Monotonic Sparse Floquet-QCQP Dual Bounds <sec:qcqp>

Beyond asymptotic sum rules, finite-thickness absorber design asks: _given thickness $d$, background loss $overline(sigma)$, modulation amplitude budget $|Delta epsilon(x, t)| <= Delta epsilon_"max"$ (or $|Delta C(y, t)| <= Delta C_"max"$), and per-frequency pump budget $w_"pump" (omega_a) <= P_"pump"^"max"$, what is the maximum weighted multi-frequency all-sideband absorption $sum_(a=1)^K w_a (1 - R_"tot"^2 (omega_a))$ achievable by ANY spacetime profile?_

== Banded Formulation and Exact Monotonic Warm-Starting <subsec:qcqp_form>

Extending LTI conservation-law QCQPs~#cref(10, 11, 12) to coupled-harmonic Floquet Maxwell equations, we eliminate the spacetime polarization current $P_epsilon^((a)) = L^((a)) E^((a)) + d^((a))$ across $K$ probe frequencies $omega_a$ and $2 N_H + 1$ Floquet harmonics. At each cell $j$ and time sample $tau_k$, the constitutive box enforces $|P_(epsilon, j)^((a)) (tau_k)|^2 <= Delta epsilon_("max", j)^2 |E_j^((a)) (tau_k)|^2$, while per-frequency active power enforces $w_"pump"^((a)) (E^((a))) <= P_"pump"^"max"$. Cross-frequency shared-medium constraints couple all $K$ frequencies to the same real waveform $Delta epsilon(x, t)$.

Lagrangian duality yields a smooth convex upper bound over $A(phi) succ 0$,
$ D(phi) = c_0 (phi) + 1/4 b(phi)^T A(phi)^(-1) b(phi), $ <eq:dual_sdp>
with exact Danskin gradient $partial_(phi_m) D(phi) = partial_(phi_m) c_0 + (partial_(phi_m) b)^T x^* + (x^*)^T (partial_(phi_m) A) x^*$, $x^* = -1/2 A(phi)^(-1) b(phi)$. Because $A(phi)$ is block-pentadiagonal in 1D ($O(K n_x N_H^3)$ banded Cholesky) and low-rank coupled in 2D (`floquet_qcqp_dual.py`, `metagrating_2d_floquet.py`), dual evaluations take milliseconds on CPU. Tight projected L-BFGS (`m = 40, gtol = 1e-8`), descending $(Delta epsilon, P_"pump"^"max")$ warm-start chaining, and exact Floquet-to-LTI Schur projection eliminate boundary stalling so every monotonicity law ($B_"LTI" (Delta epsilon_1) <= B_"LTI" (Delta epsilon_2)$ and $B_"LTI" <= B_"Floquet" (P_"max" = 0) <= B_"Floquet" (P_"max" > 0)$) holds with `0%` violations. From $x^*$, we project physical *Verlan blueprints* onto the modulation box and refine them under strict Gate~4 feasibility ($A_"verlan,ref" <= B_"Floquet"$ and $max w_"pump" <= P_"pump"^"max"$).

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig3_qcqp_monotonic_atlas.pdf", width: 99%),
  caption: [(a) Strictly monotonic 1D 12-point sparse Floquet-QCQP dual SDP atlas ($omega in {2.5, 4.0, 5.5}$, $d = 0.2, n_x = 8, N_H = 2$, `wave2_qcqp_atlas.json`): 0% monotonicity violations, $max w_"pump" <= 4.8 times 10^(-17)$ at $P_"max" = 0$, and $A_"verlan,ref" <= B_"LTI"$ across all 12 rows (`gap` $1.01 times$--$1.54 times$). (b) Strictly monotonic 2D 6-point varactor QCQP atlas ($omega in {1.1, 2.3}$, $G_"eff" = 1.0$, `metagrating_2d_floquet_results.json`): $B_"LTI,2D" <= B_"Floquet,2D" (0) <= B_"Floquet,2D" (0.05)$ with $A_"verlan,2D" <= B_"LTI,2D"$ across all 6 rows ($1.0002 times$ at `0.30` closes onto a static-achievable point). Inset: shared-medium coupling tightens Floquet bounds by `+12.6% / +10.8%` (1D $K = 2, 4$) and `+12.1% / +13.5%` (2D $K = 2, 3$).],
) <fig:qcqp>

== 1D and 2D Atlases, Tightening, and Honest Comparison Against $B_"LTI"$ <subsec:qcqp_res>

@fig:qcqp and @tab:qcqp establish 100% strict mathematical monotonicity (`strict_monotonicity_passed = true`) across all 12 1D rows, all 6 2D rows, and both multi-frequency sweeps:
- *Multi-Frequency Shared-Medium Tightening:* Coupling $K = 4$ frequencies in 1D (${2.2, 3.2, 4.4, 5.8}$, $Delta epsilon slash overline(epsilon) = 0.30, P_"max" = 0$) tightens $B_"LTI"$ by *$+10.72%$* ($0.4972 -> 0.4439$) and $B_"Floquet"$ by *$+10.82%$* ($0.6368 -> 0.5679$). In 2D ($|Delta C slash overline(C)| = 0.60, P_"max" = 0.05$), coupling $K = 3$ frequencies (${1.1, 2.3, 3.7}$) tightens $B_"Floquet"$ by *$+13.48%$* ($0.8402 -> 0.7270$), compared against realized $A_"verlan,2D" = 0.7179$ ($0.9890 times B_"LTI,2D" = 0.7259$).
- *Honest $A_"verlan,ref" slash B_"LTI"$ Comparison (No Exhibited Floquet Design Exceeds $B_"LTI"$):* Crucially, @tab:qcqp reports the explicit ratio $A_"verlan,ref" slash B_"LTI"$ for every atlas point. Across _all 12 1D rows_ ($A_"verlan,ref" slash B_"LTI" in [0.9945, 1.0000]$) and _all 6 2D rows_ ($A_"verlan,2D" slash B_"LTI,2D" in [0.9835, 1.0000]$), *no exhibited refined Floquet design exceeds the static LTI bound $B_"LTI"$*. To test whether this reflects optimizer limitations, we ran an independent 12-start, 2-harmonic ($M = 2$), 120-iteration L-BFGS-B search at the largest 1D budget ($Delta epsilon slash overline(epsilon) = 0.40$) for $P_"max" in {0, 0.05, 0.20, 10.0}$: every run converged to $A <= 0.47804 <= B_"LTI" = 0.48057$ (matching the optimal static graded slab $0.47804$), because maximizing all-sideband total absorption $1 - R_"tot"^2 = Q_"ohm" - W_"pump"$ penalizes sideband scattering whenever modulation does not induce stronger parametric cooling. Consequently, the `1.0002x` gap at 2D $|Delta C slash overline(C)| = 0.30$ ($0.7118$ vs. $B_"Floquet,2D" = 0.7120$, $B_"LTI,2D" = 0.7118$) represents tight closure onto a _static-achievable_ operating point—not a demonstrated Floquet advantage—while the widening `1.23x`--`1.54x` (1D) and `1.04x`--`1.13x` (2D) gaps at larger budgets quantify open room for tighter Floquet dual constraints or specialized cooling designs.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Strictly monotonic 1D (`wave2_qcqp_atlas.json`, $A_"bg" = 0.4625$) and 2D (`metagrating_2d_floquet_results.json`, $A_"bg,2D" = 0.6544$) sparse Floquet-QCQP dual SDP atlases. Every row passes Gate~4 with 0% monotonicity violations; explicit $A_"ref" slash B_"LTI"$ shows that no exhibited refined design exceeds the static LTI ceiling $B_"LTI"$.],
)[
  #set text(size: 6.75pt)
  #set par(leading: 0.38em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.10fr, 0.56fr, 0.58fr, 0.66fr, 0.74fr, 0.76fr, 0.74fr, 0.66fr, 0.88fr),
    inset: (x: 2.4pt, y: 2.25pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 or y == 13 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 19 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 1 or y == 13 { rgb("#f8fafc") } else { none },
    align: (left, right, right, right, right, right, right, right, right),
    [*Atlas / Regime*], [*Bud.*], [*$P_"pump"^"max"$*], [*$B_"LTI"$*], [*$B_"Floquet"$*], [*$A_"ref"$*], [*$A_"ref" slash B_"LTI"$*], [*$B_"Flq" slash A_"ref"$*], [*$max w_"pump"$ / $rho$*],
    [1D Slab ($n_x=8, K=3$)], [0.10], [0.00], [0.4671], [0.4704], [0.4671], [1.0000], [1.007$times$], [$1.7 times 10^(-17)$ / 0.271],
    [1D Slab ($n_x=8, K=3$)], [0.10], [0.05], [0.4671], [0.4828], [0.4671], [0.9999], [1.034$times$], [$1.2 times 10^(-5)$ / 0.237],
    [1D Slab ($n_x=8, K=3$)], [0.10], [0.20], [0.4671], [0.5200], [0.4671], [0.9999], [1.113$times$], [$7.7 times 10^(-7)$ / 0.269],
    [1D Slab ($n_x=8, K=3$)], [0.20], [0.00], [0.4710], [0.4857], [0.4709], [0.9998], [1.031$times$], [$4.8 times 10^(-17)$ / 0.336],
    [1D Slab ($n_x=8, K=3$)], [0.20], [0.05], [0.4710], [0.5160], [0.4710], [1.0000], [1.095$times$], [$1.1 times 10^(-6)$ / 0.301],
    [1D Slab ($n_x=8, K=3$)], [0.20], [0.20], [0.4710], [0.6004], [0.4708], [0.9995], [1.275$times$], [$1.2 times 10^(-4)$ / 0.352],
    [1D Slab ($n_x=8, K=3$)], [0.30], [0.00], [0.4748], [0.5227], [0.4746], [0.9996], [1.101$times$], [$2.6 times 10^(-17)$ / 0.312],
    [1D Slab ($n_x=8, K=3$)], [0.30], [0.05], [0.4748], [0.5476], [0.4745], [0.9995], [1.154$times$], [$1.4 times 10^(-5)$ / 0.272],
    [1D Slab ($n_x=8, K=3$)], [0.30], [0.20], [0.4748], [0.6389], [0.4747], [0.9997], [1.346$times$], [$1.4 times 10^(-5)$ / 0.301],
    [1D Slab ($n_x=8, K=3$)], [0.40], [0.00], [0.4806], [0.5883], [0.4779], [0.9945], [1.231$times$], [$1.7 times 10^(-17)$ / 0.404],
    [1D Slab ($n_x=8, K=3$)], [0.40], [0.05], [0.4806], [0.6188], [0.4780], [0.9947], [1.295$times$], [$1.9 times 10^(-5)$ / 0.375],
    [1D Slab ($n_x=8, K=3$)], [0.40], [0.20], [0.4806], [0.7361], [0.4780], [0.9947], [1.540$times$], [$4.3 times 10^(-5)$ / 0.373],
    [2D Metagrating ($K=2$)], [0.30], [0.00], [0.7118], [0.7120], [0.7118], [1.0000], [1.0002$times$], [$3.3 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.30], [0.05], [0.7118], [0.7120], [0.7118], [1.0000], [1.0002$times$], [$3.3 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.60], [0.00], [0.7445], [0.7534], [0.7394], [0.9931], [1.019$times$], [$5.7 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.60], [0.05], [0.7445], [0.7759], [0.7394], [0.9931], [1.049$times$], [$-1.2 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.85], [0.00], [0.7706], [0.7903], [0.7581], [0.9837], [1.043$times$], [$-1.1 times 10^(-17)$],
    [2D Metagrating ($K=2$)], [0.85], [0.05], [0.7706], [0.8557], [0.7579], [0.9835], [1.129$times$], [$3.0 times 10^(-11)$],
  )
] <tab:qcqp>

// =============================================================================
// Section 5: Standalone Lean 4.36.0 Certification & TCB
// =============================================================================
= Standalone Lean 4.36.0 Certificates & TCB <sec:lean>

Floating-point SDP duals and numerical monodromy eigenvalues are susceptible to rounding near cone boundaries. We provide a standalone Lean~4.36.0 package `lean_c19/` pinning upstream `mathlib` `v4.36.0` with the five minimal `EMBounds` modules vendored directly (`0` local path dependencies). Running `lake build` (`7,092` jobs) and `lake env lean scripts/check_axioms.lean` confirms all *43 theorems* rely exclusively on `[propext, Classical.choice, Quot.sound]`, with zero `sorry`, zero `native_decide`, and zero custom axioms.

== Compact Rational Certificates & $M_(640)$ Lyapunov Proof <subsec:lean_certs>

Importantly, Certificates~1--3 below certify *compact concrete problem instances* (`Fin 24` and `Fin 8` real variables, with certified rational ceilings 3--8% looser than $D^*$), *not* the larger 1D/2D atlas rows of Section~4. All four certificates (`export_lean_certificates.py`, @tab:lean_certs, @fig:lean) use Rump's preconditioned congruence $R^T A R$ with strict Gershgorin diagonal dominance~#cref(15) and chordal sum-of-cliques decomposition~#cref(14), checked inside Lean's kernel via `decide`:

1. *$n_t = 4$ Gaussian-Integer DFT Floquet-QCQP (`FloquetQCQPBoundCert.lean`, `Fin 24`):* Discretizing $N_H = 1$ Floquet constraints on a 3-point DFT ($n_t = 3$) introduces irrational roots $e^(plus.minus 2 pi i slash 3)$ (`4.98e-5` rounding error; `1.16e-4` residual on the physical background FDFD solution $E_"bg"$). Upgrading to an *$n_t = 4$ DFT* with exact Gaussian-integer roots $zeta_4^k in {1, -i, -1, i} subset Zset[i]$,
   $ cal(F)_4 = mat(1, 1, 1; -i, 1, i; -1, 1, -1; i, 1, -i) in Zset[i]^(4 times 3), $ <eq:dft4>
   dyadic frequencies $Omega = 6$, $omega in {2, 4}$ (active negative-frequency sidebands $omega_(-1) in {-4, -2} < 0$, $P_"pump" <= 0$), and denominator `denP = 160000` reduces coefficient rounding to $4.66 times 10^(-14)$ and the physical residual to $max|op("eq")(E_"bg")| = 1.78 times 10^(-15)$. The Lean theorem (`floquetCool_cert_bound`) applies strictly to exact solutions of the rounded rational constraints and certifies $A <= 611 slash 1000 = 0.611$ ($D^* = 0.592158$, Verlan $0.567582$, SDD margin $0.5184$).
2. *Compact Static LTI (`Fin 24`) & Chordal (`Fin 8`) Certificates:* `StaticLTIBoundCert.lean` ($25 times 25$, `denP = 10000`) certifies $A <= 597 slash 1000 = 0.597$ ($E_"bg"$ residual $2.84 times 10^(-14)$), while `ChordalCliqueBoundCert.lean` decomposes a $9 times 9$ sparse instance into two $7 times 7$ cliques (`SparsePSD`) certifying $A <= 774 slash 1000 = 0.774$.
3. *$32 times 32$ Lyapunov Weyl Contraction on $M_(640)$ (`LyapunovChampionCert.lean`):* We export the SciPy FP64 `k = 640` CN monodromy matrix $M_(640)$ of `champion_2a_pulse` ($n_x = 16$, $rho(M_(640)) = 0.274406$, matching $k = 1280$'s `0.274405` to 5 digits). Lean verifies four $32 times 32$ integer Rump--Gershgorin witnesses proving $P succ 0$, $(907 slash 1000) I prec P prec (31451 slash 1000) I$, and $(345 slash 1000)^2 P - hat(M)^T P hat(M) succ 0$, then applies `lyapunov_perturbation_of_checkInt` ($delta_"cert" = 33 slash 100000 > delta_"exact" = 3.16 times 10^(-4)$) to prove $norm(M_(640) x)_P <= (348 slash 1000) norm(x)_P$ for all $x in Rset^(32)$. Note that `hDelta` rigorously covers rational-export rounding of $M_(640)$, *not* continuum PDE time-discretization error.

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig4_lean4_certification.pdf", width: 99%),
  caption: [(a) Compact exact-rational Lean~4.36.0 QCQP certificates (`Fin 24` / `Fin 8`, `wave3_lean_export_meta.json`) vs. continuous dual optima $D^*$ and Verlan designs (certified bounds are 3--8% looser than $D^*$). Upgrading `FloquetQCQPBoundCert` to an $n_t = 4$ Gaussian-integer DFT lowers the $E_"bg"$ residual from $1.16 times 10^(-4)$ ($n_t = 3$) to $1.78 times 10^(-15)$ (the Lean theorem applies to exact solutions of the rounded rational constraints). (b) CN monodromy convergence across `k_steps` $in {64, 80, 320, 640, 1280}$ alongside the Lean-checked $32 times 32$ Weyl contraction ceiling $rho_"rig" <= 0.348$ on the exported FP64 matrix $M_(640)$ of `champion_2a_pulse` ($rho = 0.274406$).],
) <fig:lean>

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Compact machine-checked Lean~4.36.0 certificates (`wave3_lean_export_meta.json`, pure kernel `decide`, `0 sorry`, `0 native_decide`, `[propext, Classical.choice, Quot.sound]`; QCQP certs cover `Fin 24`/`Fin 8` instances, not the full Section~4 atlases).],
)[
  #set text(size: 6.75pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.42fr, 1.54fr, 0.80fr, 1.18fr, 0.82fr, 1.18fr, 0.54fr),
    inset: (x: 2.4pt, y: 2.45pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 5 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 2 { rgb("#ecfdf5") } else { none },
    align: (left, left, left, right, right, right, right),
    [*Certificate Theorem*], [*Compact Instance Certified*], [*Dim / Scale*], [*Quant. / $E_"bg"$ Res.*], [*Cont. Opt.*], [*Lean 4 Cert. Bound*], [*SDD*],
    [`staticLTI_cert_bound`], [Static LTI (`Fin 24`, $n_x=6, K=2$)], [$25 times 25$, `1e4`], [`2.9e-15` / `2.8e-14`], [$D^* = 0.5655$], [*$<= 597 slash 1000 = 0.597$*], [0.179],
    [`floquetCool_cert_bound`], [Floquet (`Fin 24`, $n_t=4$ DFT, $P<=0$)], [$25 times 25$, `1.6e5`], [*`4.7e-14` / `1.8e-15`*], [$D^* = 0.5922$], [*$<= 611 slash 1000 = 0.611$*], [0.518],
    [`chordal_cert_bound`], [Sparse 2-clique (`Fin 8`, `SparsePSD`)], [$2 times 7 times 7$], [`2.9e-15` / `3.5e-15`], [$D^* = 0.7183$], [*$<= 774 slash 1000 = 0.774$*], [0.829],
    [`champion_lyapunov_...`], [Champ. `2A` FP64 $M_(640)$ (`k=640`)], [$32 times 32$ ($times 4$)], [$delta = 3.16e$-4 $< 3.3e$-4], [$rho = 0.2744$], [*$norm(M_(640) x)_P <= 0.348 norm(x)_P$*], [0.899],
  )
] <tab:lean_certs>

== Transparent Trusted Computing Base (TCB) <subsec:tcb>

@tab:tcb strictly separates what is proved inside Lean~4's kernel from the explicit premises and Python bridges outside the kernel. In particular, `CauchyFloquetNoGo.lean` (22 theorems) is an *algebraic and measure-theoretic proof skeleton*—NOT a Lean proof of complex-analytic PDE scattering theory: it passes $mu = 1$ explicitly into `hFaraday1`, proves DC harmonic decoupling ($E_perp = 0$) independently in the output tuple, and links the wavelength-domain function $S_(00)$ to the DC derivative value $S'_(00) (0)$ solely through the explicit finite-zero Cauchy--Blaschke premise `hCauchy` (without formalizing `HasDerivAt` or singular inner factors). The pure-algebraic unit-sample lemma is named candidly `harmonicMean_unit_permeability`.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Trusted Computing Base (TCB) and formalization scope across `lean_c19/` (`43` audited theorems in `scripts/check_axioms.lean`, `0 sorry`, `0 native_decide`, standard axioms `[propext, Classical.choice, Quot.sound]` only).],
)[
  #set text(size: 6.85pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.25fr, 2.35fr, 2.25fr),
    inset: (x: 2.8pt, y: 2.5pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 5 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else { none },
    align: (left, left, left),
    [*Lean 4 Module*], [*Machine-Checked Inside Lean 4 Kernel*], [*Explicit Premises / TCB Outside Kernel*],
    [`ShlivinskiHadadCheck` (7 thms)], [Rozanov constant bounds, parallel $R L$ equivalence, harmonic $<=$ arithmetic mean, $|S_(00)| <= R_"tot"$ log hierarchy, exact discrete $D$--$B$ Yee energy balance.], [Physical identification of discrete Yee fields with continuum Maxwell fields.],
    [`CauchyFloquetNoGo` (22 thms, *proof skeleton*)], [Discrete Faraday+PEC induction, $O(omega_0)$ telescoping ($S'_(00) (0) = -2 i d mu_"eff"$), Blaschke factor algebra, Lebesgue `setIntegral` hierarchy, syntactic `(a)->(b)->(c)` wiring.], [Complex-analytic `hCauchy` (no `HasDerivAt` link or singular factor), `hStable`, `hNoGain` ($|S_(00)| <= 1$), $mu = 1$ passed in `hFaraday1`, and $Omega d -> infinity$ limit for $mu(t)$.],
    [`FloquetQCQPCert` + 3 Certs (7 thms)], [Weak duality (`bound_of_certMatrix_psd`), exact integer Rump--Gershgorin SDD & chordal scatter via kernel `decide`, rational bounds on compact `Fin 24`/`Fin 8` `IntMixedQCQP`s.], [Python export of rounded rational matrices (`Obj, Eq, Le`); $n_t = 4$ DFT gives $E_"bg"$ residual $1.78 times 10^(-15)$ (theorem applies to exact solutions of the rounded constraints; no Lean feasibility witness).],
    [`LyapunovStabilityCert` + Cert (7 thms)], [Exact integer Rump--Gershgorin proofs of $P succ 0$, $alpha I prec P prec beta I$, $hat(rho)^2 P - hat(M)^T P hat(M) succ 0$, exponential decay, and Weyl contraction $norm(M_(640) x)_P <= 0.348 norm(x)_P$.], [SciPy FP64 assembly of the `k = 640` CN monodromy $M_(640)$ and operator-2-norm rounding margin `hDelta` ($<= 33 slash 100000$; covers rounding only, not PDE discretization error).],
  )
] <tab:tcb>

// =============================================================================
// Section 6: Reproducibility & Outlook
// =============================================================================
= Reproducibility & Hardware Outlook <sec:outlook>

All Python solvers, JSON artifacts, Lean~4.36.0 proofs, vector figure generators, and the interactive explorer are released at `v1.0.1` in #link(paper_repo)[`https://github.com/kitdev-ai/spacetime-em-floquet-bounds`] and #link(paper_showcase)[`https://floquet.pages.dev/`]. Every result reproduces on a standard CPU (zero GPU, $< 2.5$ GiB RAM; requires Python~3.12+ and `elan` for Lean~4.36.0) via:
```sh
bash verify_all.sh
```
which runs the physics/phase/gain audits (`~17 s`), checks JSON monotonicity and Gate~4, automatically fetches the prebuilt Mathlib cache (`lake exe cache get`) on first setup if missing, compiles `lean_c19/`, and audits all 43 theorems in `scripts/check_axioms.lean` (`~30 s` after first-time Mathlib cache setup). Full solver regeneration finishes in under 6 minutes on a single CPU core.

Three concrete extensions follow directly: (1) replacing Solver~2's quasi-static evanescent CN verifier with an independent full-wave volumetric 2D FDTD/FEM validation of the $10 times$ 3-harmonic varactor metagrating; (2) adding commercial varactor diode parasitics (series resistance $R_s$ and package capacitance $C_p$) to quantify hardware-limited CW Bode--Fano gains in S/C/X-band; and (3) assembling small Yee--Floquet stencils and rational feasibility witnesses directly inside Lean~4 while connecting `CauchyFloquetNoGo` to Mathlib's complex analysis library.

// =============================================================================
// References (100% Verified, Preserving All DOIs & arXiv IDs)
// =============================================================================
#set heading(numbering: none)
#show heading.where(level: 1): it => {
  v(0.55em, weak: true)
  block(sticky: true)[
    #set text(size: 10.0pt, weight: "bold", fill: rgb("#0f172a"))
    #it.body
  ]
  v(0.20em, weak: true)
}

= References

#[
#set text(size: 7.3pt)
#set par(leading: 0.39em, first-line-indent: 0pt, justify: true, spacing: 0.30em)
#let refitem(num, body) = [#block(breakable: false)[
  #grid(columns: (2.1em, 1fr), [#text(weight: "semibold")[\[#num\]]], body)
] #label("ref" + str(num))]
#refitem(1)[K. N. Rozanov, "Ultimate thickness to bandwidth ratio of radar absorbers," _IEEE Trans. Antennas Propag._ *48*(8), 1230--1234 (2000). doi:`10.1109/8.884491`.]
#refitem(2)[H. W. Bode, _Network Analysis and Feedback Amplifier Design_ (D. Van Nostrand, New York, 1945).]
#refitem(3)[R. M. Fano, "Theoretical limitations on the broadband matching of arbitrary impedances," _J. Franklin Inst._ *249*(1), 57--83 (1950). doi:`10.1016/0016-0032(50)90006-8`.]
#refitem(4)[J. M. Manley and H. E. Rowe, "Some general properties of nonlinear elements---Part I. General energy relations," _Proc. IRE_ *44*(7), 904--913 (1956). doi:`10.1109/JRPROC.1956.275145`.]
#refitem(5)[E. Galiffi, R. Tirole, S. Yin, H. Li, S. Vezzoli, P. A. Huidobro, M. G. Silveirinha, R. Sapienza, A. Alù, and J. B. Pendry, "Photonics of time-varying media," _Adv. Photonics_ *4*(1), 014002 (2022). doi:`10.1117/1.AP.4.1.014002`, arXiv:`2111.08640`.]
#refitem(6)[A. Shlivinski and Y. Hadad, "Beyond the Bode--Fano bound: Wideband impedance matching for short pulses using temporal switching of transmission-line parameters," _Phys. Rev. Lett._ *121*(20), 204301 (2018). doi:`10.1103/PhysRevLett.121.204301`, arXiv:`1805.03704`.]
#refitem(7)[Z. Hayran and F. Monticone, "Beyond the Rozanov bound on electromagnetic absorption via periodic temporal modulations," _Phys. Rev. Applied_ *21*(4), 044007 (2024). doi:`10.1103/PhysRevApplied.21.044007`, arXiv:`2305.07235`.]
#refitem(8)[M. Wang, Z. Li, M. S. Mirmoosa, and X. Wang, "Experimental observation of metasurface absorption beyond the Rozanov bound via temporal modulation," (2026). doi:`10.48550/arXiv.2611.38686`, arXiv:`2611.38686`.]
#refitem(9)[A. Shlivinski and Y. Hadad, "Sum rules and bounds on the reflection by linear time-varying loads," (2026). doi:`10.48550/arXiv.2612.38205`, arXiv:`2612.38205`.]
#refitem(10)[Z. Kuang and O. D. Miller, "Computational bounds to light-matter interactions via local conservation laws," _Phys. Rev. Lett._ *125*(26), 263607 (2020). doi:`10.1103/PhysRevLett.125.263607`, arXiv:`2008.13325`.]
#refitem(11)[S. Molesky, P. Chao, W. Jin, and A. W. Rodriguez, "Global $bb(T)$ operator bounds on electromagnetic scattering: Upper bounds on far-field cross sections," _Phys. Rev. Research_ *2*(3), 033172 (2020). doi:`10.1103/PhysRevResearch.2.033172`, arXiv:`2001.11531`.]
#refitem(12)[G. Angeris, J. Vučković, and S. Boyd, "Heuristic methods and performance bounds for photonic design," _Opt. Express_ *29*(2), 2827--2854 (2021). doi:`10.1364/OE.415052`, arXiv:`2011.08002`.]
#refitem(13)[P. Chao, B. Strekha, R. Kuate Defo, S. Molesky, and A. W. Rodriguez, "Physical limits in electromagnetism," _Nat. Rev. Phys._ *4*, 543--559 (2022). doi:`10.1038/s42254-022-00468-w`, arXiv:`2109.05667`.]
#refitem(14)[L. Vandenberghe and M. S. Andersen, "Chordal graphs and semidefinite optimization," _Found. Trends Optim._ *1*(4), 241--433 (2015). doi:`10.1561/2400000006`.]
#refitem(15)[S. M. Rump, "Verification of positive definiteness," _BIT Numer. Math._ *46*(2), 433--452 (2006). doi:`10.1007/s10543-006-0056-1`.]
#refitem(16)[L. de Moura and S. Ullrich, "The Lean 4 theorem prover and programming language," in _Automated Deduction -- CADE 28_, LNCS *12699*, 625--635 (Springer, 2021). doi:`10.1007/978-3-030-79876-5_37`.]
#refitem(17)[IEEE Standards Association, _IEEE Std 1597.1-2008: IEEE Standard for Validation of Computational Electromagnetics Computer Modeling and Simulations_ (2008). doi:`10.1109/IEEESTD.2008.4957854`.]
]
