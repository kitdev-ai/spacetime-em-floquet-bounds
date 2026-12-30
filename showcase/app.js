/* Zero-dependency interactive showcase for spacetime-em-floquet-bounds (v1.0.1)
 * 100% synced bit-for-bit to campaigns/c19_spacetime_rozanov/results/*.json
 */
(function () {
  "use strict";

  const DATA = {
    muSweep: {
      muBar: 2.0,
      muHarm: 1.6,
      modulated: [
        { od: 0.01, omega: 0.05, mu: 1.999899, eperp: 0.0631 },
        { od: 0.10, omega: 0.50, mu: 1.990470, eperp: 0.6287 },
        { od: 0.40, omega: 2.00, mu: 1.887225, eperp: 2.4712 },
        { od: 1.00, omega: 5.00, mu: 1.523129, eperp: 5.1744 },
        { od: 4.00, omega: 20.0, mu: 1.624286, eperp: 4.5562 },
        { od: 20.0, omega: 100.0, mu: 1.605903, eperp: 6.4922 },
      ],
      nonmag: [1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
    },

    regimes: [
      {
        id: "1A",
        label: "1A: CW Slab",
        title: "Regime 1A — CW Multi-Harmonic Spacetime Slab (μ ≡ 1)",
        summary: "Consistent with Proposition 1: saturates 98.5% of 2π² across [0.05, 40] without exceeding 1.0× Rozanov (no net CW absorption gain over static twin).",
        stats: [
          { k: "Narrow [0.4, 4.0] I₀", v: "16.059 (0.814×)" },
          { k: "Narrow Static Twin", v: "16.047 (0.813×)" },
          { k: "Wide [0.05, 40] I₀", v: "19.444 (0.985×)" },
          { k: "Wide I_tot / β_OOB", v: "19.377 / 0.00373" },
          { k: "Monodromy ρ(M) (k=640)", v: "0.1976 (~1% of k=1280)" },
          { k: "3-Way FSV-like GDM", v: "0.0181 (Bal 2.9e-15)" },
        ],
        note: "On [0.4, 4.0], I_tot = 16.047 matches the static twin 16.047 (carrier within 0.07%): time modulation provides no net CW absorption gain in Regime 1A.",
      },
      {
        id: "1B",
        label: "1B: CW Cooling",
        title: "Regime 1B — Broadband CW Parametric Cooling (w_pump < 0)",
        summary: "Extracts net power back into the pump across the entire [0.4, 4.0] design band while passing all 5 stability layers.",
        stats: [
          { k: "Narrow w_pump (avg/max)", v: "-0.00547 / -0.00070" },
          { k: "Wide w_pump mean", v: "-0.00313" },
          { k: "Wide I₀ / I_tot", v: "19.455 / 19.119" },
          { k: "Wide β_OOB", v: "0.01444" },
          { k: "Monodromy ρ(M) (k=640)", v: "0.1358 (~1% of k=1280)" },
          { k: "3-Way FSV-like GDM", v: "0.0206 (Bal 1.7e-15)" },
        ],
        note: "Wide-band I_tot (19.119) is slightly lower than its static twin (19.426); the signature effect in 1B is strictly negative w_pump < 0 across [0.4, 4.0], verified across 3 solvers.",
      },
      {
        id: "2P",
        label: "2P: Zero-Pump Pulse",
        title: "Regime 2P — Purely Resistive Zero-Pump Synchronized Pulse",
        summary: "Static ε, modulated σ(x,t) ≥ 0, exact W_pump/E_in = 0.00000: peak 21.913 (1.110×) when synchronized; 16-phase average 14.092 (0.714× < 1).",
        stats: [
          { k: "Peak I_pulse (Δt₀=0)", v: "21.913 (1.110×)" },
          { k: "16-Phase Average", v: "14.092 (0.714×)" },
          { k: "True CW I₀ / I_tot", v: "14.828 / 13.838" },
          { k: "Pump Work W_pump/E_in", v: "0.00000 (exact)" },
          { k: "Converged ρ(M) (k=640)", v: "0.0309 (PASS)" },
          { k: "Yee vs SBP-RK4 FSV-like GDM", v: "0.0066 (Bal 8.7e-15)" },
        ],
        note: "Use the interactive 16-phase slider in Section 2 below to inspect arrival-phase drop (38% drop at T/4 with identical Ohmic absorption) and spectral-wing spikes up to 5.25.",
      },
      {
        id: "2A",
        label: "2A: Cooling Pulse",
        title: "Regime 2A — Cooling Spacetime Pulse (Lean 4 Lyapunov Target)",
        summary: "Deduplicated pulse champion achieving -4.08% parametric cooling with a Lean 4 machine-checked 32×32 Lyapunov Weyl contraction proof.",
        stats: [
          { k: "Pulse I_pulse", v: "18.537 (0.939×)" },
          { k: "Pump Work W_pump/E_in", v: "-0.04078 (-4.08%)" },
          { k: "Ohmic Q_ohm/E_in", v: "0.568" },
          { k: "Converged ρ(M) (nx=24)", v: "0.274425" },
          { k: "Lean 4 Cert. (nx=16)", v: "ρ_rig ≤ 0.348" },
          { k: "3-Way / Pulse GDM", v: "0.0053 / 0.0126" },
        ],
        note: "Original champion_2a and champion_2b converged to the exact same optimum and are cleanly deduplicated into a single row.",
      },
      {
        id: "3A",
        label: "3A/3A-hi: Bode-Fano",
        title: "Regime 3 — CW Floquet Bode–Fano R ∥ C(t) (Finite Ω)",
        summary: "Reactance modulation genuinely shatters π on carrier, all-sideband total, and Ohmic integrals simultaneously with ρ(M) ~ 10⁻⁷⁰.",
        stats: [
          { k: "3A (3-Harm.) I_BF,0", v: "8.531 (2.715×π)" },
          { k: "3A I_BF,tot / I_BF,ohm", v: "5.936 (1.889×) / 5.942" },
          { k: "3A-hi (M=0.95, Ω=0.25) I₀", v: "9.722 (3.095×π)" },
          { k: "3A-hi I_BF,tot / w_pump", v: "6.423 (2.044×) / +0.00588" },
          { k: "3A-hi ρ(M) exact", v: "1.22e-70" },
          { k: "HB vs RK4 FSV-like GDM", v: "0.00010 / 0.00003" },
        ],
        note: "3A-hi is cross-validated at finite Ω = 0.25 via coupled-harmonic balance + 4th-order RK4 (energy balance 8.88e-16), not the adiabatic Ω→0 formula.",
      },
      {
        id: "4",
        label: "4: Non-Foster",
        title: "Regime 4 — Minimum-Phase Active Non-Foster Slab",
        summary: "Zero UHP poles and zeros: 4.947× in-band Rozanov absorption paid strictly by out-of-band parametric reflection gain.",
        stats: [
          { k: "In-Band I_pos", v: "97.65 (4.947×)" },
          { k: "Gain Band I_neg", v: "-77.87" },
          { k: "Global Cauchy I_net", v: "19.78 (1.002× 2π²)" },
          { k: "max |S| (gain band)", v: "3.648" },
          { k: "max Im(poles / zeros)", v: "-0.0125 / -0.0250" },
          { k: "Verification", v: "Exact analytical rational" },
        ],
        note: "Demonstrates the exact global Cauchy sum-rule balance I_pos + I_neg = 2π² when |S₀₀| > 1 is permitted.",
      },
    ],

    phase16: [
      { frac: 0.0, I: 21.9126, eta: 1.1101, qohm: 0.7139, maxr: 0.7022 },
      { frac: 0.0625, I: 21.4438, eta: 1.0864, qohm: 0.7285, maxr: 0.6491 },
      { frac: 0.125, I: 19.2820, eta: 0.9768, qohm: 0.7323, maxr: 0.6350 },
      { frac: 0.1875, I: 16.3051, eta: 0.8260, qohm: 0.7269, maxr: 0.6833 },
      { frac: 0.25, I: 13.6359, eta: 0.6908, qohm: 0.7150, maxr: 0.7746 },
      { frac: 0.3125, I: 11.6264, eta: 0.5890, qohm: 0.6982, maxr: 0.8849 },
      { frac: 0.375, I: 10.1396, eta: 0.5137, qohm: 0.6770, maxr: 1.0066 },
      { frac: 0.4375, I: 9.0005, eta: 0.4560, qohm: 0.6525, maxr: 1.1329 },
      { frac: 0.5, I: 8.1699, eta: 0.4139, qohm: 0.6282, maxr: 1.2416 },
      { frac: 0.5625, I: 7.8102, eta: 0.3957, qohm: 0.6096, maxr: 1.2963 },
      { frac: 0.625, I: 8.2646, eta: 0.4187, qohm: 0.6024, maxr: 1.2664 },
      { frac: 0.6875, I: 9.8406, eta: 0.4985, qohm: 0.6077, maxr: 1.1509 },
      { frac: 0.75, I: 12.5084, eta: 0.6337, qohm: 0.6223, maxr: 0.9921 },
      { frac: 0.8125, I: 15.7977, eta: 0.8003, qohm: 0.6421, maxr: 0.8586 },
      { frac: 0.875, I: 18.8179, eta: 0.9533, qohm: 0.6655, maxr: 0.7886 },
      { frac: 0.9375, I: 20.9171, eta: 1.0597, qohm: 0.6910, maxr: 0.7508 },
    ],

    wings: [
      { id: "10pct", label: "10% cutoff", band: "[0.658, 5.0]", maxR: 0.702, I: 21.913, note: "Core pulse band: |R_eff| ≤ 0.702 < 1 everywhere." },
      { id: "1pct", label: "1% cutoff", band: "[0.545, 5.0]", maxR: 1.776, I: 22.403, note: "Spectral wings show |R_eff| = 1.776 > 1 from σ(t) frequency redistribution." },
      { id: "01pct", label: "0.1% cutoff", band: "[0.500, 5.0]", maxR: 5.048, I: 22.153, note: "Deep pulse wings reach |R_eff| = 5.048 > 1 where |S_inc(λ)| is small." },
      { id: "wide", label: "Wide [0.15, 20]", band: "[0.498, 20.0]", maxR: 5.249, I: null, note: "Broadband wing check reaches max|R_eff| = 5.249 > 1, confirming spectral redistribution." },
    ],

    varactor2D: [
      { ratio: 1, tag: "Static 1×", wave: "Constant (1.00×)", sh: 1.000, bf0: 2.915, bft: 2.915, roz0: 19.568, rozt: 19.568, flag: false },
      { ratio: 4, tag: "4.0×", wave: "Pure Sinusoid (M=0.600)", sh: 1.250, bf0: 3.496, bft: 2.704, roz0: 19.585, rozt: 15.025, flag: false },
      { ratio: 4, tag: "4.0×", wave: "3-Harmonic Non-Binary", sh: 1.359, bf0: 3.743, bft: 2.794, roz0: 19.585, rozt: 14.487, flag: false },
      { ratio: 6, tag: "6.0×", wave: "Pure Sinusoid (M=0.714)", sh: 1.429, bf0: 3.857, bft: 2.843, roz0: 19.584, rozt: 14.296, flag: false },
      { ratio: 6, tag: "6.0×", wave: "3-Harmonic Non-Binary", sh: 1.628, bf0: 4.285, bft: 3.058, roz0: 19.582, rozt: 13.972, flag: false },
      { ratio: 10, tag: "10.0×", wave: "Pure Sinusoid (M=0.818)", sh: 1.739, bf0: 4.426, bft: 3.145, roz0: 19.582, rozt: 14.125, flag: false },
      { ratio: 10, tag: "10.0× (Flagship)", wave: "3-Harmonic Non-Binary", sh: 2.069, bf0: 5.309, bft: 3.723, roz0: 19.583, rozt: 13.560, flag: true },
      { ratio: 10, tag: "10.0× (Ref.)", wave: "5-Harmonic Smooth Sq.", sh: 2.274, bf0: 5.509, bft: 3.757, roz0: 19.583, rozt: 13.850, flag: false },
    ],

    xval2D: {
      w: [0.4, 0.525, 0.690, 0.905, 1.189, 1.561, 2.050, 2.691, 3.534, 4.640, 6.093, 8.0],
      r00F: [0.9676, 0.9400, 0.8824, 0.7556, 0.5175, 0.3364, 0.2893, 0.3745, 0.5519, 0.7182, 0.8384, 0.9192],
      r00T: [0.9675, 0.9398, 0.8818, 0.7543, 0.5157, 0.3357, 0.2893, 0.3757, 0.5533, 0.7192, 0.8391, 0.9196],
      rtotF: [0.9681, 0.9419, 0.8900, 0.7857, 0.6243, 0.5482, 0.5255, 0.5614, 0.6639, 0.7792, 0.8697, 0.9327],
      rtotT: [0.9681, 0.9417, 0.8895, 0.7847, 0.6230, 0.5478, 0.5254, 0.5620, 0.6648, 0.7799, 0.8703, 0.9331],
    },

    qcqp1D: [
      { bud: "0.10", p: "0.00", lti: 0.4671, flq: 0.4704, ref: 0.4671, ratio: "1.0000", gap: "1.007×", wp: "1.7e-17" },
      { bud: "0.10", p: "0.05", lti: 0.4671, flq: 0.4828, ref: 0.4671, ratio: "0.9999", gap: "1.034×", wp: "1.2e-5" },
      { bud: "0.10", p: "0.20", lti: 0.4671, flq: 0.5200, ref: 0.4671, ratio: "0.9999", gap: "1.113×", wp: "7.7e-7" },
      { bud: "0.20", p: "0.00", lti: 0.4710, flq: 0.4857, ref: 0.4709, ratio: "0.9998", gap: "1.031×", wp: "4.8e-17" },
      { bud: "0.20", p: "0.05", lti: 0.4710, flq: 0.5160, ref: 0.4710, ratio: "1.0000", gap: "1.095×", wp: "1.1e-6" },
      { bud: "0.20", p: "0.20", lti: 0.4710, flq: 0.6004, ref: 0.4708, ratio: "0.9995", gap: "1.275×", wp: "1.2e-4" },
      { bud: "0.30", p: "0.00", lti: 0.4748, flq: 0.5227, ref: 0.4746, ratio: "0.9996", gap: "1.101×", wp: "2.6e-17" },
      { bud: "0.30", p: "0.05", lti: 0.4748, flq: 0.5476, ref: 0.4745, ratio: "0.9995", gap: "1.154×", wp: "1.4e-5" },
      { bud: "0.30", p: "0.20", lti: 0.4748, flq: 0.6389, ref: 0.4747, ratio: "0.9997", gap: "1.346×", wp: "1.4e-5" },
      { bud: "0.40", p: "0.00", lti: 0.4806, flq: 0.5883, ref: 0.4779, ratio: "0.9945", gap: "1.231×", wp: "1.7e-17" },
      { bud: "0.40", p: "0.05", lti: 0.4806, flq: 0.6188, ref: 0.4780, ratio: "0.9947", gap: "1.295×", wp: "1.9e-5" },
      { bud: "0.40", p: "0.20", lti: 0.4806, flq: 0.7361, ref: 0.4780, ratio: "0.9947", gap: "1.540×", wp: "4.3e-5" },
    ],

    qcqp2D: [
      { bud: "0.30", p: "0.00", lti: 0.7118, flq: 0.7120, ref: 0.7118, ratio: "1.0000", gap: "1.0002×", wp: "3.3e-18" },
      { bud: "0.30", p: "0.05", lti: 0.7118, flq: 0.7120, ref: 0.7118, ratio: "1.0000", gap: "1.0002×", wp: "3.3e-18" },
      { bud: "0.60", p: "0.00", lti: 0.7445, flq: 0.7534, ref: 0.7394, ratio: "0.9931", gap: "1.019×", wp: "5.7e-18" },
      { bud: "0.60", p: "0.05", lti: 0.7445, flq: 0.7759, ref: 0.7394, ratio: "0.9931", gap: "1.049×", wp: "-1.2e-18" },
      { bud: "0.85", p: "0.00", lti: 0.7706, flq: 0.7903, ref: 0.7581, ratio: "0.9837", gap: "1.043×", wp: "-1.1e-17" },
      { bud: "0.85", p: "0.05", lti: 0.7706, flq: 0.8557, ref: 0.7579, ratio: "0.9835", gap: "1.129×", wp: "3.0e-11" },
    ],

    leanCerts: [
      { name: "StaticLTIBoundCert (Fin 24)", dim: "25×25 (1e4)", res: "2.9e-15 / 2.8e-14", bound: "≤ 597/1000 = 0.597", hi: false },
      { name: "FloquetQCQPBoundCert (Fin 24, n_t=4)", dim: "25×25 (1.6e5)", res: "4.7e-14 / 1.8e-15", bound: "≤ 611/1000 = 0.611", hi: true },
      { name: "ChordalCliqueBoundCert (Fin 8)", dim: "2×7×7", res: "2.9e-15 / 3.5e-15", bound: "≤ 774/1000 = 0.774", hi: false },
      { name: "LyapunovChampionCert (FP64 M_640)", dim: "32×32 (×4)", res: "δ=3.16e-4 < 3.3e-4", bound: "‖M₆₄₀x‖_P ≤ 0.348‖x‖_P", hi: false },
    ],

    monodromy: {
      ks: [64, 80, 320, 640, 1280],
      series: [
        { name: "Champ. 1A", color: "#0d9488", vals: [0.5371, 0.4455, 0.2050, 0.1976, 0.1957] },
        { name: "Champ. 1B", color: "#6d28d9", vals: [0.2976, 0.2210, 0.1419, 0.1358, 0.1340] },
        { name: "Champ. 2A (nx=24)", color: "#64748b", vals: [0.4417, 0.3888, 0.2803, 0.2744, 0.2744] },
        { name: "Champ. 2A (nx=16, Lean)", color: "#c2410c", vals: [0.3490, 0.3200, 0.2744, 0.2744, 0.2744] },
      ],
    },

    theorems: {
      ShlivinskiHadadCheck: [
        "rozanov_const_bounds", "rozanov_eq_parallel_RL_bode_fano", "static_rozanov_beats_iff",
        "harmonic_mean_le_arith_mean", "carrier_log_refl_ge_total_log_refl",
        "discrete_db_yee_exact_energy_balance", "discrete_db_yee_sum_energy_balance",
      ],
      CauchyFloquetNoGo: [
        "harmonicMean_const_one", "harmonicMean_lt_arithMean_of_nonconst",
        "dc_faraday_pec_forces_zero_E", "floquet_stability_decouples_harmonics",
        "dc_magnetic_flux_const_and_mu_eff", "low_freq_faraday_pec_S00_deriv",
        "harmonicMean_unit_permeability", "harmonicMean_le_and_lt_arithMean",
        "blaschke_norm_eq_one_on_real", "blaschke_norm_lt_one_uhp",
        "blaschke_log_deriv_im_pos", "blaschke_wavelength_penalty_eq",
        "cauchy_blaschke_upper_bound", "cauchy_blaschke_eq_iff_min_phase",
        "carrier_norm_le_total_refl", "cw_finite_band_hierarchy",
        "cauchy_floquet_nonmagnetic_cw_nogo", "cauchy_floquet_modulated_mu_nogo",
        "bode_fano_reactance_enlarges_ceiling", "bode_fano_unconditional_floquet_stability",
        "shlivinski_hadad_sinusoid_gt_one", "rozanov_vs_bode_fano_separation",
      ],
      FloquetQCQPCert: [
        "IntMixedQCQP.bound_of_certMatrix_psd", "IntMixedQCQP.bound_of_checkCongruenceGershgorinInt",
        "posSemidef_of_checkChordalCertInt", "IntMixedQCQP.bound_of_checkChordalCongruenceInt",
        "StaticLTIBoundCert.staticLTI_cert_bound", "FloquetQCQPBoundCert.floquetCool_cert_bound",
        "ChordalCliqueBoundCert.chordal_cert_bound",
      ],
      LyapunovStability: [
        "lyapunov_one_step_contraction", "lyapunov_contraction_of_psd",
        "lyapunov_tendsto_zero", "lyapunov_real_eig_le_rho",
        "lyapunov_perturbation_sound", "lyapunov_perturbation_of_checkInt",
        "LyapunovChampionCert.champion_lyapunov_perturbation_contraction",
      ],
    },
  };

  const state = {
    regime: "1B",
    phaseIdx: 0,
    wingId: "10pct",
    ratioFilter: "all",
    normMode: "pi",
    qcqpDim: "1D",
    leanMod: "all",
    playing: false,
    timer: null,
  };

  function cssVar(name) {
    return getComputedStyle(document.documentElement).getPropertyValue(name).trim() || "#0f172a";
  }

  // ---- Theme Toggle ----
  function initTheme() {
    const saved = localStorage.getItem("c19-theme");
    const prefersDark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
    const initial = saved || (prefersDark ? "dark" : "light");
    applyTheme(initial);

    document.getElementById("theme-toggle").addEventListener("click", () => {
      const next = document.documentElement.getAttribute("data-theme") === "dark" ? "light" : "dark";
      applyTheme(next);
      localStorage.setItem("c19-theme", next);
    });
  }

  function applyTheme(theme) {
    document.documentElement.setAttribute("data-theme", theme);
    document.getElementById("theme-icon").textContent = theme === "dark" ? "☀" : "☾";
    document.getElementById("theme-label").textContent = theme === "dark" ? "Light" : "Dark";
    renderAllCharts();
  }

  // ---- 1. Mu(t) Sweep SVG ----
  function renderMuChart() {
    const el = document.getElementById("chart-mu-sweep");
    const W = 520, H = 250, pL = 52, pR = 16, pT = 18, pB = 38;
    const textCol = cssVar("--text-muted");
    const gridCol = cssVar("--border");
    const navy = cssVar("--accent-bright");
    const orange = cssVar("--orange");
    const teal = cssVar("--teal");

    const xLog = (od) => pL + ((Math.log10(od) - Math.log10(0.008)) / (Math.log10(26) - Math.log10(0.008))) * (W - pL - pR);
    const yMap = (v) => pT + ((2.16 - v) / (2.16 - 0.88)) * (H - pT - pB);

    const modPts = DATA.muSweep.modulated.map((d) => `${xLog(d.od).toFixed(1)},${yMap(d.mu).toFixed(1)}`).join(" ");
    const nmPts = DATA.muSweep.modulated.map((d) => `${xLog(d.od).toFixed(1)},${yMap(1.0).toFixed(1)}`).join(" ");

    const yTicks = [1.0, 1.2, 1.4, 1.6, 1.8, 2.0];
    const xTicks = [0.01, 0.1, 1.0, 10.0];

    let svg = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="Effective permeability vs Omega d">`;
    yTicks.forEach((t) => {
      const y = yMap(t).toFixed(1);
      svg += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="${gridCol}" stroke-width="0.7" opacity="0.55"/>`;
      svg += `<text x="${pL - 6}" y="${Number(y) + 3.5}" text-anchor="end" font-size="10.5" fill="${textCol}">${t.toFixed(1)}</text>`;
    });
    xTicks.forEach((t) => {
      const x = xLog(t).toFixed(1);
      svg += `<line x1="${x}" y1="${pT}" x2="${x}" y2="${H - pB}" stroke="${gridCol}" stroke-width="0.7" opacity="0.45"/>`;
      svg += `<text x="${x}" y="${H - pB + 15}" text-anchor="middle" font-size="10.5" fill="${textCol}">${t}</text>`;
    });

    // Reference lines: 2.0 arithmetic mean, 1.6 harmonic mean
    svg += `<line x1="${pL}" y1="${yMap(2.0)}" x2="${W - pR}" y2="${yMap(2.0)}" stroke="${textCol}" stroke-dasharray="5,4" stroke-width="1.2"/>`;
    svg += `<line x1="${pL}" y1="${yMap(1.6)}" x2="${W - pR}" y2="${yMap(1.6)}" stroke="${teal}" stroke-dasharray="3,3" stroke-width="1.4"/>`;
    svg += `<text x="${W - pR - 4}" y="${yMap(2.0) - 4}" text-anchor="end" font-size="10" fill="${textCol}">Arith. mean 2.0 (Ωd → 0)</text>`;
    svg += `<text x="${W - pR - 4}" y="${yMap(1.6) - 4}" text-anchor="end" font-size="10" fill="${teal}">Harm. mean 1.6 (Ωd → ∞)</text>`;

    svg += `<polyline fill="none" stroke="${orange}" stroke-width="2.4" points="${modPts}"/>`;
    svg += `<polyline fill="none" stroke="${navy}" stroke-width="2.4" points="${nmPts}"/>`;

    DATA.muSweep.modulated.forEach((d) => {
      const cx = xLog(d.od).toFixed(1), cy = yMap(d.mu).toFixed(1);
      svg += `<circle cx="${cx}" cy="${cy}" r="4.2" fill="${orange}"><title>Ωd=${d.od}: μ_eff=${d.mu.toFixed(4)}, ‖E⊥(DC)‖=${d.eperp}</title></circle>`;
      svg += `<rect x="${(Number(cx) - 3.3).toFixed(1)}" y="${(yMap(1.0) - 3.3).toFixed(1)}" width="6.6" height="6.6" fill="${navy}"><title>μ≡1 at Ωd=${d.od}: μ_eff=1.000000000</title></rect>`;
    });

    // Dip annotation
    svg += `<text x="${xLog(1.0) + 10}" y="${yMap(1.523) + 22}" font-size="10" font-weight="700" fill="${orange}">Dip 1.523 (Ωd=1.0)</text>`;
    svg += `<text x="${pL + 8}" y="${yMap(1.0) - 8}" font-size="10" font-weight="700" fill="${navy}">Non-magnetic μ ≡ 1 → μ_eff ≡ 1.000000000</text>`;
    svg += `<text x="${(pL + W - pR) / 2}" y="${H - 5}" text-anchor="middle" font-size="11" fill="${textCol}">Dimensionless modulation rate Ωd (log scale)</text>`;
    svg += `<text x="14" y="${(pT + H - pB) / 2}" text-anchor="middle" font-size="11" fill="${textCol}" transform="rotate(-90 14 ${(pT + H - pB) / 2})">μ_eff(Ω)</text>`;
    svg += `</svg>`;
    el.innerHTML = svg;
  }

  // ---- Regime Explorer ----
  function renderRegimeExplorer() {
    const tabsEl = document.getElementById("regime-tabs");
    tabsEl.innerHTML = DATA.regimes.map((r) =>
      `<button class="tab-btn ${r.id === state.regime ? "active" : ""}" type="button" data-regime="${r.id}">${r.label}</button>`
    ).join("");
    tabsEl.querySelectorAll("button").forEach((btn) => {
      btn.addEventListener("click", () => {
        state.regime = btn.dataset.regime;
        renderRegimeExplorer();
      });
    });

    const cur = DATA.regimes.find((r) => r.id === state.regime);
    const det = document.getElementById("regime-detail");
    det.innerHTML = `
      <div style="font-weight:700;font-size:0.98rem;margin-bottom:4px;">${cur.title}</div>
      <div style="font-size:0.87rem;color:var(--text-muted);margin-bottom:10px;">${cur.summary}</div>
      <div class="mini-stats">
        ${cur.stats.map((s) => `<div class="mini-stat"><div class="k">${s.k}</div><div class="v">${s.v}</div></div>`).join("")}
      </div>
      <div class="callout" style="margin-top:12px;">${cur.note}</div>
    `;
  }

  // ---- 2. Interactive 16-Phase Regime 2P Viewer ----
  function renderPhase2P() {
    const pt = DATA.phase16[state.phaseIdx];
    document.getElementById("phase-readout").textContent = `${pt.frac.toFixed(4)} T`;
    document.getElementById("phase-slider").value = String(state.phaseIdx);

    const el = document.getElementById("chart-phase-16");
    const W = 520, H = 250, pL = 50, pR = 20, pT = 18, pB = 38;
    const textCol = cssVar("--text-muted");
    const gridCol = cssVar("--border");
    const navy = cssVar("--accent-bright");
    const crimson = cssVar("--crimson");
    const teal = cssVar("--teal");
    const orange = cssVar("--orange");

    const xMap = (f) => pL + f * (W - pL - pR);
    const yMap = (eta) => pT + ((1.22 - eta) / (1.22 - 0.32)) * (H - pT - pB);

    const pts = [...DATA.phase16, { ...DATA.phase16[0], frac: 1.0 }];
    const poly = pts.map((d) => `${xMap(d.frac).toFixed(1)},${yMap(d.eta).toFixed(1)}`).join(" ");

    let svg = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="16-phase Regime 2P arrival sweep">`;
    [0.4, 0.6, 0.8, 1.0, 1.2].forEach((t) => {
      const y = yMap(t).toFixed(1);
      svg += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="${gridCol}" stroke-width="0.7" opacity="0.5"/>`;
      svg += `<text x="${pL - 6}" y="${Number(y) + 3.5}" text-anchor="end" font-size="10.5" fill="${textCol}">${t.toFixed(1)}×</text>`;
    });
    [0, 0.25, 0.5, 0.75, 1.0].forEach((t) => {
      const x = xMap(t).toFixed(1);
      svg += `<text x="${x}" y="${H - pB + 15}" text-anchor="middle" font-size="10.5" fill="${textCol}">${t.toFixed(2)}T</text>`;
    });

    svg += `<line x1="${pL}" y1="${yMap(1.0)}" x2="${W - pR}" y2="${yMap(1.0)}" stroke="${crimson}" stroke-dasharray="5,4" stroke-width="1.4"/>`;
    svg += `<text x="${W - pR - 4}" y="${yMap(1.0) - 5}" text-anchor="end" font-size="10" font-weight="700" fill="${crimson}">Static Rozanov (1.00× = 2π²)</text>`;
    svg += `<line x1="${pL}" y1="${yMap(0.7139)}" x2="${W - pR}" y2="${yMap(0.7139)}" stroke="${teal}" stroke-dasharray="3,3" stroke-width="1.4"/>`;
    svg += `<text x="${W - pR - 4}" y="${yMap(0.7139) + 12}" text-anchor="end" font-size="10" fill="${teal}">16-Phase Avg (0.714×) · CW (0.751×)</text>`;

    svg += `<polyline fill="none" stroke="${navy}" stroke-width="2.3" points="${poly}"/>`;
    DATA.phase16.forEach((d, idx) => {
      const cx = xMap(d.frac).toFixed(1), cy = yMap(d.eta).toFixed(1);
      const isSel = idx === state.phaseIdx;
      svg += `<circle cx="${cx}" cy="${cy}" r="${isSel ? 6.5 : 3.6}" fill="${isSel ? orange : navy}" stroke="${isSel ? "#fff" : "none"}" stroke-width="1.6"/>`;
    });

    const sx = xMap(pt.frac).toFixed(1);
    svg += `<line x1="${sx}" y1="${pT}" x2="${sx}" y2="${H - pB}" stroke="${orange}" stroke-dasharray="2,2" stroke-width="1.1" opacity="0.8"/>`;
    svg += `<text x="${(pL + W - pR) / 2}" y="${H - 5}" text-anchor="middle" font-size="11" fill="${textCol}">Pulse arrival phase Δt₀ / T</text>`;
    svg += `</svg>`;
    el.innerHTML = svg;

    document.getElementById("phase-stats").innerHTML = `
      <div class="mini-stat"><div class="k">Pulse Integral I_pulse</div><div class="v">${pt.I.toFixed(3)}</div></div>
      <div class="mini-stat"><div class="k">Rozanov Ratio η_pulse</div><div class="v" style="color:${pt.eta >= 1 ? "var(--orange)" : "var(--accent-bright)"}">${pt.eta.toFixed(3)}×</div></div>
      <div class="mini-stat"><div class="k">Ohmic Q_ohm / E_in</div><div class="v">${(pt.qohm * 100).toFixed(1)}%</div></div>
      <div class="mini-stat"><div class="k">Pump Work W_pump / E_in</div><div class="v">0.00000</div></div>
      <div class="mini-stat"><div class="k">max|R_eff| (10% band)</div><div class="v">${pt.maxr.toFixed(3)}</div></div>
      <div class="mini-stat"><div class="k">16-Phase Average</div><div class="v">14.092 (0.714×)</div></div>
    `;

    // Wing tabs & callout
    const wt = document.getElementById("wing-tabs");
    wt.innerHTML = DATA.wings.map((w) =>
      `<button class="tab-btn ${w.id === state.wingId ? "active" : ""}" type="button" data-wing="${w.id}">${w.label}</button>`
    ).join("");
    wt.querySelectorAll("button").forEach((b) => b.addEventListener("click", () => {
      state.wingId = b.dataset.wing;
      renderPhase2P();
    }));

    const cw = DATA.wings.find((w) => w.id === state.wingId);
    document.getElementById("wing-callout").innerHTML =
      `<strong>Spectral-Wing Cutoff (${cw.label}, λ ∈ ${cw.band}):</strong> <code>max|R_eff| = ${cw.maxR.toFixed(3)}</code>` +
      (cw.I ? ` · <code>I_pulse = ${cw.I.toFixed(3)}</code>` : "") + `. ${cw.note}`;
  }

  // ---- 3. 2D Varactor Metagrating ----
  function renderVaractor2D() {
    const rTabs = document.getElementById("ratio-tabs");
    const ratios = [
      { id: "all", lbl: "All (1×–10×)" },
      { id: "4", lbl: "4× Ratio" },
      { id: "6", lbl: "6× Ratio" },
      { id: "10", lbl: "10× Flagship" },
    ];
    rTabs.innerHTML = ratios.map((r) =>
      `<button class="tab-btn ${state.ratioFilter === r.id ? "active" : ""}" type="button" data-r="${r.id}">${r.lbl}</button>`
    ).join("");
    rTabs.querySelectorAll("button").forEach((b) => b.addEventListener("click", () => {
      state.ratioFilter = b.dataset.r;
      renderVaractor2D();
    }));

    const nTabs = document.getElementById("norm-tabs");
    const norms = [
      { id: "pi", lbl: "Norm: π (3.142)", denom: Math.PI, name: "π" },
      { id: "ctot", lbl: "Norm: π/C_tot (2.980)", denom: 2.980258, name: "π/C_tot" },
      { id: "stat", lbl: "Norm: Static 2D (2.915)", denom: 2.914889, name: "Static 2D" },
    ];
    nTabs.innerHTML = norms.map((n) =>
      `<button class="tab-btn ${state.normMode === n.id ? "active" : ""}" type="button" data-n="${n.id}">${n.lbl}</button>`
    ).join("");
    nTabs.querySelectorAll("button").forEach((b) => b.addEventListener("click", () => {
      state.normMode = b.dataset.n;
      renderVaractor2D();
    }));

    const normObj = norms.find((n) => n.id === state.normMode);
    const rows = state.ratioFilter === "all"
      ? DATA.varactor2D
      : DATA.varactor2D.filter((r) => r.ratio === 1 || String(r.ratio) === state.ratioFilter);

    // Bar chart
    const el = document.getElementById("chart-varactor-bars");
    const W = 520, H = 250, pL = 48, pR = 16, pT = 22, pB = 54;
    const textCol = cssVar("--text-muted");
    const gridCol = cssVar("--border");
    const navy = cssVar("--accent-bright");
    const orange = cssVar("--orange");
    const crimson = cssVar("--crimson");

    const maxV = Math.max(...rows.map((r) => r.bf0 / normObj.denom), 1.95);
    const yMap = (v) => pT + ((maxV - v) / maxV) * (H - pT - pB);
    const slotW = (W - pL - pR) / rows.length;
    const bw = Math.min(22, slotW * 0.34);

    let svg = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="2D varactor Bode-Fano ratios">`;
    [0.5, 1.0, 1.5, 1.8].filter((v) => v <= maxV).forEach((t) => {
      const y = yMap(t).toFixed(1);
      svg += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="${gridCol}" stroke-width="0.7" opacity="0.5"/>`;
      svg += `<text x="${pL - 6}" y="${Number(y) + 3.5}" text-anchor="end" font-size="10" fill="${textCol}">${t.toFixed(1)}×</text>`;
    });

    const y1 = yMap(1.0).toFixed(1);
    svg += `<line x1="${pL}" y1="${y1}" x2="${W - pR}" y2="${y1}" stroke="${crimson}" stroke-dasharray="5,4" stroke-width="1.4"/>`;
    svg += `<text x="${pL + 4}" y="${Number(y1) - 4}" font-size="9.5" font-weight="700" fill="${crimson}">1.00× ${normObj.name} ceiling</text>`;

    rows.forEach((r, i) => {
      const cx = pL + (i + 0.5) * slotW;
      const v0 = r.bf0 / normObj.denom;
      const vt = r.bft / normObj.denom;
      const col0 = r.wave.includes("3-Harmonic") ? orange : (r.ratio === 1 ? "#64748b" : navy);
      const colT = r.wave.includes("3-Harmonic") ? "#fdba74" : (r.ratio === 1 ? "#94a3b8" : "#93c5fd");

      const h0 = (H - pB) - yMap(v0);
      const ht = (H - pB) - yMap(vt);
      svg += `<rect x="${(cx - bw - 1).toFixed(1)}" y="${yMap(v0).toFixed(1)}" width="${bw.toFixed(1)}" height="${h0.toFixed(1)}" fill="${col0}" rx="2"><title>${r.tag} ${r.wave}: Carrier ${v0.toFixed(3)}× ${normObj.name}</title></rect>`;
      svg += `<rect x="${(cx + 1).toFixed(1)}" y="${yMap(vt).toFixed(1)}" width="${bw.toFixed(1)}" height="${ht.toFixed(1)}" fill="${colT}" stroke="${col0}" stroke-width="0.9" rx="2"><title>${r.tag} ${r.wave}: Total ${vt.toFixed(3)}× ${normObj.name}</title></rect>`;
      svg += `<text x="${(cx - bw / 2 - 1).toFixed(1)}" y="${(yMap(v0) - 3).toFixed(1)}" text-anchor="middle" font-size="8.8" font-weight="700" fill="${col0}">${v0.toFixed(2)}</text>`;
      svg += `<text x="${(cx + bw / 2 + 1).toFixed(1)}" y="${(yMap(vt) - 3).toFixed(1)}" text-anchor="middle" font-size="8.6" fill="${textCol}">${vt.toFixed(2)}</text>`;

      const shortLbl = r.ratio === 1 ? "Stat." : `${r.ratio}× ` + (r.wave.startsWith("Pure") ? "Sin" : (r.wave.startsWith("3-") ? "3H" : "5H"));
      svg += `<text x="${cx.toFixed(1)}" y="${H - pB + 14}" text-anchor="middle" font-size="9.5" fill="${textCol}">${shortLbl}</text>`;
    });

    svg += `<text x="${(pL + W - pR) / 2}" y="${H - 8}" text-anchor="middle" font-size="10" fill="${textCol}">Solid = CW Carrier I_BF,0 · Light = CW All-Sideband Total I_BF,tot (G_eff ≡ 1.0)</text>`;
    svg += `</svg>`;
    el.innerHTML = svg;

    // Cross-validation SVG
    const xv = document.getElementById("chart-varactor-xval");
    const xLogW = (w) => pL + ((Math.log10(w) - Math.log10(0.36)) / (Math.log10(8.8) - Math.log10(0.36))) * (W - pL - pR);
    const yR = (r) => pT + ((1.04 - r) / (1.04 - 0.22)) * (H - pT - pB);

    const p00 = DATA.xval2D.w.map((w, i) => `${xLogW(w).toFixed(1)},${yR(DATA.xval2D.r00F[i]).toFixed(1)}`).join(" ");
    const ptot = DATA.xval2D.w.map((w, i) => `${xLogW(w).toFixed(1)},${yR(DATA.xval2D.rtotF[i]).toFixed(1)}`).join(" ");

    let xsvg = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="2D Bloch-Floquet vs CN-TD cross validation">`;
    [0.3, 0.5, 0.7, 0.9].forEach((t) => {
      const y = yR(t).toFixed(1);
      xsvg += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="${gridCol}" stroke-width="0.7" opacity="0.5"/>`;
      xsvg += `<text x="${pL - 6}" y="${Number(y) + 3.5}" text-anchor="end" font-size="10" fill="${textCol}">${t.toFixed(1)}</text>`;
    });
    [0.5, 1, 2, 4, 8].forEach((w) => {
      const x = xLogW(w).toFixed(1);
      xsvg += `<text x="${x}" y="${H - pB + 15}" text-anchor="middle" font-size="10" fill="${textCol}">${w}</text>`;
    });
    xsvg += `<polyline fill="none" stroke="${navy}" stroke-width="2.2" points="${p00}"/>`;
    xsvg += `<polyline fill="none" stroke="${orange}" stroke-width="2.2" points="${ptot}"/>`;
    DATA.xval2D.w.forEach((w, i) => {
      const cx = xLogW(w).toFixed(1);
      xsvg += `<circle cx="${cx}" cy="${yR(DATA.xval2D.r00T[i]).toFixed(1)}" r="3.6" fill="var(--surface)" stroke="${navy}" stroke-width="1.5"/>`;
      xsvg += `<rect x="${(Number(cx) - 3.2).toFixed(1)}" y="${(yR(DATA.xval2D.rtotT[i]) - 3.2).toFixed(1)}" width="6.4" height="6.4" fill="var(--surface)" stroke="${orange}" stroke-width="1.5"/>`;
    });
    xsvg += `<text x="${W - pR - 6}" y="${pT + 14}" text-anchor="end" font-size="10" fill="${navy}" font-weight="700">Blue: |S₀₀| (FSV-like GDM 0.00380)</text>`;
    xsvg += `<text x="${W - pR - 6}" y="${pT + 28}" text-anchor="end" font-size="10" fill="${orange}" font-weight="700">Orange: R_tot (FSV-like GDM 0.00536)</text>`;
    xsvg += `<text x="${(pL + W - pR) / 2}" y="${H - 8}" text-anchor="middle" font-size="10" fill="${textCol}">ω (log scale) · Lines = 2D Bloch–Floquet · Markers = CN-TD Verifier · ρ(M₂D)=0.1535</text>`;
    xsvg += `</svg>`;
    xv.innerHTML = xsvg;

    // Summary stats & table (lead with all-sideband total)
    document.getElementById("varactor-summary").innerHTML = `
      <div class="mini-stat"><div class="k">Flagship 10× 3H Total (Strictest)</div><div class="v" style="color:var(--orange)">3.723 (${(3.723 / normObj.denom).toFixed(3)}×)</div></div>
      <div class="mini-stat"><div class="k">Flagship 10× 3H Carrier</div><div class="v" style="color:var(--orange)">5.309 (${(5.309 / normObj.denom).toFixed(3)}×)</div></div>
      <div class="mini-stat"><div class="k">Advantage vs 10× Sinusoid</div><div class="v" style="color:var(--green)">+18.4% CW Total</div></div>
      <div class="mini-stat"><div class="k">CW Rozanov Invariant</div><div class="v">19.583 (0.992× ≤ 1)</div></div>
      <div class="mini-stat"><div class="k">Model Scope (Lossless)</div><div class="v">R_s, C_p omitted</div></div>
    `;

    const tbody = document.querySelector("#table-varactor tbody");
    tbody.innerHTML = rows.map((r) => `
      <tr class="${r.flag ? "highlight" : ""}">
        <td><strong>${r.tag}</strong></td>
        <td>${r.wave}</td>
        <td class="num">${r.sh.toFixed(3)}×</td>
        <td class="num">${r.bft.toFixed(3)} (${(r.bft / Math.PI).toFixed(3)}× / ${(r.bft / 2.980258).toFixed(3)}×)</td>
        <td class="num">${r.bf0.toFixed(3)} (${(r.bf0 / Math.PI).toFixed(3)}× / ${(r.bf0 / 2.980258).toFixed(3)}×)</td>
        <td class="num">${r.roz0.toFixed(3)} (${(r.roz0 / (2 * Math.PI * Math.PI)).toFixed(3)}×)</td>
        <td class="num">${r.rozt.toFixed(3)} (${(r.rozt / (2 * Math.PI * Math.PI)).toFixed(3)}×)</td>
      </tr>
    `).join("");
  }

  // ---- 4. Monotonic 1D & 2D QCQP Atlas ----
  function renderQCQP() {
    const tabs = document.getElementById("qcqp-tabs");
    tabs.innerHTML = [
      { id: "1D", lbl: "1D Slab Atlas (12 pts, Δε/ε̄ ∈ [0.10, 0.40])" },
      { id: "2D", lbl: "2D Varactor Metagrating Atlas (6 pts, |ΔC/C̄| ∈ [0.30, 0.85])" },
    ].map((t) =>
      `<button class="tab-btn ${state.qcqpDim === t.id ? "active" : ""}" type="button" data-q="${t.id}">${t.lbl}</button>`
    ).join("");
    tabs.querySelectorAll("button").forEach((b) => b.addEventListener("click", () => {
      state.qcqpDim = b.dataset.q;
      renderQCQP();
    }));

    const is1D = state.qcqpDim === "1D";
    document.getElementById("qcqp-chart-title").textContent = is1D
      ? "1D 12-Point Monotonic Floquet-QCQP Dual Atlas (A_bg = 0.4625)"
      : "2D 6-Point Monotonic Varactor QCQP Dual Atlas (A_bg,2D = 0.6544)";

    const rows = is1D ? DATA.qcqp1D : DATA.qcqp2D;
    const el = document.getElementById("chart-qcqp");
    const W = 520, H = 250, pL = 50, pR = 18, pT = 18, pB = 38;
    const textCol = cssVar("--text-muted");
    const gridCol = cssVar("--border");
    const navy = cssVar("--accent-bright");
    const orange = cssVar("--orange");
    const crimson = cssVar("--crimson");
    const teal = cssVar("--teal");
    const violet = cssVar("--violet");

    const buds = [...new Set(rows.map((r) => r.bud))];
    const yMin = is1D ? 0.44 : 0.64;
    const yMax = is1D ? 0.76 : 0.88;
    const xMap = (i) => pL + (i / (buds.length - 1)) * (W - pL - pR);
    const yMap = (v) => pT + ((yMax - v) / (yMax - yMin)) * (H - pT - pB);

    const getSeries = (pStr, key) => buds.map((b, i) => {
      const r = rows.find((x) => x.bud === b && x.p === pStr);
      return `${xMap(i).toFixed(1)},${yMap(r[key]).toFixed(1)}`;
    }).join(" ");

    let svg = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="Monotonic QCQP dual atlas">`;
    for (let k = 0; k <= 4; k++) {
      const v = yMin + (k / 4) * (yMax - yMin);
      const y = yMap(v).toFixed(1);
      svg += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="${gridCol}" stroke-width="0.7" opacity="0.5"/>`;
      svg += `<text x="${pL - 6}" y="${Number(y) + 3.5}" text-anchor="end" font-size="10" fill="${textCol}">${v.toFixed(2)}</text>`;
    }
    buds.forEach((b, i) => {
      svg += `<text x="${xMap(i).toFixed(1)}" y="${H - pB + 15}" text-anchor="middle" font-size="10.5" fill="${textCol}">${b}</text>`;
    });

    if (is1D) {
      svg += `<polyline fill="none" stroke="${crimson}" stroke-width="2.1" points="${getSeries("0.20", "flq")}"/>`;
    }
    svg += `<polyline fill="none" stroke="${orange}" stroke-width="2.2" points="${getSeries("0.05", "flq")}"/>`;
    svg += `<polyline fill="none" stroke="${navy}" stroke-width="2.4" points="${getSeries("0.00", "flq")}"/>`;
    svg += `<polyline fill="none" stroke="${teal}" stroke-dasharray="5,3" stroke-width="2.0" points="${getSeries("0.00", "lti")}"/>`;
    svg += `<polyline fill="none" stroke="${violet}" stroke-dasharray="2,3" stroke-width="2.1" points="${getSeries("0.00", "ref")}"/>`;

    svg += `<text x="${pL + 6}" y="${pT + 14}" font-size="9.5" fill="${is1D ? crimson : orange}" font-weight="700">${is1D ? "Red: P=0.20 · " : ""}Orange: P=0.05 · Blue: P=0.00</text>`;
    svg += `<text x="${pL + 6}" y="${pT + 27}" font-size="9.5" fill="${teal}" font-weight="700">Teal dashed: B_LTI · Violet dotted: A_verlan,ref</text>`;
    svg += `<text x="${(pL + W - pR) / 2}" y="${H - 5}" text-anchor="middle" font-size="10.5" fill="${textCol}">${is1D ? "Permittivity modulation budget Δε / ε̄" : "Varactor modulation budget |ΔC / C̄|"}</text>`;
    svg += `</svg>`;
    el.innerHTML = svg;

    // Multi-frequency tightening bar chart
    const tel = document.getElementById("chart-tightening");
    const tBars = [
      { lbl: "1D K=2 (Flq)", val: 12.59, col: navy },
      { lbl: "1D K=4 (LTI)", val: 10.72, col: teal },
      { lbl: "1D K=4 (Flq)", val: 10.82, col: navy },
      { lbl: "2D K=2 (Flq)", val: 12.09, col: orange },
      { lbl: "2D K=3 (Flq)", val: 13.48, col: orange },
    ];
    const tH = 180;
    const tSlot = (W - pL - pR) / tBars.length;
    let tsvg = `<svg viewBox="0 0 ${W} ${tH}" role="img" aria-label="Multi-frequency tightening percentages">`;
    [0, 5, 10, 15].forEach((v) => {
      const y = 18 + ((16 - v) / 16) * (tH - 54);
      tsvg += `<line x1="${pL}" y1="${y.toFixed(1)}" x2="${W - pR}" y2="${y.toFixed(1)}" stroke="${gridCol}" stroke-width="0.7" opacity="0.5"/>`;
      tsvg += `<text x="${pL - 6}" y="${(y + 3.5).toFixed(1)}" text-anchor="end" font-size="10" fill="${textCol}">${v}%</text>`;
    });
    tBars.forEach((b, i) => {
      const cx = pL + (i + 0.5) * tSlot;
      const bw2 = Math.min(44, tSlot * 0.55);
      const yTop = 18 + ((16 - b.val) / 16) * (tH - 54);
      const yBot = 18 + (tH - 54);
      tsvg += `<rect x="${(cx - bw2 / 2).toFixed(1)}" y="${yTop.toFixed(1)}" width="${bw2.toFixed(1)}" height="${(yBot - yTop).toFixed(1)}" fill="${b.col}" rx="3"/>`;
      tsvg += `<text x="${cx.toFixed(1)}" y="${(yTop - 4).toFixed(1)}" text-anchor="middle" font-size="10" font-weight="700" fill="${b.col}">+${b.val.toFixed(1)}%</text>`;
      tsvg += `<text x="${cx.toFixed(1)}" y="${(yBot + 15).toFixed(1)}" text-anchor="middle" font-size="9.5" fill="${textCol}">${b.lbl}</text>`;
    });
    tsvg += `</svg>`;
    tel.innerHTML = tsvg;

    document.getElementById("qcqp-callout").innerHTML = is1D
      ? "<strong>1D Strict Monotonicity &amp; Honest B<sub>LTI</sub> Comparison:</strong> 0% violations across all 12 rows (<code>max w_pump ≤ 4.8e-17</code> at P<sub>max</sub>=0), but no exhibited design exceeds <code>B_LTI</code> (<code>A_ref/B_LTI ∈ [0.9945, 1.0000]</code>)."
      : "<strong>2D Strict Monotonicity &amp; Honest B<sub>LTI</sub> Comparison:</strong> 0% violations across all 6 rows; no exhibited design exceeds <code>B_LTI,2D</code> (<code>1.0002×</code> at 0.30 closes onto a static-achievable point).";

    document.querySelector("#table-qcqp tbody").innerHTML = rows.map((r) => `
      <tr>
        <td class="num">${r.bud}</td>
        <td class="num">${r.p}</td>
        <td class="num">${r.lti.toFixed(4)}</td>
        <td class="num"><strong>${r.flq.toFixed(4)}</strong></td>
        <td class="num">${r.ref.toFixed(4)}</td>
        <td class="num">${r.ratio}</td>
        <td class="num"><strong>${r.gap}</strong></td>
        <td class="num">${r.wp}</td>
        <td><span style="color:var(--green);font-weight:700;">PASS</span></td>
      </tr>
    `).join("");
  }

  // ---- 5. Lean 4 Verifier & Monodromy Chart ----
  function renderLean4() {
    document.querySelector("#table-lean-certs tbody").innerHTML = DATA.leanCerts.map((c) => `
      <tr class="${c.hi ? "highlight-green" : ""}">
        <td><code>${c.name}</code></td>
        <td>${c.dim}</td>
        <td class="num">${c.res}</td>
        <td class="num"><strong>${c.bound}</strong></td>
      </tr>
    `).join("");

    // Monodromy convergence SVG
    const el = document.getElementById("chart-monodromy");
    const W = 520, H = 235, pL = 50, pR = 16, pT = 18, pB = 38;
    const textCol = cssVar("--text-muted");
    const gridCol = cssVar("--border");
    const navy = cssVar("--accent-bright");

    const xLogK = (k) => pL + ((Math.log10(k) - Math.log10(52)) / (Math.log10(1600) - Math.log10(52))) * (W - pL - pR);
    const yMap = (r) => pT + ((0.60 - r) / (0.60 - 0.08)) * (H - pT - pB);

    let svg = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="Monodromy convergence vs k_steps">`;
    [0.1, 0.2, 0.3, 0.4, 0.5, 0.6].forEach((v) => {
      const y = yMap(v).toFixed(1);
      svg += `<line x1="${pL}" y1="${y}" x2="${W - pR}" y2="${y}" stroke="${gridCol}" stroke-width="0.7" opacity="0.5"/>`;
      svg += `<text x="${pL - 6}" y="${Number(y) + 3.5}" text-anchor="end" font-size="10" fill="${textCol}">${v.toFixed(1)}</text>`;
    });
    DATA.monodromy.ks.forEach((k) => {
      const x = xLogK(k).toFixed(1);
      svg += `<text x="${x}" y="${H - pB + 15}" text-anchor="middle" font-size="10" fill="${textCol}">${k}</text>`;
    });

    // Lean 4 certified Weyl contraction bound 0.348
    const yc = yMap(0.348).toFixed(1);
    svg += `<line x1="${pL}" y1="${yc}" x2="${W - pR}" y2="${yc}" stroke="${navy}" stroke-dasharray="6,3" stroke-width="1.8"/>`;
    svg += `<text x="${W - pR - 4}" y="${Number(yc) - 5}" text-anchor="end" font-size="10" font-weight="700" fill="${navy}">Lean 4 Weyl cert. ρ_rig ≤ 348/1000 = 0.348</text>`;

    DATA.monodromy.series.forEach((s) => {
      const pts = DATA.monodromy.ks.map((k, i) => `${xLogK(k).toFixed(1)},${yMap(s.vals[i]).toFixed(1)}`).join(" ");
      svg += `<polyline fill="none" stroke="${s.color}" stroke-width="2.1" points="${pts}"/>`;
      DATA.monodromy.ks.forEach((k, i) => {
        svg += `<circle cx="${xLogK(k).toFixed(1)}" cy="${yMap(s.vals[i]).toFixed(1)}" r="3.5" fill="${s.color}"><title>${s.name} at k=${k}: ρ=${s.vals[i]}</title></circle>`;
      });
    });

    svg += `<circle cx="${xLogK(640).toFixed(1)}" cy="${yMap(0.2744).toFixed(1)}" r="7" fill="none" stroke="${navy}" stroke-width="2"/>`;
    svg += `<text x="${(pL + W - pR) / 2}" y="${H - 5}" text-anchor="middle" font-size="10.5" fill="${textCol}">Crank–Nicolson steps per period (k_steps, log scale)</text>`;
    svg += `</svg>`;
    el.innerHTML = svg;

    // 43 theorems filter
    const mods = [
      { id: "all", lbl: "All 43 Theorems" },
      { id: "ShlivinskiHadadCheck", lbl: "ShlivinskiHadadCheck (7)" },
      { id: "CauchyFloquetNoGo", lbl: "CauchyFloquetNoGo (22)" },
      { id: "FloquetQCQPCert", lbl: "FloquetQCQPCert + Certs (7)" },
      { id: "LyapunovStability", lbl: "LyapunovStability + Cert (7)" },
    ];
    const mTabs = document.getElementById("lean-module-tabs");
    mTabs.innerHTML = mods.map((m) =>
      `<button class="tab-btn ${state.leanMod === m.id ? "active" : ""}" type="button" data-m="${m.id}">${m.lbl}</button>`
    ).join("");
    mTabs.querySelectorAll("button").forEach((b) => b.addEventListener("click", () => {
      state.leanMod = b.dataset.m;
      renderLean4();
    }));

    const list = state.leanMod === "all"
      ? Object.values(DATA.theorems).flat()
      : DATA.theorems[state.leanMod];

    document.getElementById("lean-thm-list").innerHTML = list.map((t) =>
      `<div class="thm-chip" title="EMFloquetCert.${t}">✓ ${t}</div>`
    ).join("");
  }

  function renderAllCharts() {
    renderMuChart();
    renderPhase2P();
    renderVaractor2D();
    renderQCQP();
    renderLean4();
  }

  function initControls() {
    document.getElementById("phase-slider").addEventListener("input", (e) => {
      state.phaseIdx = Number(e.target.value);
      renderPhase2P();
    });

    const playBtn = document.getElementById("phase-play");
    playBtn.addEventListener("click", () => {
      state.playing = !state.playing;
      playBtn.textContent = state.playing ? "Pause Sweep" : "Play Sweep";
      if (state.playing) {
        state.timer = setInterval(() => {
          state.phaseIdx = (state.phaseIdx + 1) % 16;
          renderPhase2P();
        }, 420);
      } else {
        clearInterval(state.timer);
      }
    });

    document.querySelectorAll(".copy-btn").forEach((btn) => {
      btn.addEventListener("click", async () => {
        const target = document.getElementById(btn.dataset.copyTarget);
        if (!target) return;
        try {
          await navigator.clipboard.writeText(target.textContent.trim());
          const orig = btn.textContent;
          btn.textContent = "Copied!";
          setTimeout(() => { btn.textContent = orig; }, 1400);
        } catch (_) {
          btn.textContent = "Select & Copy";
        }
      });
    });
  }

  document.addEventListener("DOMContentLoaded", () => {
    initControls();
    renderRegimeExplorer();
    initTheme();
  });
})();
