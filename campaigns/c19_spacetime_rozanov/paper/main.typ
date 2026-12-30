// Publication-grade 8-page PRL / Optica + ITP two-column Typst manuscript
// Compiled to paper/spacetime_em_floquet_bounds.pdf (100% content parity with paper/main.tex)

// Optional: add full author surname, affiliation, and email before arXiv submission
#let paper_author = "Mohit (kitdev-ai)"
#let paper_affil = "Independent Research / EM Discovery Lab"
#let paper_date = "December 30, 2026"
#let paper_release = "v1.0.0"
#let paper_repo = "https://github.com/kitdev-ai/spacetime-em-floquet-bounds"
#let paper_showcase = "https://floquet.kitdev.ai"

#set page(
  paper: "us-letter",
  margin: (top: 0.62in, bottom: 0.64in, left: 0.60in, right: 0.60in),
  columns: 2,
  header: context {
    if counter(page).get().first() > 1 [
      #set text(size: 7.4pt, fill: luma(100))
      #grid(
        columns: (1fr, auto),
        [Machine-Verified Cauchy--Floquet Bounds, Sparse Floquet-QCQP, and 2D Varactor Metagratings],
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

#set columns(gutter: 13pt)
#set text(font: "New Computer Modern", size: 8.75pt, lang: "en")
#set par(justify: true, leading: 0.50em, first-line-indent: 1em, spacing: 0.50em)
#set math.equation(numbering: "(1)")
#set heading(numbering: "1.1")

#show heading.where(level: 1): it => {
  v(0.70em, weak: true)
  block(sticky: true)[
    #set text(size: 10.3pt, weight: "bold", fill: rgb("#0f172a"))
    #counter(heading).display() #h(0.35em) #it.body
  ]
  v(0.28em, weak: true)
}

#show heading.where(level: 2): it => {
  v(0.52em, weak: true)
  block(sticky: true)[
    #set text(size: 9.3pt, weight: "bold", fill: rgb("#1e3a5f"))
    #counter(heading).display() #h(0.3em) #it.body
  ]
  v(0.26em)
}

#show raw.where(block: false): it => text(font: "DejaVu Sans Mono", size: 7.2pt, fill: rgb("#1e293b"), it)
#show raw.where(block: true): it => block(
  fill: rgb("#f8fafc"),
  stroke: 0.5pt + rgb("#cbd5e1"),
  inset: (x: 6.5pt, y: 4.5pt),
  radius: 2.5pt,
  width: 100%,
  text(font: "DejaVu Sans Mono", size: 7.2pt, it),
)

#show figure.caption: it => {
  set text(size: 7.85pt, fill: rgb("#1e293b"))
  set par(leading: 0.46em, first-line-indent: 0pt, justify: true)
  it
}

#let thmcounter = counter("theorem")
#let theorem(title, body) = {
  thmcounter.step()
  v(0.32em)
  block(
    fill: rgb("#f8fafc"),
    stroke: (left: 2.2pt + rgb("#0f3d75"), rest: 0.4pt + rgb("#cbd5e1")),
    inset: (x: 6.8pt, y: 5.0pt),
    radius: (right: 2.5pt),
    width: 100%,
    breakable: false,
  )[
    #set par(first-line-indent: 0pt)
    *Theorem #context thmcounter.display() (#title).* #emph(body)
  ]
  v(0.32em)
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
      #text(size: 13.4pt, weight: "bold", fill: rgb("#0f172a"))[
        Machine-Verified Cauchy--Floquet Bounds, Sparse Floquet-QCQP, \ and Realizable 2D Varactor Metagratings Beyond Classical Limits
      ]
    ]
    #v(0.48em)
    #text(size: 10.0pt, weight: "semibold")[#paper_author] \
    #text(size: 8.5pt, style: "italic", fill: luma(75))[#paper_affil] \
    #v(0.14em)
    #text(size: 7.9pt, fill: luma(90))[#paper_date #h(0.45em) $dot.c$ #h(0.45em) Release #raw(paper_release) #h(0.45em) $dot.c$ #h(0.45em) #link(paper_repo)[#raw("github.com/kitdev-ai/spacetime-em-floquet-bounds")] #h(0.45em) $dot.c$ #h(0.45em) #link(paper_showcase)[#raw("floquet.kitdev.ai")]]
  ]
  #v(0.46em)
  #block(
    fill: rgb("#f8fafc"),
    stroke: 0.5pt + rgb("#cbd5e1"),
    inset: (x: 9pt, y: 7pt),
    radius: 3pt,
    width: 100%,
  )[
    #set text(size: 8.15pt)
    #set par(leading: 0.48em, justify: true, first-line-indent: 0pt)
    *Abstract.* Time-varying electromagnetic media break time-translation invariance and challenge classical linear time-invariant (LTI) bandwidth bounds—specifically the wavelength-domain Rozanov limit ($I_"Roz" <= 2 pi^2$) and the frequency-domain Bode--Fano limit ($I_"BF" <= pi slash C$). Yet claims of "beyond-Rozanov" or "beyond-Bode--Fano" absorption frequently conflate continuous-wave (CW) steady-state scattering with synchronized pulse interference, overlook sub-threshold parametric reflection gain, rely on physically unrealizable modulation swings, or lack rigorous stability and convexity guarantees. Here we establish a unified analytical, multi-solver computational, convex-duality, and machine-verified Lean~4.36.0 framework resolving exactly when periodic spacetime modulation can and cannot surpass classical limits. First, we prove and numerically verify the *Cauchy--Floquet Non-Magnetic CW No-Go Theorem*: for any Floquet-stable ($rho(M) < 1$), local, non-bianisotropic, non-magnetic ($mu equiv 1$), damped-Drude ($gamma > 0$) PEC-backed slab, DC Faraday integration forces $mu_"eff" equiv 1$ identically at all finite modulation frequencies $Omega$ (verified to $1.06 times 10^(-9)$), whereas time-modulated permeability $mu(t)$ interpolates from the arithmetic mean $overline(mu)$ ($Omega d -> 0$) to the harmonic mean $chevron.l mu^(-1) chevron.r^(-1)$ only as $Omega d -> infinity$. Crucially, we prove by direct counterexample ($rho(M) = 0.927 < 1, N_"UHP" = 0, max |S_(00)| = 1.1006 > 1$) that passive scattering ($|S_(00) (omega)| <= 1$ on $Rset$) is an independent hypothesis not implied by positive constitutive parameters. Second, across four cross-validated regimes (IEEE~1597.1 FSV $max "GDM" <= 0.0206$, energy balance $< 5 times 10^(-15)$, 5-layer stability audits), we quantify CW parametric cooling ($w_"pump" in [-0.00547, -0.00070]$), fully disclose arrival-phase synchronization and spectral-wing redistribution in zero-pump resistive pulses (peak $21.91 = 1.110 times$ vs. 16-phase average $14.09 = 0.714 times < 1$), and demonstrate a physically realizable 2D periodic varactor metagrating at commercial hyperabrupt capacitance ratios $C_"max" slash C_"min" in {4 times, 6 times, 10 times}$ (fixed $G_"eff" = 1.0$): at $10 times$, a smooth 3-harmonic non-binary waveform beats $pi$ on both CW carrier ($1.690 times pi$) and CW all-sideband total ($1.185 times pi$, $+18.4%$ over a pure sinusoid) while strictly obeying the 2D CW Rozanov ceiling ($I_("Roz",0) = 0.992 times <= 1$). Third, we solve 1D and 2D sparse coupled-harmonic Floquet-QCQP dual SDPs achieving 100% strict monotonicity (`0%` violations), $+10.82%$ (1D) and $+13.48%$ (2D) multi-frequency tightening, and $1.000 times$--$1.54 times$ bound--design gaps. Finally, we formalize 43 standalone Lean~4.36.0 theorems (`0 sorry`, `0 native_decide`, standard axioms only), including an exact $n_t = 4$ Gaussian-integer DFT Floquet-QCQP certificate with zero quantization defect ($1.78 times 10^(-15)$ on $E_"bg"$) and a converged $32 times 32$ Lyapunov Weyl contraction proof ($norm(M_"true" x)_P <= 0.348 norm(x)_P$).
  ]
  #v(0.50em)
]

// =============================================================================
// Section 1: Introduction
// =============================================================================
= Introduction <sec:intro>

Fundamental bounds on electromagnetic bandwidth and thickness govern every passive radar absorber, impedance-matching network, and metasurface. For any linear, time-invariant (LTI), causal, passive metal-backed slab of thickness $d$ and static relative permeability $mu_s$, Rozanov's sum rule~#cref(1) bounds the wavelength-integrated reflectance as
$ I_"Roz" := 1/d integral_0^infinity ln(1/(|r(lambda)|)) dif lambda <= 2 pi^2 mu_s, $ <eq:rozanov>
while for a lumped shunt load $R_L parallel C$ driven through a matched line, the Bode--Fano limit~#cref(2, 3) constrains the frequency-domain integral to $I_"BF" := integral_0^infinity ln(1 slash |r(omega)|) dif omega <= pi slash (R_L C)$. Both bounds follow from applying Cauchy's integral theorem to a reflection coefficient $r(omega)$ that is holomorphic and contractive ($|r| <= 1$) in the upper half-plane (UHP), combined with its asymptotic behavior at $omega -> 0$ (Rozanov) or $omega -> infinity$ (Bode--Fano).

Time-varying and spacetime-modulated media break time-translation invariance, coupling an incident frequency $omega_0$ to a discrete Floquet harmonic ladder $omega_n = omega_0 + n Omega$ governed by Manley--Rowe power relations~#cref(4, 5). Landmark works have demonstrated temporal switching beyond Bode--Fano for short pulses~#cref(6), periodic modulation beyond Rozanov under specific excitation or dispersive settings~#cref(7), and sum rules for periodic linear time-varying (LTV) loads showing that reactance modulation enlarges the CW Bode--Fano ceiling by the inverse harmonic mean $chevron.l C(t)^(-1) chevron.r slash overline(C)^(-1)$~#cref(8). Parallel advances in convex quadratic-constraint (QCQP) duality for LTI electromagnetism~#cref(9, 10, 11, 12) have yielded tight, shape-independent numerical bounds, yet extensions to coupled-harmonic Floquet systems with explicit parametric pump-power budgets and machine-checked formal certificates remain largely uncharted.

A rigorous scientific accounting of spacetime-modulated absorbers must resolve four recurring pitfalls:
1. *Metric conflation:* Comparing frequency-domain Bode--Fano ratios ($dif omega$) against wavelength-domain Rozanov ratios ($dif lambda slash d$), or reporting carrier-only $|S_(00)|$ suppression without accounting for sideband scattering $R_"tot" = (sum_n |S_(n 0)|^2)^(1/2)$ and pump power $w_"pump"$.
2. *Pulse synchronization vs. CW steady state:* Mistaking arrival-phase-synchronized pulse interference ($I_"pulse" > 2 pi^2$) for an unconditional CW violation when the arrival-phase average obeys $2 pi^2$.
3. *Unrealizable modulation and denominator gaming:* Achieving inflated Bode--Fano multipliers via extreme capacitance ratios ($C_"max" slash C_"min" > 50 times$) or shrinking reference conductances $G_"eff"$ inside the denominator.
4. *Numerical instability and formalization gaps:* Reporting unstable Floquet designs (parametric lasing $rho(M) >= 1$ or UHP poles), non-monotonic unconverged dual SDP bounds, or formal certificates with unquantized physical-constraint defects.

In this work, we close all four gaps simultaneously in a self-contained, CPU-reproducible computational and Lean~4.36.0~#cref(15) verification pipeline (release `v1.0.0`, repository #link(paper_repo)[`github.com/kitdev-ai/spacetime-em-floquet-bounds`], interactive explorer #link(paper_showcase)[`floquet.kitdev.ai`]):
- We establish the exact *Cauchy--Floquet Non-Magnetic CW No-Go Theorem* (Section~2), separating the exact all-$Omega$ non-magnetic invariant ($mu equiv 1 => mu_"eff" equiv 1$) from finite-$Omega$ modulated-$mu(t)$ homogenization and proving by direct counterexample that $|S_(00)| <= 1$ on $Rset$ is an independent hypothesis.
- We cross-validate four canonical physical regimes (CW slabs with parametric cooling, synchronized zero-pump pulses with complete 16-phase and spectral-wing disclosure, CW Floquet Bode--Fano $R parallel C(t)$, and minimum-phase active non-Foster absorbers) across three independent solvers and a 5-layer stability audit (Section~2).
- We design a realistic 2D periodic varactor metagrating at commercial hyperabrupt capacitance ratios $C_"max" slash C_"min" in {4 times, 6 times, 10 times}$ with fixed matched load $G_"eff" = 1.0$, demonstrating that a smooth 3-harmonic non-binary waveform beats $pi$ on both CW carrier and CW all-sideband total reflection where a pure sinusoid stalls, while strictly obeying CW Rozanov (Section~3).
- We formulate and solve strictly monotonic 1D and 2D sparse coupled-harmonic Floquet-QCQP dual SDPs with zero monotonicity violations and tight Verlan blueprints (Section~4).
- We deliver a standalone Lean~4.36.0 formalization of 43 audited theorems (`0 sorry`, `0 native_decide`, standard axioms only), introducing an exact $n_t = 4$ Gaussian-integer DFT certificate eliminating constraint quantization error ($< 10^(-13)$) alongside a converged $32 times 32$ Lyapunov Weyl contraction proof and an explicit Trusted Computing Base (TCB) boundary table (Section~5).

// =============================================================================
// Section 2: Solvers, Stability & Cauchy-Floquet No-Go Theorem
// =============================================================================
= Multi-Solver Verification & Cauchy--Floquet CW Ceiling <sec:nogo>

== Three-Way Solvers and 5-Layer Stability Audit <subsec:gate0>

To prevent solver artifacts from masquerading as physical breakthroughs, every 1D spacetime slab ($x in [0, d]$, PEC at $x = d$, free space at $x < 0$, modulation period $T = 2 pi slash Omega$) is verified across three independent numerical engines (normalized units $c = epsilon_0 = mu_0 = 1$):
1. *Inhomogeneous Coupled-Harmonic Floquet FDFD:* Block-Thomas solver for time-periodic $epsilon(x, t) > 0$, $sigma(x, t) >= 0$, and damped Drude--Lorentz auxiliary polarization ($gamma > 0$), enforcing the exact causal radiation boundary condition $H_n (0) = -op("sgn")(omega_n) E_n (0)$ for all sidebands including negative-frequency channels $omega_n = omega_0 + n Omega < 0$.
2. *Exact Energy-Conserving $D$--$B$ Crank--Nicolson Yee FDTD:* Implicit staggered-grid scheme whose discrete Poynting--Work identity $Delta cal(E) + Q_"ohm" = P_"in" - P_"refl" + W_"pump"$ holds to machine precision ($< 5 times 10^(-15)$).
3. *4th-Order Summation-by-Parts Runge--Kutta (SBP-RK4):* High-order explicit PDE cross-validator.

Gate~0 validation (`results/gate0_verification.json`, @tab:gate0) confirms 2nd-order spatial convergence against 4-layer analytical Fresnel ($p = 2.00017$, max err $3.44 times 10^(-5)$), lossless traveling-wave Manley--Rowe conservation with active $omega_n < 0$ sidebands to $4.31 times 10^(-15)$, agreement with the Hayran--Monticone modulated Drude slab~#cref(7) ($mu_"eff" = 0.9999999$, balance $6.44 times 10^(-15)$, $rho(M) = 0.6972$, $N_"UHP" = 0$) and Shlivinski--Hadad $R parallel C(t)$ scaling~#cref(8), and 3-way solver agreement on a 2-harmonic traveling-wave slab at IEEE~1597.1 Feature Selective Validation (FSV)~#cref(16) $max "GDM" = 0.00241$ ($> 20 times$ tighter than $0.05$). Every candidate must pass a mandatory *5-layer stability audit*: (L1) converged Crank--Nicolson Floquet monodromy spectral radius $rho(M) < 0.95$ with numerical Lyapunov witness $P succ 0$; (L2) UHP Nyquist argument-principle winding count $N_"UHP" = 0$ of $det A(omega)$; (L3) 1000-cycle broadband white-noise impulse decay $= 0.0$ and BIBO boundedness; (L4) exact energy balance $< 10^(-11)$; and (L5) 3-way FSV $max "GDM" < 0.05$.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Gate~0 solver verification (`gate0_verification.json`) and Crank--Nicolson monodromy `k_steps` convergence (`referee_p0_audits.json`). All champions converge cleanly by `k = 640` (matching `k = 1280` to 3--6 digits) and pass all 5 stability layers.],
)[
  #set text(size: 6.95pt)
  #set par(leading: 0.40em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.55fr, 0.72fr, 0.72fr, 0.76fr, 0.85fr, 0.82fr, 0.60fr, 0.95fr, 0.88fr),
    inset: (x: 2.6pt, y: 2.5pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 or y == 6 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 11 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 6 { rgb("#f8fafc") } else { none },
    align: (left, right, right, right, right, right, center, right, left),
    [*Benchmark / Champion*], [*`k=64`*], [*`k=80`*], [*`k=320`*], [*`k=640` (Conv.)*], [*`k=1280`*], [*$N_"UHP"$*], [*Energy Bal.*], [*Key Metric*],
    [Gate~0 1A: 4-Layer Fresnel], [---], [---], [---], [---], [---], [0], [$5.6 times 10^(-14)$], [$p = 2.00017$],
    [Gate~0 2: Manley--Rowe], [---], [---], [---], [---], [---], [0], [$4.4 times 10^(-15)$], [MR $4.3 times 10^(-15)$],
    [Gate~0 3A: Mod. Drude], [---], [---], [---], [$0.6972$], [---], [0], [$6.4 times 10^(-15)$], [$mu_"eff" = 1.0000$],
    [Gate~0 4: 3-Way Travel.], [---], [---], [---], [$0.4852$], [---], [0], [$3.5 times 10^(-15)$], [GDM `0.00241`],
    [`champion_1a_cw` ($n_x=16$)], [0.5371], [0.4455], [0.2050], [*0.1976*], [0.1957], [0], [$2.9 times 10^(-15)$], [GDM `0.0181`],
    [`champion_1b_cw_cool`], [0.2976], [0.2210], [0.1419], [*0.1358*], [0.1340], [0], [$1.7 times 10^(-15)$], [GDM `0.0206`],
    [`champion_2p_resist`], [0.3138], [---], [0.0376], [*0.0309*], [---], [0], [$8.7 times 10^(-15)$], [GDM `0.0066`],
    [`champion_2a_pulse` ($n_x=24$)], [0.4417], [0.3888], [0.2803], [*0.274425*], [0.274423], [0], [$3.3 times 10^(-15)$], [GDM `0.0053`],
    [`champion_2a_pulse` ($n_x=16$)], [0.3490], [0.3200], [0.274413], [*0.274406*], [0.274405], [0], [Lean 4 cert.], [$rho_"rig" <= 0.348$],
    [2D Varactor $10 times$ Flag.], [---], [---], [---], [*0.1535* (`1600`)], [---], [0], [$4.4 times 10^(-16)$], [GDM `0.00380`],
  )
] <tab:gate0>

== Cauchy--Floquet Non-Magnetic CW No-Go Theorem <subsec:thm1>

A central result of our analysis is a sharp characterization of *why* non-magnetic time-modulated slabs cannot beat the static Rozanov bound in passive CW steady state—and the exact loopholes that break when any hypothesis is relaxed.

#theorem("Cauchy--Floquet Non-Magnetic CW Ceiling")[
  Consider a 1D (or deeply subwavelength 2D) local, non-bianisotropic, non-magnetic ($mu equiv 1$) PEC-backed $T$-periodic slab of thickness $d$ with bounded positive $epsilon(x, t) > 0$, $sigma(x, t) >= 0$, and damped Drude--Lorentz dispersion ($omega_p^2(x, t) >= 0$, strictly positive damping $gamma > 0$, excluding lossless London plasmas $gamma = 0$) under CW steady-state scattering $S_(00) (omega)$:
  1. *(All-$Omega$ Non-Magnetic Invariant).* Because $mu equiv 1$ has zero AC Fourier harmonics ($mu_n = 0$ for $n != 0$), at $omega_0 = 0$, DC Faraday's law $partial_x E_0 = 0$ and PEC $E_0 (d) = 0$ force $E_0 equiv 0$. Under Floquet stability ($rho(M) < 1$, invertibility of the non-DC operator $A_perp$), all AC harmonics vanish identically ($E_perp equiv 0$)—even for spatially graded traveling waves $epsilon(x - v t)$. First-order $O(omega_0)$ Faraday integration yields $S_(00) (omega_0) = -1 - 2 i d omega_0 + O(omega_0^2)$, hence $mu_"eff" equiv 1$ for all finite $Omega > 0$.
  2. *(Full-Spectrum Cauchy--Blaschke Identity).* By UHP holomorphy of $S_(00) (omega)$ ($N_"UHP" = 0$),
     $ I_0^"full" &= 1/d integral_0^infinity ln(1/(|S_(00) (lambda)|)) dif lambda \ &= 2 pi^2 - pi/d sum_k |op("Im") lambda_(z,k)| <= 2 pi^2. $ <eq:cauchy_blaschke>
  3. *(Independent Passive-Scattering Hypothesis).* Time-varying $epsilon(x, t) > 0$ is parametrically pumped (active), not passive; $rho(M) < 1$ alone does *not* imply $|S_(00) (omega)| <= 1$ on $Rset$. Under the explicit additional hypothesis $|S_(00) (omega)| <= 1$ on $Rset$, every measurable finite band $B subset.eq (0, infinity)$ obeys $I_"tot" (B) <= I_0 (B) <= 2 pi^2 approx 19.7392$.
]

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig1_cauchy_floquet_nogo.pdf", width: 99%),
  caption: [(a) Direct 1D coupled-harmonic FDFD verification (`referee_p0_audits.json`): for non-magnetic slabs ($mu equiv 1$), $mu_"eff" equiv 1.000000000$ ($max|mu_"eff" - 1| = 1.06 times 10^(-9)$) across all finite $Omega d in [0.01, 20]$. By contrast, modulated permeability $mu(t) = 2(1 + 0.6 cos Omega t)$ drives nonzero $norm(E_perp ("DC")) in [0.063, 6.49]$ and interpolates from $overline(mu) = 2.0$ ($Omega d -> 0$) through a dip $1.523$ ($Omega d = 1.0$) toward $chevron.l mu^(-1) chevron.r^(-1) = 1.6$ only as $Omega d -> infinity$. Callout: sub-threshold parametric reflection gain ($max|S_(00)| = 1.1006 > 1$) at strict Floquet stability ($rho(M) = 0.927, N_"UHP" = 0$). (b) Regime~2P purely resistive zero-pump pulse ($W_"pump" equiv 0$): 16-phase arrival-time sweep demonstrating synchronized peak $1.110 times$ ($21.91$) vs. trough $0.396 times$ ($7.81$) and phase average $0.714 times$ ($14.09$), matching CW $0.751 times$ ($14.83$) despite nearly constant Ohmic absorption $Q_"ohm" slash E_"in"$ at $Delta t_0 = 0$ vs. $0.25 T$.],
) <fig:nogo>

Two critical physical subtleties are proved directly in @fig:nogo(a) (`referee_p0_audits.json`):
- *Finite-$Omega$ Modulated Permeability $mu(t)$:* Unlike $mu equiv 1$, periodically modulated $mu(t) = 2(1 + 0.6 cos Omega t)$ ($overline(mu) = 2.000$, harmonic mean $1.600$) introduces a nonzero DC source $i n Omega mu_n H_0 != 0$ ($H_0 = 2$) in AC Faraday's law, driving $norm(E_perp (omega_0 = 0)) in [0.063, 6.49]$. Direct FDFD (`d = 0.2, nx = 40, N_H = 8, sig = 2.0`) shows $mu_"eff" (Omega)$ starts at the arithmetic mean $1.9999 -> 2.0$ ($Omega d = 0.01$), dips to $1.5231$ ($Omega d = 1.0$), and approaches the constant-flux harmonic mean $1.6059 -> 1.600$ only as $Omega d -> infinity$. Thus $mu_"eff" = chevron.l mu^(-1) chevron.r^(-1)$ is an asymptotic fast-modulation limit, *not* an identity at finite $Omega$.
- *Sub-Threshold Parametric Reflection Gain:* For `d = 0.2, eps_0 = 4.0, eps_cos = 1.55, sig_0 = 0.35, Omega = 7.85`, converged monodromy ($k = 640$) confirms strict Floquet stability ($rho(M) = 0.9266 < 1, N_"UHP" = 0$) yet parametric pumping produces $max|S_(00)| = 1.1006 > 1$ at $omega = 3.868$ ($max R_"tot" = 1.2654$, $w_"pump" = +0.771$). Out-of-band gain makes $ln(1 slash |S_(00)|) < 0$, allowing finite-band $I_0 (B) > 2 pi^2$ via the same global Cauchy trade-off as Regime~4 unless $|S_(00)| <= 1$ is enforced.

== Four Cross-Verified Physical Regimes & Regime 2P Disclosure <subsec:regimes>

@tab:wave1 summarizes all four discovered and cross-validated regimes with strictly separated narrow (`[0.4, 4.0]`) vs. wide (`[0.05, 40]`) integration bands, deduplicated `2A`, finite-$Omega$ HB+RK4 evaluation of `3A-hi`, and converged `k_steps = 640` monodromies.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Master Wave~1 cross-verified regime taxonomy (`wave1_discovery_results.json`, `wave1_wave2_refinements.json`, `referee_p0_audits.json`). Narrow `[0.4, 4.0]` and wide `[0.05, 40]` CW bands are reported on separate rows with static unmodulated twins in brackets; all monodromies are converged at `k_steps = 640` (all audited 1D champions pass 5/5 stability layers with $N_"UHP" = 0$, 1000-cycle decay $= 0.0$, and energy balance $< 5 times 10^(-15)$).],
)[
  #set text(size: 6.85pt)
  #set par(leading: 0.40em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.52fr, 0.96fr, 1.32fr, 1.00fr, 0.92fr, 0.86fr, 0.54fr, 0.60fr, 0.84fr),
    inset: (x: 2.5pt, y: 2.55pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 10 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 5 or y == 7 { rgb("#f8fafc") } else { none },
    align: (left, left, right, right, right, right, right, right, left),
    [*Regime & Champion*], [*Exc. / Band*], [*$I_0$ ($eta_0$) [Stat.]*], [*$I_"tot"$ ($eta_"tot"$)*], [*$I_"ohm"$ / $Q_"ohm"$*], [*$w_"pump"$ (avg/max)*], [*$beta_"OOB"$*], [*$rho(M)$*], [*FSV GDM*],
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
- *Regime 1 (CW Spacetime Slabs):* Both `1A` and `1B` saturate near $98.5%$ of $2 pi^2$ on `[0.05, 40]` without ever exceeding $1.0 times$, confirming Theorem~1. Remarkably, `Champion 1B` exhibits strict broadband *CW parametric cooling* ($w_"pump" in [-0.00547, -0.00070] < 0$ across `[0.4, 4.0]`, wide-band mean $-0.00313$), extracting $0.55%$ of incident power back into the pump while passing all 5 stability layers ($rho(M) = 0.1358$, 3-way GDM $= 0.0206$).
- *Regime 2P (Synchronized Zero-Pump Pulse — Full Phase & Wing Disclosure):* Purely resistive switching ($sigma(x, t) >= 0$, static $epsilon$, exact $W_"pump" slash E_"in" = 0.00000$) reaches peak $I_"pulse" = 21.913$ ($1.110 times$ Rozanov; SBP-RK4 $21.894$, GDM $= 0.0066$, converged $rho(M) = 0.0309$). However, our 16-phase arrival-time sweep (@fig:nogo(b)) transparently exposes two essential caveats: (i) shifting arrival time by $T slash 4$ drops $I_"pulse"$ by $38%$ ($21.913 -> 13.636 = 0.691 times$) at *identical* Ohmic absorption ($0.714$ vs. $0.715$), and the 16-phase average is $14.092$ ($0.714 times < 1$), closely matching its CW integral $I_0^"CW" = 14.828$ ($0.751 times$); (ii) while $max|R_"eff"| = 0.702 <= 1$ inside the $10%$ spectral cutoff (`[0.658, 5.0]`), relaxing the cutoff reveals spectral-wing redistribution spikes ($1.776$ at $1%$, $5.048$ at $0.1%$, $5.249$ on `[0.15, 20]`). Beyond-Rozanov pulse integrals on resistive slabs are thus genuine *synchronized-pulse* effects whose phase-averaged performance obeys the CW ceiling.
- *Regimes 3 & 4:* In CW Bode--Fano $R parallel C(t)$ (`3A` 3-harmonic, `3A-hi` $M = 0.95$ verified at finite $Omega = 0.25$ via HB + RK4 with GDM `0.00010 / 0.00003`), reactance modulation genuinely shatters $pi$ on carrier, total, and Ohmic metrics simultaneously ($2.715 times$ / $1.889 times$ and $3.095 times$ / $2.044 times$, unconditional Floquet stability $rho(M) ~ 10^(-70)$). In Regime~4, a minimum-phase active non-Foster slab ($max op("Im") omega_p = -0.0125$, $max op("Im") omega_z = -0.025$) achieves $I_"pos" = 97.65$ ($4.947 times$) paid exactly by out-of-band gain $I_"neg" = -77.87$ ($I_"net" = 19.78 approx 2 pi^2$).

// =============================================================================
// Section 3: 2D Periodic Varactor Spacetime Metagrating
// =============================================================================
= Realizable 2D Periodic Varactor Metagrating <sec:2d>

To bridge 1D circuits (`Regime 3`) and practical 2D microwave metasurfaces without unrealizable capacitance swings or denominator gaming, we analyze a 2D periodic PEC-strip / varactor-slot metagrating (`p = 0.08`, slot width `g = 0.02`, backed by lossy dielectric spacer `d = 0.30`, $epsilon_"sub" = 1.0$, $sigma_"sub" = 0.25$ on a PEC ground plane) under normal TM incidence (`metagrating_2d_floquet.py`).

== Honest Solver Taxonomy and Un-Gameable Normalization <subsec:2d_tax>

- *Solver 1 (Frequency Domain):* Zero-thickness periodic PEC-strip / varactor-slot 2D TM modal-Galerkin Bloch--Floquet integral equation solver ($N_"slot" = 3$ pulse basis functions, $25$ spatial Bloch orders $q in [-12, 12] times 33$ temporal harmonics $n in [-16, 16] = 825$ space-time channels). On the subwavelength band $omega in [0.04, 75.0] < omega_"WR" = 2 pi slash p = 78.54$, all $q != 0$ orders are evanescent ($max$ diffracted power $= 5.63 times 10^(-13)$), contributing $5.4%$ static 2D fringing capacitance ($C_"fringe,2D" = 0.0541$). An explicit diffractive check above Wood--Rayleigh cutoff at $omega = 90.0 > 78.54$ verifies active propagating $q = plus.minus 1$ diffraction ($|r_"diff"|^2 = 1.155 times 10^(-2)$, energy balance $1.11 times 10^(-16)$).
- *Solver 2 (Time-Domain Verifier):* Coupled Floquet-mode / quasi-static evanescent-admittance Crank--Nicolson (CN) verifier coupling a 1D $q = 0$ staggered Yee spacer line to static ($omega -> 0$) lumped evanescent matrices $C_"evan" parallel G_"evan"$ summed over $q != 0$ Bloch orders (sharing the slot projection `P_slot` with Solver~1; accurate for $omega << omega_"WR"$, *not* a full volumetric 2D spatial Yee FDTD solver).
- *Zero Denominator Gaming & Apples-to-Apples Metrics:* Load conductance is fixed at the matched value $G_"eff" equiv 1.0$ ($overline(C)_"eff" = 1.0$, $C_"tot" = 1.0541$). Frequency-domain CW Bode--Fano integrals ($dif omega$) are normalized strictly to the un-gameable static port-shunt ceilings $pi slash overline(C)_"eff" = pi = 3.1416$ and $pi slash C_"tot" = 2.9803$ (the static 2D LTI twin yields $I_"BF,stat" = 2.915 < 2.980 < 3.142$), and reported side-by-side with—never conflated against—wavelength-domain CW Rozanov integrals ($dif lambda slash d$ vs. $2 pi^2$).

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig2_varactor_metagrating_2d.pdf", width: 99%),
  caption: [(a) Realistic commercial hyperabrupt varactor ratio sweep ($C_"max" slash C_"min" in {4 times, 6 times, 10 times}$, fixed matched load $G_"eff" equiv 1.0$) comparing pure sinusoid vs. smooth 3-harmonic non-binary waveforms on CW carrier ($I_("BF",0)$) and CW all-sideband total ($I_"BF,tot"$) Bode--Fano integrals against the un-gameable static ceilings $pi slash overline(C)_"eff" = 3.142$ and $pi slash C_"tot" = 2.980$. At $10 times$, the 3-harmonic waveform beats $pi$ on both carrier ($1.690 times pi$) and total ($1.185 times pi$, $+18.4%$ over sinusoid total $1.001 times pi$) while strictly obeying CW Rozanov ($0.992 times <= 1$). (b) Flagship $10 times$ 3-harmonic cross-validation between 2D Bloch--Floquet FDFD and the CN-TD verifier (GDM `0.00380 / 0.00536`, $rho(M_"2D") = 0.1535, N_"UHP" = 0$); inset compares one period of $C(t) slash overline(C)$ for the 3-harmonic vs. sinusoidal drive.],
) <fig:2d>

== Realistic $4 times$--$10 times$ Hyperabrupt Varactor Discovery <subsec:2d_sweep>

Commercial hyperabrupt microwave varactor diodes (e.g., GaAs/Si SMV-series) achieve $C_"max" slash C_"min" approx 4 times$--$10 times$. @tab:2d and @fig:2d reveal a clear, realizable advantage of *smooth non-binary multi-harmonic modulation* over single-tone sinusoidal pumping at identical $C_"max" slash C_"min"$ ratios:
- At $6 times$, the 3-harmonic waveform already crosses the $pi slash C_"tot"$ all-sideband ceiling ($1.026 times$) while the pure sinusoid fails ($0.954 times$).
- At $10 times$ (flagship, $Omega = 0.2317$, $f_"mod" in [0.2885, 2.8848]$), duty-cycle shaping lowers the harmonic mean $C_H = 0.4833$ vs. $0.5750$ for a sinusoid, boosting the Shlivinski--Hadad ceiling from $1.739 times$ to $2.069 times$ and achieving *$I_("BF",0) = 5.309$ ($1.690 times pi$ / $1.782 times pi slash C_"tot"$)* and *$I_"BF,tot" = 3.723$ ($1.185 times pi$ / $1.249 times pi slash C_"tot"$)*—a *$+18.4%$ all-sideband total gain* over the $10 times$ sinusoid ($1.001 times pi$). Meanwhile, CW Rozanov stays locked at $I_("Roz",0) = 19.583$ ($0.992 times <= 1.0$) with $mu_"eff,2D" = 1.0000000$, zero gain ($max R_"tot" = 0.99970 <= 1$), balance $4.44 times 10^(-16)$, $rho(M_"2D") = 0.1535$, $N_"UHP" = 0$, and Solver~2 FSV GDM `0.00380 / 0.00536`.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [2D periodic varactor metagrating sweep across commercial hyperabrupt ratios $C_"max" slash C_"min" in {4 times, 6 times, 10 times}$ with fixed matched load $G_"eff" = 1.0$ (`metagrating_2d_floquet_results.json`, bit-for-bit synced). Both frequency-domain CW Bode--Fano ($dif omega$, normalized to $pi$ and $pi slash C_"tot"$) and wavelength-domain CW Rozanov ($dif lambda slash d$, normalized to $2 pi^2$) are reported side-by-side.],
)[
  #set text(size: 7.0pt)
  #set par(leading: 0.40em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (0.88fr, 1.52fr, 0.72fr, 1.48fr, 1.48fr, 0.95fr, 0.95fr),
    inset: (x: 2.8pt, y: 2.65pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 9 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 7 { rgb("#fff7ed") } else { none },
    align: (left, left, right, right, right, right, right),
    [*Ratio*], [*Waveform ($C_"max" slash C_"min"$)*], [*SH Ceil.*], [*$I_("BF",0)$ ($times pi$ / $times pi slash C_"tot"$)*], [*$I_"BF,tot"$ ($times pi$ / $times pi slash C_"tot"$)*], [*$I_("Roz",0)$ ($times 2pi^2$)*], [*$I_"Roz,tot"$ ($times 2pi^2$)*],
    [Static $1 times$], [Constant ($1.00 times$)], [1.000$times$], [2.915 (0.928$times$ / 0.978$times$)], [2.915 (0.928$times$ / 0.978$times$)], [19.568 (0.991$times$)], [19.568 (0.991$times$)],
    [*$4.0 times$*], [Sinusoid ($M=0.600$)], [1.250$times$], [3.496 (1.113$times$ / 1.173$times$)], [2.704 (0.861$times$ / 0.907$times$)], [19.585 (0.992$times$)], [15.025 (0.761$times$)],
    [*$4.0 times$*], [3-Harmonic Non-Binary], [1.359$times$], [3.743 (1.191$times$ / 1.256$times$)], [2.794 (0.889$times$ / 0.938$times$)], [19.585 (0.992$times$)], [14.487 (0.734$times$)],
    [*$6.0 times$*], [Sinusoid ($M=0.714$)], [1.429$times$], [3.857 (1.228$times$ / 1.294$times$)], [2.843 (0.905$times$ / 0.954$times$)], [19.584 (0.992$times$)], [14.296 (0.724$times$)],
    [*$6.0 times$*], [3-Harmonic Non-Binary], [1.628$times$], [4.285 (1.364$times$ / 1.438$times$)], [3.058 (0.973$times$ / *1.026$times$*)], [19.582 (0.992$times$)], [13.972 (0.708$times$)],
    [*$10.0 times$*], [Sinusoid ($M=0.818$)], [1.739$times$], [4.426 (1.409$times$ / 1.485$times$)], [3.145 (1.001$times$ / 1.055$times$)], [19.582 (0.992$times$)], [14.125 (0.716$times$)],
    [*$10.0 times$ (Flag.)*], [*3-Harmonic Non-Binary*], [*2.069$times$*], [*5.309 (1.690$times$ / 1.782$times$)*], [*3.723 (1.185$times$ / 1.249$times$)*], [*19.583 (0.992$times$)*], [*13.560 (0.687$times$)*],
    [*$10.0 times$ (Ref.)*], [5-Harmonic Smooth Sq.], [2.274$times$], [5.509 (1.754$times$ / 1.849$times$)], [3.757 (1.196$times$ / 1.261$times$)], [19.583 (0.992$times$)], [13.850 (0.702$times$)],
  )
] <tab:2d>

// =============================================================================
// Section 4: Sparse Floquet-QCQP Dual SDP
// =============================================================================
= Strictly Monotonic Sparse Floquet-QCQP Dual Bounds <sec:qcqp>

Beyond asymptotic sum rules, practical absorber design asks: *given a finite thickness $d$, background loss $overline(sigma)$, modulation amplitude budget $|Delta epsilon(x, t)| <= Delta epsilon_"max"$ (or $|Delta C(y, t)| <= Delta C_"max"$), and per-frequency parametric pump budget $w_"pump" (omega_a) <= P_"pump"^"max"$, what is the maximum weighted multi-frequency absorption $sum_(a=1)^K w_a A(omega_a)$ achievable by ANY spacetime profile?*

== Banded Formulation and Exact Monotonic Warm-Starting <subsec:qcqp_form>

Extending LTI conservation-law QCQPs~#cref(9, 10, 11) to coupled-harmonic Floquet Maxwell equations, we algebraically eliminate the spacetime polarization current $P_epsilon^((a)) = L^((a)) E^((a)) + d^((a))$ across $K$ probe frequencies $omega_a$ and $2 N_H + 1$ Floquet harmonics. At each cell $j$ and time collocation sample $tau_k$, the real constitutive box enforces quadratic inequalities $|P_(epsilon, j)^((a)) (tau_k)|^2 <= Delta epsilon_("max", j)^2 |E_j^((a)) (tau_k)|^2$, while per-frequency active power enforces the quadratic Floquet pump budget $w_"pump"^((a)) (E^((a))) <= P_"pump"^"max"$. Cross-frequency shared-medium constraints enforce that the *same* real permittivity waveform $Delta epsilon(x, t)$ governs all $K$ frequencies simultaneously.

Lagrangian duality yields a smooth convex upper bound over the open positive-definite cone $A(phi) succ 0$,
$ D(phi) = c_0 (phi) + 1/4 b(phi)^T A(phi)^(-1) b(phi), $ <eq:dual_sdp>
with exact Danskin envelope gradient $partial_(phi_m) D(phi) = partial_(phi_m) c_0 + (partial_(phi_m) b)^T x^* + (x^*)^T (partial_(phi_m) A) x^*$, where $x^* = -1/2 A(phi)^(-1) b(phi)$. Because $A(phi)$ is block-pentadiagonal in 1D (factored in $O(K n_x N_H^3)$ via banded Cholesky) and low-rank coupled in 2D (`floquet_qcqp_dual.py`, `metagrating_2d_floquet.py`), every dual evaluation runs in milliseconds on a CPU. Any feasible $phi$ gives a valid upper bound; however, naive cold-started L-BFGS can stall near the cone boundary and violate theoretical monotonicity laws ($B_"LTI" (Delta epsilon_1) <= B_"LTI" (Delta epsilon_2)$ and $B_"LTI" <= B_"Floquet" (P_"max" = 0) <= B_"Floquet" (P_"max" > 0)$). We eliminate stalling via tight projected L-BFGS (`m = 40, gtol = 1e-8`), descending $(Delta epsilon, P_"pump"^"max")$ warm-start chaining, and exact Floquet-to-LTI Schur projection. From the primal optimizer $x^*$, we project physical spacetime *Verlan blueprints* $Delta epsilon(x, t)$ onto the modulation box and apply strict feasibility refinement (Gate~4: $A_"verlan" <= B_"Floquet"$ and $max w_"pump" <= P_"pump"^"max"$).

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig3_qcqp_monotonic_atlas.pdf", width: 99%),
  caption: [(a) Strictly monotonic 1D 12-point sparse Floquet-QCQP dual SDP atlas ($omega in {2.5, 4.0, 5.5}$, $d = 0.2, n_x = 8, N_H = 2$, `wave2_qcqp_atlas.json`): every monotonicity law holds with 0% violations, $P_"max" = 0$ designs obey $max w_"pump" <= 4.8 times 10^(-17)$, and bound--design gaps span $1.01 times$--$1.54 times$. (b) Strictly monotonic 2D 6-point varactor metagrating QCQP atlas ($omega in {1.1, 2.3}$, $G_"eff" = 1.0$, `metagrating_2d_floquet_results.json`): $B_"LTI,2D" <= B_"Floquet,2D" (0) <= B_"Floquet,2D" (0.05)$ with $1.000 times$--$1.129 times$ gaps. Inset: shared-medium multi-frequency coupling tightens Floquet bounds by `+12.6% / +10.8%` (1D $K = 2, 4$) and `+12.1% / +13.5%` (2D $K = 2, 3$).],
) <fig:qcqp>

== 1D and 2D Monotonic Atlases & Multi-Frequency Tightening <subsec:qcqp_res>

@fig:qcqp and @tab:qcqp document 100% strict mathematical monotonicity (`strict_monotonicity_passed = true`) across all 12 1D atlas points, all 6 2D atlas points, and both multi-frequency tightening sweeps:
- *Multi-Frequency Coupling:* Enforcing a shared medium across $K = 4$ frequencies in 1D (${2.2, 3.2, 4.4, 5.8}$, $Delta epsilon slash overline(epsilon) = 0.30, P_"max" = 0$) tightens the LTI bound by *$+10.72%$* ($0.4972 -> 0.4439$) and the Floquet bound by *$+10.82%$* ($0.6368 -> 0.5679$). In 2D ($|Delta C slash overline(C)| = 0.60, P_"max" = 0.05$), coupling $K = 3$ frequencies (${1.1, 2.3, 3.7}$) tightens the Floquet bound by *$+13.48%$* ($0.8402 -> 0.7270$), leaving a *$1.013 times$* gap to the realized 2D Verlan design ($0.7179$).
- *Bound--Design Gap Closure:* In 1D at $Delta epsilon slash overline(epsilon) = 0.10, P_"max" = 0$, the Verlan design ($0.4671$) closes to *$1.01 times$* of $B_"Floquet" = 0.4704$ with $max w_"pump" = 1.7 times 10^(-17)$ and $rho(M) = 0.271$. In 2D at $|Delta C slash overline(C)| = 0.30$, the gap closes to *$1.000 times$* ($A_"verlan,2D" = 0.7118$ vs. $B_"Floquet,2D" = 0.7120$), and across all 6 2D rows every Verlan design outperforms $A_"bg,2D" = 0.6544$ with gaps $1.000 times$--$1.129 times$.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Strictly monotonic 1D (`wave2_qcqp_atlas.json`, $A_"bg" = 0.4625$) and 2D (`metagrating_2d_floquet_results.json`, $A_"bg,2D" = 0.6544$) sparse Floquet-QCQP dual SDP atlases. Every row passes Gate~4 with 0% monotonicity violations and strict pump-budget satisfaction.],
)[
  #set text(size: 7.0pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.15fr, 0.68fr, 0.68fr, 0.72fr, 0.80fr, 0.85fr, 0.72fr, 0.92fr),
    inset: (x: 3.0pt, y: 2.45pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 or y == 13 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 19 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 1 or y == 13 { rgb("#f8fafc") } else { none },
    align: (left, right, right, right, right, right, right, right),
    [*Atlas / Regime*], [*Budget*], [*$P_"pump"^"max"$*], [*$B_"LTI"$*], [*$B_"Floquet"$*], [*$A_"verlan,ref"$*], [*Gap*], [*$max w_"pump"$ / $rho$*],
    [1D Slab ($n_x=8, K=3$)], [0.10], [0.00], [0.4671], [0.4704], [0.4671], [*1.01$times$*], [$1.7 times 10^(-17)$ / 0.271],
    [1D Slab ($n_x=8, K=3$)], [0.10], [0.05], [0.4671], [0.4828], [0.4671], [*1.03$times$*], [$1.2 times 10^(-5)$ / 0.237],
    [1D Slab ($n_x=8, K=3$)], [0.10], [0.20], [0.4671], [0.5200], [0.4671], [1.11$times$], [$7.7 times 10^(-7)$ / 0.269],
    [1D Slab ($n_x=8, K=3$)], [0.20], [0.00], [0.4710], [0.4857], [0.4709], [*1.03$times$*], [$4.8 times 10^(-17)$ / 0.336],
    [1D Slab ($n_x=8, K=3$)], [0.20], [0.05], [0.4710], [0.5160], [0.4710], [1.10$times$], [$1.1 times 10^(-6)$ / 0.301],
    [1D Slab ($n_x=8, K=3$)], [0.20], [0.20], [0.4710], [0.6004], [0.4708], [1.28$times$], [$1.2 times 10^(-4)$ / 0.352],
    [1D Slab ($n_x=8, K=3$)], [0.30], [0.00], [0.4748], [0.5227], [0.4746], [1.10$times$], [$2.6 times 10^(-17)$ / 0.312],
    [1D Slab ($n_x=8, K=3$)], [0.30], [0.05], [0.4748], [0.5476], [0.4745], [1.15$times$], [$1.4 times 10^(-5)$ / 0.272],
    [1D Slab ($n_x=8, K=3$)], [0.30], [0.20], [0.4748], [0.6389], [0.4747], [1.35$times$], [$1.4 times 10^(-5)$ / 0.301],
    [1D Slab ($n_x=8, K=3$)], [0.40], [0.00], [0.4806], [0.5883], [0.4779], [1.23$times$], [$1.7 times 10^(-17)$ / 0.404],
    [1D Slab ($n_x=8, K=3$)], [0.40], [0.05], [0.4806], [0.6188], [0.4780], [1.29$times$], [$1.9 times 10^(-5)$ / 0.375],
    [1D Slab ($n_x=8, K=3$)], [0.40], [0.20], [0.4806], [0.7361], [0.4780], [1.54$times$], [$4.3 times 10^(-5)$ / 0.373],
    [2D Metagrating ($K=2$)], [0.30], [0.00], [0.7118], [0.7120], [*0.7118*], [*1.000$times$*], [$3.3 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.30], [0.05], [0.7118], [0.7120], [*0.7118*], [*1.000$times$*], [$3.3 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.60], [0.00], [0.7445], [0.7534], [*0.7394*], [*1.019$times$*], [$5.7 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.60], [0.05], [0.7445], [0.7759], [*0.7394*], [*1.049$times$*], [$-1.2 times 10^(-18)$],
    [2D Metagrating ($K=2$)], [0.85], [0.00], [0.7706], [0.7903], [*0.7581*], [*1.043$times$*], [$-1.1 times 10^(-17)$],
    [2D Metagrating ($K=2$)], [0.85], [0.05], [0.7706], [0.8557], [*0.7579*], [1.129$times$], [$3.0 times 10^(-11)$],
  )
] <tab:qcqp>

// =============================================================================
// Section 5: Lean 4 Machine-Checked Certification & Transparent TCB
// =============================================================================
= Standalone Lean 4.36.0 Certification & TCB <sec:lean>

Floating-point SDP dual solutions and numerical monodromy eigenvalues are vulnerable to rounding near the boundary of the positive-definite cone. To elevate our bounds and stability guarantees to machine-checked rigor, we built a standalone Lean~4.36.0 package `lean_c19/` pinning upstream `mathlib` `v4.36.0` with the five minimal `EMBounds` core files vendored directly (`0` local path dependencies). Running `lake build` (`7,092` jobs) and `lake env lean scripts/check_axioms.lean` verifies all *43 theorems* using *exclusively* the three standard Lean axioms `[propext, Classical.choice, Quot.sound]`, with zero `sorry`, zero `native_decide`, and zero custom axioms.

== Exact $n_t = 4$ Gaussian-Integer DFT & Converged Lyapunov Proofs <subsec:lean_certs>

Our four concrete certificates (`export_lean_certificates.py`, @tab:lean_certs, @fig:lean) use Rump's preconditioned congruence $R^T A R$ with strict Gershgorin diagonal dominance~#cref(14) and chordal sum-of-cliques decomposition~#cref(13), evaluated purely inside Lean's kernel via `decide`:

1. *Zero-Quantization-Defect Floquet-QCQP (`FloquetQCQPBoundCert.lean`):* A subtle formalization hazard arises when discretizing $N_H = 1$ Floquet constraints on a 3-point DFT grid ($n_t = 3$), because $e^(plus.minus 2 pi i slash 3) = -1/2 plus.minus i sqrt(3)/2$ is irrational: rounding to integer matrices introduces a `4.98e-5` coefficient error, causing the exact physical background FDFD solution $E_"bg"$ to violate the Lean equality constraints `hEq = 0` by `1.16e-4`. We eliminate this defect completely by upgrading to an *$n_t = 4$ DFT* whose roots of unity $zeta_4^k in {1, -i, -1, i} subset Zset[i]$ are *exact Gaussian integers*:
   $ cal(F)_4 = mat(1, 1, 1; -i, 1, i; -1, 1, -1; i, 1, -i) in Zset[i]^(4 times 3), $ <eq:dft4>
   combined with dyadic frequencies $Omega = 6$, $omega in {2, 4}$ (active negative-frequency sidebands $omega_(-1) in {-4, -2} < 0$, $P_"pump" <= 0$) and common denominator `denP = 160000`. The resulting $25 times 25$ integer QCQP has coefficient quantization error $4.66 times 10^(-14)$ and exact physical feasibility $max|op("eq")(E_"bg")| = 1.78 times 10^(-15)$, machine-certifying $A <= 611 slash 1000 = 0.611$ ($D^* = 0.592158$, Verlan $0.567582$, SDD margin $0.5184$).
2. *Static LTI & Chordal Sum-of-Cliques Certificates:* `StaticLTIBoundCert.lean` ($25 times 25$, `denP = 10000`) certifies $A <= 597 slash 1000 = 0.597$ ($max|op("eq")(E_"bg")| = 2.84 times 10^(-14)$), while `ChordalCliqueBoundCert.lean` decomposes a $9 times 9$ sparse certificate into two overlapping $7 times 7$ cliques (`SparsePSD`) certifying $A <= 774 slash 1000 = 0.774$.
3. *Converged $32 times 32$ Lyapunov Weyl Contraction (`LyapunovChampionCert.lean`):* Rather than certifying an unconverged coarse-step monodromy, we verify `k_steps` convergence up to $k = 1280$ (@fig:lean(b), @tab:gate0) and export the converged `k = 640` 32-dimensional CN monodromy of `champion_2a_pulse` ($rho_"true" = 0.274406$, matching $k = 1280$ to 6 digits and $n_x = 24$ to 4 digits). Lean checks four $32 times 32$ exact integer Rump--Gershgorin witnesses proving $P succ 0$, $(907 slash 1000) I prec P prec (31451 slash 1000) I$, and $(345 slash 1000)^2 P - hat(M)^T P hat(M) succ 0$, then applies the formal Weyl perturbation theorem `lyapunov_perturbation_of_checkInt` ($delta_"cert" = 33 slash 100000 > delta_"exact" = 3.16 times 10^(-4)$) to prove $norm(M_"true" x)_P <= (348 slash 1000) norm(x)_P < norm(x)_P$ for all $x in Rset^(32)$.

#figure(
  placement: top,
  scope: "parent",
  image("figures/fig4_lean4_certification.pdf", width: 99%),
  caption: [(a) Lean~4.36.0 exact-rational QCQP certificates (`wave3_lean_export_meta.json`) compared against continuous dual optima $D^*$ and realized Verlan designs. Upgrading `FloquetQCQPBoundCert` to an $n_t = 4$ Gaussian-integer DFT reduces the physical $E_"bg"$ constraint defect from $1.16 times 10^(-4)$ ($n_t = 3$) to exact zero ($1.78 times 10^(-15)$). (b) Crank--Nicolson monodromy convergence across `k_steps` $in {64, 80, 320, 640, 1280}$ for Wave~1 champions, alongside the machine-checked $32 times 32$ Lyapunov Weyl contraction ceiling $rho_"rig" <= 348 slash 1000 = 0.348$ certified on `champion_2a_pulse` at converged $k = 640$ ($rho_"true" = 0.274406$).],
) <fig:lean>

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Concrete machine-checked Lean~4.36.0 certificates (`wave3_lean_export_meta.json`, pure kernel `decide`, 0 `sorry`, 0 `native_decide`, `[propext, Classical.choice, Quot.sound]`).],
)[
  #set text(size: 6.85pt)
  #set par(leading: 0.39em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.42fr, 1.50fr, 0.80fr, 1.18fr, 0.86fr, 1.18fr, 0.56fr),
    inset: (x: 2.5pt, y: 2.6pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 5 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else if y == 2 { rgb("#ecfdf5") } else { none },
    align: (left, left, left, right, right, right, right),
    [*Certificate Theorem*], [*Problem Certified*], [*Dim / Scale*], [*Quant. / $E_"bg"$ Res.*], [*Cont. Opt.*], [*Lean 4 Cert. Bound*], [*SDD*],
    [`staticLTI_cert_bound`], [Static LTI FDFD-QCQP ($n_x=6, K=2$)], [$25 times 25$, `1e4`], [`2.9e-15` / `2.8e-14`], [$D^* = 0.5655$], [*$<= 597 slash 1000 = 0.597$*], [0.179],
    [`floquetCool_cert_bound`], [Floquet-QCQP ($n_t=4$ DFT, $omega_(-1)<0, P<=0$)], [$25 times 25$, `1.6e5`], [*`4.7e-14` / `1.8e-15`*], [$D^* = 0.5922$], [*$<= 611 slash 1000 = 0.611$*], [0.518],
    [`chordal_cert_bound`], [4-cell Sparse QCQP (2-clique `SparsePSD`)], [$2 times 7 times 7$], [`2.9e-15` / `3.5e-15`], [$D^* = 0.7183$], [*$<= 774 slash 1000 = 0.774$*], [0.829],
    [`champion_lyapunov_...`], [Champ. `2A` conv. `k=640` CN monodromy], [$32 times 32$ ($times 4$)], [$delta = 3.16e$-4 $< 3.3e$-4], [$rho = 0.2744$], [*$norm(M x)_P <= 0.348 norm(x)_P$*], [0.899],
  )
] <tab:lean_certs>

== Transparent Trusted Computing Base (TCB) <subsec:tcb>

In accordance with ITP/CPP formal-verification standards, @tab:tcb explicitly separates what is proved inside the Lean~4.36.0 kernel from the explicit modeling hypotheses and Python-to-Lean bridges outside the kernel. In particular, `CauchyFloquetNoGo.lean` (22 theorems) is framed transparently as a *machine-checked algebraic and measure-theoretic proof skeleton*: it syntactically composes Part~(a) (discrete Faraday+PEC induction and $O(omega_0)$ telescoping giving $-op("Im")(S'_(00) (0)) slash (2 d) = 1$) into Part~(b) (Cauchy--Blaschke upper bound) and Part~(c) (`MeasureTheory.setIntegral` finite-band hierarchy), conditioned on explicit hypotheses `hCauchy` (complex-analytic Cauchy/Poisson--Jensen sum rule), `hStable` (invertibility of the homogeneous non-DC operator $A_perp$), and `hNoGain` ($0 < norm(S_(00)) <= 1$ on $Rset$), while explicitly restricting `cauchy_floquet_modulated_mu_nogo` to the constant-flux $Omega d -> infinity$ limit.

#figure(
  placement: top,
  scope: "parent",
  kind: table,
  supplement: [Table],
  caption: [Trusted Computing Base (TCB) and formalization scope across `lean_c19/` (`43` audited theorems in `scripts/check_axioms.lean`, `0 sorry`, `0 native_decide`, standard axioms `[propext, Classical.choice, Quot.sound]` only).],
)[
  #set text(size: 7.0pt)
  #set par(leading: 0.40em, first-line-indent: 0pt, justify: false)
  #table(
    columns: (1.25fr, 2.35fr, 2.25fr),
    inset: (x: 3.0pt, y: 2.8pt),
    stroke: (x, y) => (
      top: if y == 0 { 0.9pt + rgb("#0f172a") } else if y == 1 { 0.6pt + rgb("#334155") } else { 0.2pt + rgb("#e2e8f0") },
      bottom: if y == 5 { 0.9pt + rgb("#0f172a") } else { none },
    ),
    fill: (_, y) => if y == 0 { rgb("#f1f5f9") } else { none },
    align: (left, left, left),
    [*Lean 4 Module*], [*Machine-Checked Inside Lean 4 Kernel*], [*Explicit Premises / TCB Outside Kernel*],
    [`ShlivinskiHadadCheck` (7 thms)], [Rozanov constant bounds, parallel $R L$ equivalence, harmonic $<=$ arithmetic mean, $|S_(00)| <= R_"tot"$ log hierarchy, exact discrete $D$--$B$ Yee energy conservation.], [Physical identification of discrete Yee fields with continuum Maxwell fields.],
    [`CauchyFloquetNoGo` (22 thms, *proof skeleton*)], [Discrete Faraday+PEC induction, $O(omega_0)$ telescoping ($S'_(00) (0) = -2 i d mu_"eff"$), Blaschke factor algebra, Lebesgue `setIntegral` finite-band hierarchy, and syntactically wired `(a)->(b)->(c)` composition.], [Complex-analytic Cauchy--Blaschke identity (`hCauchy`), Floquet operator injectivity (`hStable`), passive-scattering premise (`hNoGain`), and $Omega d -> infinity$ scope for modulated $mu(t)$.],
    [`FloquetQCQPCert` + 3 QCQP Certs (7 thms)], [Weak duality (`bound_of_certMatrix_psd`), exact integer Rump--Gershgorin strict diagonal dominance & chordal scatter identity via pure kernel `decide`, exact rational upper bounds on `IntMixedQCQP`.], [Python export of discrete Yee--Floquet FDFD constraint matrices (`Obj, Eq, Le`); $n_t = 4$ exact Gaussian-integer DFT ensures zero quantization defect ($< 10^(-13)$) and exact $E_"bg"$ feasibility ($< 10^(-14)$).],
    [`LyapunovStabilityCert` + `LyapunovChampionCert` (7 thms)], [Exact integer Rump--Gershgorin proofs of $P succ 0$, $alpha I prec P prec beta I$, $hat(rho)^2 P - hat(M)^T P hat(M) succ 0$, exponential decay, and Weyl perturbation contraction $norm(M_"true" x)_P <= 0.348 norm(x)_P$.], [SciPy FP64 assembly of the converged `k = 640` CN monodromy $M_"true"$ and operator-2-norm rounding bound `hDelta` ($norm(M_"true" - hat(M))_2 <= 33 slash 100000$).],
  )
] <tab:tcb>

// =============================================================================
// Section 6: Reproducibility & Outlook
// =============================================================================
= Reproducibility & Hardware Outlook <sec:outlook>

All Python solvers, JSON artifacts, Lean~4.36.0 proofs, vector figure generators, and the interactive showcase are packaged at release `v1.0.0` in #link(paper_repo)[`https://github.com/kitdev-ai/spacetime-em-floquet-bounds`] and #link(paper_showcase)[`https://floquet.kitdev.ai`]. Every result reproduces 100% on a standard CPU (zero GPU required, $< 2.5$ GiB RAM) via:
```sh
bash release/verify_all.sh
```
which executes the P0 physics, arrival-phase, and sub-threshold gain audit (`~17 s`), verifies JSON monotonicity and Gate~4 across all 1D and 2D QCQP atlases, runs the Lean~4.36.0 standalone build (`lake build`), and confirms all 43 theorems in `scripts/check_axioms.lean` depend strictly on standard axioms. Full end-to-end solver regeneration (`gate0_verify.py`, `run_wave2_qcqp_atlas.py`, `metagrating_2d_floquet.py`, `export_lean_certificates.py`) completes in under 6 minutes on a single CPU core.

From a microwave-hardware perspective, the realistic $4 times$--$10 times$ 2D varactor metagrating result highlights a concrete experimental path: off-the-shelf hyperabrupt varactors (e.g., Skyworks SMV123x / MACOM GaAs hyperabrupt diodes operating in S/C/X-band) driven by a smooth 3-harmonic bias synthesizer ($f_"mod", 2 f_"mod", 3 f_"mod"$, avoiding discontinuous binary-switching transients) already achieve $+18.4%$ higher all-sideband CW Bode--Fano bandwidth than single-tone sinusoidal bias at identical $10 times$ junction swing while remaining strictly stable ($rho(M_"2D") = 0.1535$) and strictly Rozanov-compliant ($I_("Roz",0) = 0.992 times$).

Three immediate research extensions follow cleanly from this foundation: (1) replacing Solver~2's quasi-static evanescent CN verifier with a full volumetric 2D/3D periodic Yee FDTD cross-validator to certify diffractive spacetime metagratings above the Wood--Rayleigh cutoff; (2) incorporating realistic microwave varactor parasitics (series resistance $R_s$ and shunt package capacitance $C_p$) into the 2D multi-harmonic Pareto frontier to quantify hardware-limited Bode--Fano enhancements; and (3) moving the small-grid Yee--Floquet FDFD matrix assembly itself inside Lean~4 (shrinking the QCQP TCB from Python-exported matrices to the discrete Maxwell stencil) while proving the complex-analytic Blaschke factorization `hCauchy` directly from Mathlib's complex contour integration library.

// =============================================================================
// References (100% Verified, Preserving All DOIs & arXiv IDs)
// =============================================================================
#set heading(numbering: none)
#show heading.where(level: 1): it => {
  v(0.65em, weak: true)
  block(sticky: true)[
    #set text(size: 10.3pt, weight: "bold", fill: rgb("#0f172a"))
    #it.body
  ]
  v(0.25em, weak: true)
}

= References

#[
#set text(size: 7.45pt)
#set par(leading: 0.41em, first-line-indent: 0pt, justify: true, spacing: 0.34em)
#let refitem(num, body) = [#block(breakable: false)[
  #grid(columns: (2.2em, 1fr), [#text(weight: "semibold")[\[#num\]]], body)
] #label("ref" + str(num))]
#refitem(1)[K. N. Rozanov, "Ultimate thickness to bandwidth ratio of radar absorbers," _IEEE Trans. Antennas Propag._ *48*(8), 1230--1234 (2000). doi:`10.1109/8.884491`.]
#refitem(2)[H. W. Bode, _Network Analysis and Feedback Amplifier Design_ (D. Van Nostrand, New York, 1945).]
#refitem(3)[R. M. Fano, "Theoretical limitations on the broadband matching of arbitrary impedances," _J. Franklin Inst._ *249*(1), 57--83 (1950). doi:`10.1016/0016-0032(50)90006-8`.]
#refitem(4)[J. M. Manley and H. E. Rowe, "Some general properties of nonlinear elements---Part I. General energy relations," _Proc. IRE_ *44*(7), 904--913 (1956). doi:`10.1109/JRPROC.1956.275145`.]
#refitem(5)[E. Galiffi, R. Tirole, S. Yin, H. Li, S. Vezzoli, P. A. Huidobro, M. G. Silveirinha, R. Sapienza, A. Alù, and J. B. Pendry, "Photonics of time-varying media," _Adv. Photonics_ *4*(1), 014002 (2022). doi:`10.1117/1.AP.4.1.014002`, arXiv:`2111.08640`.]
#refitem(6)[A. Shlivinski and Y. Hadad, "Beyond the Bode--Fano bound: Wideband impedance matching for short pulses using temporal switching of transmission-line parameters," _Phys. Rev. Lett._ *121*(20), 204301 (2018). doi:`10.1103/PhysRevLett.121.204301`, arXiv:`1805.03704`.]
#refitem(7)[Z. Hayran and F. Monticone, "Beyond the Rozanov bound on electromagnetic absorption via periodic temporal modulations," _Phys. Rev. Applied_ *21*(4), 044007 (2024). doi:`10.1103/PhysRevApplied.21.044007`, arXiv:`2305.07235`.]
#refitem(8)[A. Shlivinski and Y. Hadad, "Sum rules and bounds on the reflection by linear time-varying loads," (2026). doi:`10.48550/arXiv.2612.38205`, arXiv:`2612.38205`.]
#refitem(9)[Z. Kuang and O. D. Miller, "Computational bounds to light-matter interactions via local conservation laws," _Phys. Rev. Lett._ *125*(26), 263607 (2020). doi:`10.1103/PhysRevLett.125.263607`, arXiv:`2008.13325`.]
#refitem(10)[S. Molesky, P. Chao, W. Jin, and A. W. Rodriguez, "Global $bb(T)$ operator bounds on electromagnetic scattering: Upper bounds on far-field cross sections," _Phys. Rev. Research_ *2*(3), 033172 (2020). doi:`10.1103/PhysRevResearch.2.033172`, arXiv:`2001.11531`.]
#refitem(11)[G. Angeris, J. Vučković, and S. Boyd, "Heuristic methods and performance bounds for photonic design," _Opt. Express_ *29*(2), 2827--2854 (2021). doi:`10.1364/OE.415052`, arXiv:`2011.08002`.]
#refitem(12)[P. Chao, B. Strekha, R. Kuate Defo, S. Molesky, and A. W. Rodriguez, "Physical limits in electromagnetism," _Nat. Rev. Phys._ *4*, 543--559 (2022). doi:`10.1038/s42254-022-00468-w`, arXiv:`2109.05667`.]
#refitem(13)[L. Vandenberghe and M. S. Andersen, "Chordal graphs and semidefinite optimization," _Found. Trends Optim._ *1*(4), 241--433 (2015). doi:`10.1561/2400000006`.]
#refitem(14)[S. M. Rump, "Verification of positive definiteness," _BIT Numer. Math._ *46*(2), 433--452 (2006). doi:`10.1007/s10543-006-0056-1`.]
#refitem(15)[L. de Moura and S. Ullrich, "The Lean 4 theorem prover and programming language," in _Automated Deduction -- CADE 28_, LNCS *12699*, 625--635 (Springer, 2021). doi:`10.1007/978-3-030-79876-5_37`.]
#refitem(16)[IEEE Standards Association, _IEEE Std 1597.1-2008: IEEE Standard for Validation of Computational Electromagnetics Computer Modeling and Simulations_ (2008). doi:`10.1109/IEEESTD.2008.4957854`.]
]
