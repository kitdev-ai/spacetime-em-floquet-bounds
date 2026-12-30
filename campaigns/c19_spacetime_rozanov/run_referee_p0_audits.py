# Copyright 2026 EM Discovery Lab Contributors
# Licensed under the Apache License, Version 2.0

"""Campaign 19 — Referee P0 Physics & Numerical Audits (100% CPU-Only).

Produces reproducible, exact machine-verified JSON data (`results/referee_p0_audits.json`) for:
  1. P0 #1: Finite-Omega modulated permeability mu(t) = 2(1 + 0.6 cos(Omega t)) interpolation
     from arithmetic mean mu_bar = 2.0 (Omega*d -> 0) down toward harmonic mean <mu^-1>^-1 = 1.6
     (Omega*d -> inf), contrasted with exact mu_eff === 1.0000000 for non-magnetic mu === 1 at all Omega.
  2. P0 #2: Explicit sub-threshold parametric reflection gain counterexample (|S_00| > 1 while
     strictly Floquet-stable rho(M) < 1, N_UHP = 0), proving that passive scattering |S_00| <= 1
     on R is an independent hypothesis not implied by eps(x,t) > 0, sigma >= 0, rho(M) < 1.
  3. P0 #5b: Clean Wave 1 Table 2.2 / 2.3 audit:
       - Separate WIDE-band [0.05, 40.0] vs NARROW-band [0.4, 4.0] metrics (I_0, I_tot, I_ohm,
         w_pump, beta_oob, AND static unmodulated twin) for Champion 1A and Champion 1B;
       - Converged CN monodromy check across k_steps in {64, 80, 320, 640, 1280} for all
         Wave 1 champions (1A, 1B, 2A, 2P);
       - Finite-Omega Floquet harmonic-balance + independent RK4 ODE verification for 3A-hi
         (M = 0.95, 39x ratio) vs adiabatic Omega -> 0 formula.
  4. P0 #6: Full Regime 2 purely resistive zero-pump pulse arrival-phase sweep (16 phases in [0, T),
     highlighting 0, T/4, T/2, 3T/4 and exact phase average) + spectral-wing |R_eff| > 1 audit
     across cutoffs {10%, 1%, 0.1%} and wideband [0.15, 20.0].
"""

from __future__ import annotations

import json
import math
import os
import sys
import time
from pathlib import Path
from typing import Any

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
os.environ.setdefault("OMP_NUM_THREADS", "1")
os.environ.setdefault("MKL_NUM_THREADS", "1")

import numpy as np
from scipy import linalg

sys.path.insert(0, str(Path(__file__).resolve().parent))

from floquet_solvers import (
    TWO_PI_SQ,
    SpacetimeSlabSpec,
    compute_ieee_fsv,
    evaluate_floquet_spectrum,
    solve_cn_yee_inhomogeneous,
    solve_floquet_fdfd_single,
)
from stability_audit import compute_floquet_monodromy, compute_uhp_pole_winding

RESULTS_DIR = Path(__file__).resolve().parent / "results"


# ---------------------------------------------------------------------------
# 1. P0 #1: Finite-Omega Modulated Permeability mu(t) Interpolation
# ---------------------------------------------------------------------------


def _solve_1d_modulated_mu_fdfd(
    d: float,
    nx: int,
    n_harm: int,
    omega_0: float,
    omega_mod: float,
    mu_bar: float,
    mu_mod: float,
    eps_0: float = 2.0,
    sig_0: float = 2.0,
) -> dict[str, Any]:
    """Exact 1D Yee staggered coupled-harmonic FDFD with time-modulated permeability
    mu(t) = mu_bar * (1 + mu_mod * cos(Omega t)) and static (eps_0, sig_0).

    Faraday:  (E_{j+1} - E_j) / dx = i * diag(w_n) * T_mu * H_{j+1/2}
    Ampere:   (H_{j+1/2} - H_{j-1/2}) / dx = -i * diag(w_n) * eps_0 * E_j + sig_0 * E_j
    BC:       E_{nx} = 0 (PEC),  H_{-1/2} = -E_0 + 2 * e_{n=0}  (Wait: exact radiation BC at x=0:
              in e^{-i w t} convention, E_inc = 1 -> H_inc = 1, E_refl = S -> H_refl = -S,
              so E_0 = 1 + S, H(0) = 1 - S = 2 - E_0, integrated on half-cell dx/2 at j=0.)
    """
    H = 2 * n_harm + 1
    nh = n_harm
    dx = d / nx
    harm = np.arange(-nh, nh + 1, dtype=np.float64)
    ws = omega_0 + harm * omega_mod

    # Hermitian Toeplitz T_mu for mu(t) = mu_bar * (1 + mu_mod * cos(Omega t))
    T_mu = np.eye(H, dtype=np.complex128) * mu_bar
    if mu_mod != 0.0:
        for k in range(H - 1):
            T_mu[k, k + 1] = 0.5 * mu_bar * mu_mod
            T_mu[k + 1, k] = 0.5 * mu_bar * mu_mod

    # Eliminate H_{j+1/2} = (1 / (i dx)) * T_mu^{-1} * diag(1/w_n) * (E_{j+1} - E_j)
    # Wait: use exact (E, H) coupled system of size (2 * nx * H) to avoid dividing by w_n=0!
    # Unknowns: E_0..E_{nx-1} (nx blocks of size H), H_{0+1/2}..H_{nx-1/2} (nx blocks of size H)
    # E_{nx} = 0 (PEC).
    N_tot = 2 * nx * H
    A = np.zeros((N_tot, N_tot), dtype=np.complex128)
    rhs = np.zeros(N_tot, dtype=np.complex128)
    W_diag = np.diag(ws)
    iW_Tmu = 1j * (W_diag @ T_mu)  # (H, H)
    Y_e = (-1j * eps_0 * ws + sig_0)  # (H,)
    sgn_w = np.where(ws >= 0.0, 1.0, -1.0)

    def e_sl(j: int) -> slice:
        return slice(j * H, (j + 1) * H)

    def h_sl(j: int) -> slice:
        return slice((nx + j) * H, (nx + j + 1) * H)

    # Faraday on cells j = 0 .. nx - 1: (E_{j+1} - E_j) - dx * i * W * T_mu * H_{j+1/2} = 0
    for j in range(nx):
        r_sl = h_sl(j)
        A[r_sl, e_sl(j)] -= np.eye(H)
        if j + 1 < nx:
            A[r_sl, e_sl(j + 1)] += np.eye(H)
        A[r_sl, h_sl(j)] -= dx * iW_Tmu

    # Ampere on nodes j = 0 .. nx - 1:
    # j=0 half-cell: H_{1/2} - H(0) + (dx/2) * Y_e * E_0 = 0
    # Radiation BC at x=0: E_0 = delta_{n,0} + S_n, H(0) = delta_{n,0} - sgn(w_n) S_n
    # => H(0) = -sgn(w_n) * E_0 + 2 * delta_{n,0}  (for w_0 > 0)
    # => H_{1/2} + (sgn(w_n) + (dx/2) * Y_e) * E_0 = 2 * delta_{n,0}
    A[e_sl(0), h_sl(0)] += np.eye(H)
    A[e_sl(0), e_sl(0)] += np.diag(sgn_w + 0.5 * dx * Y_e)
    rhs[nh] = 2.0

    for j in range(1, nx):
        A[e_sl(j), h_sl(j)] += np.eye(H)
        A[e_sl(j), h_sl(j - 1)] -= np.eye(H)
        A[e_sl(j), e_sl(j)] += np.diag(dx * Y_e)

    sol = linalg.solve(A, rhs, check_finite=False)
    E_mat = sol[: nx * H].reshape(nx, H)
    S_00 = complex(E_mat[0, nh] - 1.0)
    non_dc_mask = np.arange(H) != nh
    e_perp_norm = float(np.linalg.norm(E_mat[:, non_dc_mask]))
    return {"S_00": S_00, "e_perp_norm": e_perp_norm}


def audit_p0_1_modulated_mu() -> dict[str, Any]:
    """Verify mu_eff(Omega) finite-Omega interpolation for modulated mu(t) vs exact mu_eff=1 for mu===1."""
    d, nx, n_harm = 0.2, 40, 8
    mu_bar, mu_mod = 2.0, 0.6
    mu_harm = mu_bar * math.sqrt(1.0 - mu_mod ** 2)  # exact harmonic mean of 2*(1 + 0.6 cos t) = 1.600
    dw = 1e-4

    sweep_mu = []
    for om in [0.05, 0.5, 2.0, 5.0, 20.0, 100.0]:
        r1 = _solve_1d_modulated_mu_fdfd(d, nx, n_harm, dw, om, mu_bar, mu_mod)
        r2 = _solve_1d_modulated_mu_fdfd(d, nx, n_harm, 2.0 * dw, om, mu_bar, mu_mod)
        r0 = _solve_1d_modulated_mu_fdfd(d, nx, n_harm, 1e-9, om, mu_bar, mu_mod)
        mu_eff = float(-((r2["S_00"] - r1["S_00"]) / dw).imag / (2.0 * d))
        sweep_mu.append({
            "Omega": om,
            "Omega_d": om * d,
            "mu_eff": mu_eff,
            "e_perp_dc_norm": r0["e_perp_norm"],
        })

    # Contrast with non-magnetic mu === 1 with strong time-varying eps(t) = 3*(1 + 0.4 cos(Omega t))
    sweep_nonmag = []
    for om in [0.05, 0.5, 2.0, 5.0, 20.0, 100.0]:
        sp = SpacetimeSlabSpec(
            d=d, omega_mod=om,
            eps_0=np.full(nx, 3.0), eps_cos=np.full((nx, 1), 1.2), eps_sin=np.zeros((nx, 1)),
            sig_0=np.full(nx, 2.0), name="nonmag_test",
        )
        s1 = solve_floquet_fdfd_single(sp, dw, n_harmonics=n_harm)["S_00"]
        s2 = solve_floquet_fdfd_single(sp, 2.0 * dw, n_harmonics=n_harm)["S_00"]
        mu_eff_nm = float(-((s2 - s1) / dw).imag / (2.0 * d))
        sweep_nonmag.append({"Omega": om, "mu_eff": mu_eff_nm})

    return {
        "mu_bar_arith_mean": mu_bar,
        "mu_harmonic_mean_inf_limit": mu_harm,
        "modulated_mu_sweep": sweep_mu,
        "nonmagnetic_mu1_sweep": sweep_nonmag,
    }


# ---------------------------------------------------------------------------
# 2. P0 #2: Sub-Threshold Parametric Reflection Gain (|S_00| > 1 with rho(M) < 1)
# ---------------------------------------------------------------------------


def audit_p0_2_subthreshold_gain() -> dict[str, Any]:
    """Verify sub-threshold parametric reflection gain |S_00| > 1 while strictly Floquet-stable rho(M) < 1."""
    d, nx = 0.2, 24
    sp = SpacetimeSlabSpec(
        d=d, omega_mod=7.85,
        eps_0=np.full(nx, 4.0),
        eps_cos=np.full((nx, 1), 1.55),
        eps_sin=np.zeros((nx, 1)),
        sig_0=np.full(nx, 0.35),
        name="subthreshold_parametric_gain",
    )
    mono_640 = compute_floquet_monodromy(sp.resample_nx(16), k_steps=640)
    uhp = compute_uhp_pole_winding(sp.resample_nx(16), n_harmonics=6)
    ws = np.linspace(0.5, 12.0, 240)
    r00 = np.empty(len(ws))
    rtot = np.empty(len(ws))
    wp = np.empty(len(ws))
    for i, w0 in enumerate(ws):
        r = solve_floquet_fdfd_single(sp, float(w0), n_harmonics=8)
        r00[i] = r["r00"]
        rtot[i] = r["r_tot"]
        wp[i] = r["w_pump"]
    idx_pk = int(np.argmax(r00))
    return {
        "params": {"d": d, "eps_0": 4.0, "eps_cos": 1.55, "sig_0": 0.35, "Omega": 7.85},
        "rho_M_k640": float(mono_640["rho_M"]),
        "N_UHP": int(uhp["N_UHP"]),
        "max_abs_S00": float(r00[idx_pk]),
        "omega_at_max_S00": float(ws[idx_pk]),
        "max_R_tot": float(np.max(rtot)),
        "w_pump_at_max_S00": float(wp[idx_pk]),
        "proves_gain_while_stable": bool(mono_640["rho_M"] < 1.0 and uhp["N_UHP"] == 0 and r00[idx_pk] > 1.05),
    }


# ---------------------------------------------------------------------------
# 3. P0 #5b: Wave 1 Table 2.2/2.3 Cleanup, Converged Monodromy & 3A-hi Finite-Omega
# ---------------------------------------------------------------------------


def _spec_from_dict(sd: dict[str, Any]) -> SpacetimeSlabSpec:
    return SpacetimeSlabSpec(
        d=sd["d"], omega_mod=sd["omega_mod"],
        eps_0=np.array(sd["eps_0"]), eps_cos=np.array(sd["eps_cos"]), eps_sin=np.array(sd["eps_sin"]),
        sig_0=np.array(sd["sig_0"]), sig_cos=np.array(sd["sig_cos"]), sig_sin=np.array(sd["sig_sin"]),
        name=sd["name"],
    )


def _solve_rc_finite_omega_and_rk4(M: float, omega_mod: float = 0.25) -> dict[str, Any]:
    """Solve R || C(t) (G_L = 1, C_bar = 1, C(t) = 1 + M cos(Omega t)) with BOTH
    finite-Omega Floquet harmonic balance AND independent 4th-order RK4 ODE integration."""
    nh = 28
    H = 2 * nh + 1
    harm = np.arange(-nh, nh + 1, dtype=np.float64)
    C_t = np.eye(H, dtype=np.complex128)
    for k in range(H - 1):
        C_t[k, k + 1] = 0.5 * M
        C_t[k + 1, k] = 0.5 * M

    w_grid = np.geomspace(1e-2, 4e2, 450)
    r00 = np.empty(len(w_grid))
    rtot = np.empty(len(w_grid))
    wp = np.empty(len(w_grid))
    qohm = np.empty(len(w_grid))
    bal = np.empty(len(w_grid))
    rhs = np.zeros(H, dtype=np.complex128)
    rhs[nh] = 2.0

    for i, w0 in enumerate(w_grid):
        ws = w0 + harm * omega_mod
        A = np.diag(np.full(H, 2.0, dtype=np.complex128)) - 1j * (ws[:, None] * C_t)
        v = linalg.solve(A, rhs, check_finite=False)
        s = v.copy()
        s[nh] -= 1.0
        r00[i] = float(abs(s[nh]))
        rtot_sq = float(np.sum(np.abs(s) ** 2))
        rtot[i] = math.sqrt(max(rtot_sq, 0.0))
        qohm[i] = float(np.sum(np.abs(v) ** 2))
        wp[i] = float(-np.sum(ws * np.imag(np.conj(v) * (C_t @ v))))
        bal[i] = abs(rtot_sq + qohm[i] - (1.0 + wp[i]))

    I0 = float(np.trapezoid(-np.log(np.maximum(r00, 1e-12)), w_grid))
    Itot = float(np.trapezoid(-np.log(np.maximum(rtot, 1e-12)), w_grid))
    a_eff = qohm / (1.0 + np.maximum(wp, 0.0))
    Iohm = float(np.trapezoid(-np.log(np.sqrt(np.clip(1.0 - a_eff, 1e-12, 1.0))), w_grid))

    # Exact scalar 1-period monodromy: exp(-int_0^T 2 / C(t) dt) = exp(-2 T / sqrt(1 - M^2))
    T = 2.0 * math.pi / omega_mod
    rho_M = math.exp(-2.0 * T / math.sqrt(1.0 - M * M))

    # Independent 4th-order RK4 time-domain verification on 10 probe frequencies
    w_probes = np.geomspace(0.3, 12.0, 10)
    r00_hb = np.empty(len(w_probes))
    rtot_hb = np.empty(len(w_probes))
    r00_rk = np.empty(len(w_probes))
    rtot_rk = np.empty(len(w_probes))
    steps_per_T = 800
    dt = T / steps_per_T
    n_ramp, n_meas = 3, 2
    n_tot = (n_ramp + n_meas) * steps_per_T

    for ip, w0 in enumerate(w_probes):
        ws = w0 + harm * omega_mod
        A = np.diag(np.full(H, 2.0, dtype=np.complex128)) - 1j * (ws[:, None] * C_t)
        v = linalg.solve(A, rhs, check_finite=False)
        s = v.copy(); s[nh] -= 1.0
        r00_hb[ip] = float(abs(s[nh]))
        rtot_hb[ip] = math.sqrt(float(np.sum(np.abs(s) ** 2)))

        # Solve dQ/dt = -2 Q / C(t) + 2 exp(-i w0 t) via RK4 (complex ODE directly!)
        q_state = 0.0j
        v_rec = np.empty(n_meas * steps_per_T, dtype=np.complex128)
        idx_start = n_ramp * steps_per_T

        def f_ode(t_val: float, q_val: complex) -> complex:
            ct = 1.0 + M * math.cos(omega_mod * t_val)
            return -2.0 * q_val / ct + 2.0 * complex(math.cos(w0 * t_val), -math.sin(w0 * t_val))

        for st in range(n_tot):
            t = st * dt
            if st >= idx_start:
                ct = 1.0 + M * math.cos(omega_mod * t)
                v_rec[st - idx_start] = q_state / ct - complex(math.cos(w0 * t), -math.sin(w0 * t))
            k1 = f_ode(t, q_state)
            k2 = f_ode(t + 0.5 * dt, q_state + 0.5 * dt * k1)
            k3 = f_ode(t + 0.5 * dt, q_state + 0.5 * dt * k2)
            k4 = f_ode(t + dt, q_state + dt * k3)
            q_state += (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)

        t_win = (np.arange(idx_start, n_tot) * dt)
        env = (v_rec * np.exp(1j * w0 * t_win)).reshape(n_meas, steps_per_T).mean(axis=0)
        t_per = t_win[:steps_per_T]
        S_rk = np.array([np.mean(env * np.exp(1j * m * omega_mod * t_per)) for m in harm], dtype=np.complex128)
        r00_rk[ip] = float(abs(S_rk[nh]))
        rtot_rk[ip] = math.sqrt(float(np.sum(np.abs(S_rk) ** 2)))

    fsv_0 = compute_ieee_fsv(r00_hb, r00_rk)
    fsv_t = compute_ieee_fsv(rtot_hb, rtot_rk)
    return {
        "M": M,
        "C_max_over_C_min": (1.0 + M) / (1.0 - M),
        "omega_mod": omega_mod,
        "I_bf_0": I0,
        "eta_bf_0": I0 / math.pi,
        "I_bf_tot": Itot,
        "eta_bf_tot": Itot / math.pi,
        "I_bf_ohm": Iohm,
        "eta_bf_ohm": Iohm / math.pi,
        "harmonic_mean_theory": 1.0 / math.sqrt(1.0 - M * M),
        "max_r00": float(np.max(r00)),
        "max_rtot": float(np.max(rtot)),
        "mean_w_pump": float(np.mean(wp)),
        "max_balance_err": float(np.max(bal)),
        "rho_M_exact": rho_M,
        "fsv_hb_rk4_r00_GDM": fsv_0["GDM"],
        "fsv_hb_rk4_rtot_GDM": fsv_t["GDM"],
    }


def audit_p0_5b_wave1_cleanup() -> dict[str, Any]:
    """Separate wide vs narrow bands for 1A/1B, check converged k_steps monodromy, verify 3A-hi at finite Omega."""
    w1 = json.loads((RESULTS_DIR / "wave1_discovery_results.json").read_text())
    lams_narrow = np.linspace(0.4, 4.0, 240)
    w_wide = np.geomspace(2.0 * math.pi / 40.0, 2.0 * math.pi / 0.05, 300)[::-1]
    lams_wide = 2.0 * math.pi / w_wide

    champions_band_audit = {}
    for key in ["champion_1a", "champion_1b"]:
        sp = _spec_from_dict(w1["regime1_cw_spacetime"][key]["spec"])
        sp32 = sp.resample_nx(32)
        sp_stat = SpacetimeSlabSpec(d=sp.d, omega_mod=1.0, eps_0=sp.eps_0, sig_0=sp.sig_0, name=f"stat_{key}").resample_nx(32)
        res_n = evaluate_floquet_spectrum(sp32, lams_narrow, n_harmonics=12)
        res_w = evaluate_floquet_spectrum(sp32, lams_wide, n_harmonics=12)
        st_n = evaluate_floquet_spectrum(sp_stat, lams_narrow, n_harmonics=0)
        st_w = evaluate_floquet_spectrum(sp_stat, lams_wide, n_harmonics=0)
        champions_band_audit[key] = {
            "narrow_band_0.4_4.0": {
                "I_0": float(res_n["I_0"]), "eta_0": float(res_n["eta_0"]),
                "I_tot": float(res_n["I_tot"]), "eta_tot": float(res_n["eta_tot"]),
                "I_ohm": float(res_n["I_ohm"]), "eta_ohm": float(res_n["eta_ohm"]),
                "mean_w_pump": float(res_n["mean_w_pump"]), "max_w_pump": float(res_n["max_w_pump"]),
                "mean_beta_oob": float(res_n["mean_beta_oob"]),
                "static_twin_I_0": float(st_n["I_0"]),
            },
            "wide_band_0.05_40.0": {
                "I_0": float(res_w["I_0"]), "eta_0": float(res_w["eta_0"]),
                "I_tot": float(res_w["I_tot"]), "eta_tot": float(res_w["eta_tot"]),
                "I_ohm": float(res_w["I_ohm"]), "eta_ohm": float(res_w["eta_ohm"]),
                "mean_w_pump": float(res_w["mean_w_pump"]), "max_w_pump": float(res_w["max_w_pump"]),
                "mean_beta_oob": float(res_w["mean_beta_oob"]),
                "static_twin_I_0": float(st_w["I_0"]),
            },
        }

    # Converged k_steps monodromy table across {64, 80, 320, 640, 1280}
    mono_conv = {}
    for label, sp_d in [
        ("champion_1a_cw", w1["regime1_cw_spacetime"]["champion_1a"]["spec"]),
        ("champion_1b_cw_cooling", w1["regime1_cw_spacetime"]["champion_1b"]["spec"]),
        ("champion_2a_pulse_nx24", w1["regime2_pulse_spacetime"]["champion_2a"]["spec"]),
    ]:
        sp = _spec_from_dict(sp_d)
        row = {}
        for ks in [64, 80, 320, 640, 1280]:
            row[f"k_{ks}"] = float(compute_floquet_monodromy(sp, k_steps=ks)["rho_M"])
        mono_conv[label] = row

    # Also champion_2a resampled to nx=16 (used in LyapunovChampionCert.lean!)
    sp_2a_16 = _spec_from_dict(w1["regime2_pulse_spacetime"]["champion_2a"]["spec"]).resample_nx(16)
    mono_conv["champion_2a_pulse_nx16"] = {
        f"k_{ks}": float(compute_floquet_monodromy(sp_2a_16, k_steps=ks)["rho_M"])
        for ks in [64, 80, 320, 640, 1280]
    }

    # Deduplication check: verify 2a and 2b in original JSON were indeed identical
    m2a = w1["regime2_pulse_spacetime"]["champion_2a"]["metrics"]["I_pulse_yee"]
    m2b = w1["regime2_pulse_spacetime"]["champion_2b"]["metrics"]["I_pulse_yee"]

    # Finite-Omega Floquet HB + RK4 verification of 3A-hi (M = 0.95)
    res_3a_hi = _solve_rc_finite_omega_and_rk4(M=0.95, omega_mod=0.25)

    return {
        "champions_band_audit": champions_band_audit,
        "monodromy_k_convergence": mono_conv,
        "champion_2a_2b_dedup_verified": bool(abs(m2a - m2b) < 1e-12),
        "regime_3a_hi_finite_omega": res_3a_hi,
    }


# ---------------------------------------------------------------------------
# 4. P0 #6: Regime 2 Purely Resistive Zero-Pump Pulse Arrival-Phase Sweep & Wings
# ---------------------------------------------------------------------------


def audit_p0_6_regime2_phase_and_wings() -> dict[str, Any]:
    """Reproduce exact pure_resistive_zero_pump champion from run_wave1_wave2_refinements.py
    and compute 16-phase arrival-time sweep + spectral-wing |R_eff| > 1 disclosure + converged monodromy."""
    d, nx = 0.2, 24
    dt, t_total = 0.004, 32.0
    n_steps = int(round(t_total / dt))
    t_mid = (np.arange(n_steps, dtype=np.float64) + 0.5) * dt
    t0_base = 7.0
    lams_eval = np.linspace(0.5, 5.0, 200)
    freqs_eval = 1.0 / lams_eval
    dft_mat = np.exp(-2j * math.pi * np.outer(freqs_eval, t_mid)) * dt

    # Reproduce exact RNG sequence from run_wave1_wave2_refinements.py
    rng = np.random.default_rng(20260419)
    x = np.linspace(0.0, 1.0, nx, endpoint=False)
    best_I = -1e9
    best_cfg = None
    for _ in range(45):
        om_mod = float(rng.uniform(0.6, 5.0))
        tau_p = float(rng.uniform(0.30, 0.70))
        fc_p = float(rng.uniform(0.65, 1.30))
        eps_0 = np.clip(float(rng.uniform(1.5, 9.0)) * (1.0 + float(rng.uniform(-0.4, 1.2)) * (x - 0.5)), 1.05, 15.0)
        sig_0 = np.clip(float(rng.uniform(3.0, 16.0)) * (1.0 + float(rng.uniform(-0.5, 1.6)) * (x - 0.5)), 0.2, 24.0)
        m_sig = float(rng.uniform(0.5, 0.96))
        phi_s = float(rng.uniform(0.0, 2.0 * math.pi))
        sig_c = (m_sig * sig_0 * math.cos(phi_s))[:, None]
        sig_s = (-m_sig * sig_0 * math.sin(phi_s))[:, None]
        sp = SpacetimeSlabSpec(
            d=d, omega_mod=om_mod, eps_0=eps_0, eps_cos=np.zeros((nx, 1)), eps_sin=np.zeros((nx, 1)),
            sig_0=sig_0, sig_cos=sig_c, sig_sin=sig_s, name="pulse_pure_resistive_zero_pump",
        )
        mono = compute_floquet_monodromy(sp.resample_nx(16), k_steps=36)
        if mono["rho_M"] > 0.90:
            continue
        u = (t_mid - t0_base) / tau_p
        e_inc = np.where(np.abs(u) <= 9.0, np.exp(-0.5 * u * u), 0.0) * np.cos(2.0 * math.pi * fc_p * (t_mid - t0_base))
        s_inc = dft_mat @ e_inc
        res_yee = solve_cn_yee_inhomogeneous(sp, dt=dt, t_total=t_total, e_inc_mid_arr=e_inc)
        s_refl = dft_mat @ res_yee["e_refl_mid"]
        valid = np.abs(s_inc) >= 0.10 * np.max(np.abs(s_inc))
        r_yee = np.abs(s_refl[valid] / s_inc[valid])
        I_yee = float(np.trapezoid(-np.log(np.maximum(r_yee, 1e-6)), lams_eval[valid]) / d)
        if I_yee > best_I:
            best_I = I_yee
            best_cfg = (sp, tau_p, fc_p)

    assert best_cfg is not None
    sp, tau_p, fc_p = best_cfg
    T_mod = 2.0 * math.pi / sp.omega_mod

    # 1. Converged monodromy for Regime 2P
    mono_2p = {
        f"k_{ks}": float(compute_floquet_monodromy(sp, k_steps=ks)["rho_M"])
        for ks in [64, 320, 640]
    }

    # 2. 16-phase arrival-time sweep: t0 = t0_base + frac * T_mod
    phase_sweep = []
    for k in range(16):
        frac = k / 16.0
        t0_k = t0_base + frac * T_mod
        u = (t_mid - t0_k) / tau_p
        e_inc = np.where(np.abs(u) <= 9.0, np.exp(-0.5 * u * u), 0.0) * np.cos(2.0 * math.pi * fc_p * (t_mid - t0_k))
        s_inc = dft_mat @ e_inc
        res_yee = solve_cn_yee_inhomogeneous(sp, dt=dt, t_total=t_total, e_inc_mid_arr=e_inc)
        s_refl = dft_mat @ res_yee["e_refl_mid"]
        valid = np.abs(s_inc) >= 0.10 * np.max(np.abs(s_inc))
        r_yee = np.abs(s_refl[valid] / s_inc[valid])
        I_k = float(np.trapezoid(-np.log(np.maximum(r_yee, 1e-6)), lams_eval[valid]) / d)
        phase_sweep.append({
            "phase_frac_T": frac,
            "phase_rad": 2.0 * math.pi * frac,
            "I_pulse": I_k,
            "eta_pulse": I_k / TWO_PI_SQ,
            "Q_ohm_over_Ein": float(res_yee["Q_ohm"] / res_yee["E_inc"]),
            "W_pump_over_Ein": float(res_yee["W_pump_eps"] / res_yee["E_inc"]),
            "max_r_eff_10pct": float(np.max(r_yee)),
        })

    # 3. Spectral-wing |R_eff| > 1 disclosure at phase = 0 across cutoffs {10%, 1%, 0.1%} and wide [0.15, 20]
    u0 = (t_mid - t0_base) / tau_p
    e_inc0 = np.where(np.abs(u0) <= 9.0, np.exp(-0.5 * u0 * u0), 0.0) * np.cos(2.0 * math.pi * fc_p * (t_mid - t0_base))
    res0 = solve_cn_yee_inhomogeneous(sp, dt=dt, t_total=t_total, e_inc_mid_arr=e_inc0)
    s_inc0 = dft_mat @ e_inc0
    s_ref0 = dft_mat @ res0["e_refl_mid"]
    pk_inc = float(np.max(np.abs(s_inc0)))

    wing_cutoffs = {}
    for pct in [0.10, 0.01, 0.001]:
        m = np.abs(s_inc0) >= pct * pk_inc
        r_m = np.abs(s_ref0[m] / s_inc0[m])
        wing_cutoffs[f"cutoff_{pct*100:.1f}pct"] = {
            "lam_range": [float(lams_eval[m][0]), float(lams_eval[m][-1])],
            "max_abs_R_eff": float(np.max(r_m)),
            "I_pulse": float(np.trapezoid(-np.log(np.maximum(r_m, 1e-6)), lams_eval[m]) / d),
        }
    lams_wide = np.linspace(0.15, 20.0, 400)
    dft_w = np.exp(-2j * math.pi * np.outer(1.0 / lams_wide, t_mid)) * dt
    si_w = dft_w @ e_inc0
    sr_w = dft_w @ res0["e_refl_mid"]
    mw = np.abs(si_w) >= 1e-3 * float(np.max(np.abs(si_w)))
    rw = np.abs(sr_w[mw] / si_w[mw])
    wing_cutoffs["wide_0.15_20_0.1pct"] = {
        "lam_range": [float(lams_wide[mw][0]), float(lams_wide[mw][-1])],
        "max_abs_R_eff": float(np.max(rw)),
    }

    cw_2p = evaluate_floquet_spectrum(sp, lams_eval, n_harmonics=6)
    I_vals = [r["I_pulse"] for r in phase_sweep]
    return {
        "omega_mod": float(sp.omega_mod),
        "tau_p": float(tau_p),
        "fc_p": float(fc_p),
        "monodromy_k_convergence": mono_2p,
        "I_pulse_peak": float(max(I_vals)),
        "eta_pulse_peak": float(max(I_vals) / TWO_PI_SQ),
        "I_pulse_min": float(min(I_vals)),
        "eta_pulse_min": float(min(I_vals) / TWO_PI_SQ),
        "I_pulse_phase_avg": float(np.mean(I_vals)),
        "eta_pulse_phase_avg": float(np.mean(I_vals) / TWO_PI_SQ),
        "cw_I_0": float(cw_2p["I_0"]),
        "cw_eta_0": float(cw_2p["eta_0"]),
        "cw_I_tot": float(cw_2p["I_tot"]),
        "phase_sweep_16": phase_sweep,
        "spectral_wings": wing_cutoffs,
    }


def main() -> None:
    t0 = time.perf_counter()
    print("=== Campaign 19 — Referee P0 Physics & Numerical Audits ===")

    print("\n[1/4] P0 #1: Modulated mu(t) finite-Omega interpolation vs non-magnetic mu === 1...")
    p0_1 = audit_p0_1_modulated_mu()
    for r in p0_1["modulated_mu_sweep"]:
        print(f"  Omega={r['Omega']:6.2f} (Omega*d={r['Omega_d']:5.2f}): mu_eff={r['mu_eff']:.6f}, ||E_perp(DC)||={r['e_perp_dc_norm']:.3e}")
    print(f"  Non-magnetic mu===1 max |mu_eff - 1| = {max(abs(r['mu_eff']-1.0) for r in p0_1['nonmagnetic_mu1_sweep']):.2e}")

    print("\n[2/4] P0 #2: Sub-threshold parametric reflection gain counterexample...")
    p0_2 = audit_p0_2_subthreshold_gain()
    print(f"  rho(M)={p0_2['rho_M_k640']:.4f}, N_UHP={p0_2['N_UHP']}, max|S_00|={p0_2['max_abs_S00']:.4f} at omega={p0_2['omega_at_max_S00']:.3f}")

    print("\n[3/4] P0 #5b: Wave 1 wide/narrow separation, converged monodromy, 3A-hi finite-Omega...")
    p0_5b = audit_p0_5b_wave1_cleanup()
    for k, v in p0_5b["champions_band_audit"].items():
        n = v["narrow_band_0.4_4.0"]
        w = v["wide_band_0.05_40.0"]
        print(f"  {k} NARROW [0.4,4.0]: I0={n['I_0']:.3f} (stat={n['static_twin_I_0']:.3f}), Itot={n['I_tot']:.3f}, Iohm={n['I_ohm']:.3f}, wp={n['mean_w_pump']:+.5f} (max {n['max_w_pump']:+.5f})")
        print(f"  {k} WIDE  [0.05,40]: I0={w['I_0']:.3f} (stat={w['static_twin_I_0']:.3f}), Itot={w['I_tot']:.3f}, Iohm={w['I_ohm']:.3f}, wp={w['mean_w_pump']:+.5f} (max {w['max_w_pump']:+.5f})")
    for k, v in p0_5b["monodromy_k_convergence"].items():
        print(f"  Monodromy {k}: " + ", ".join(f"{kk}={vv:.6f}" for kk, vv in v.items()))
    r3 = p0_5b["regime_3a_hi_finite_omega"]
    print(f"  3A-hi (M=0.95, Omega={r3['omega_mod']}): I_BF_0={r3['I_bf_0']:.3f} ({r3['eta_bf_0']:.3f}x), "
          f"I_BF_tot={r3['I_bf_tot']:.3f} ({r3['eta_bf_tot']:.3f}x), I_BF_ohm={r3['I_bf_ohm']:.3f} ({r3['eta_bf_ohm']:.3f}x), "
          f"HB-vs-RK4 GDM=({r3['fsv_hb_rk4_r00_GDM']:.5f}, {r3['fsv_hb_rk4_rtot_GDM']:.5f}), bal={r3['max_balance_err']:.2e}")

    print("\n[4/4] P0 #6: Regime 2 purely resistive pulse arrival-phase sweep & spectral wings...")
    p0_6 = audit_p0_6_regime2_phase_and_wings()
    print(f"  Peak={p0_6['I_pulse_peak']:.3f} ({p0_6['eta_pulse_peak']:.3f}x), Min={p0_6['I_pulse_min']:.3f} ({p0_6['eta_pulse_min']:.3f}x), "
          f"Phase-Avg={p0_6['I_pulse_phase_avg']:.3f} ({p0_6['eta_pulse_phase_avg']:.3f}x), CW I0={p0_6['cw_I_0']:.3f} ({p0_6['cw_eta_0']:.3f}x)")
    for k in [0, 4, 8, 12]:
        r = p0_6["phase_sweep_16"][k]
        print(f"    dt0={r['phase_frac_T']:.2f}T: I_pulse={r['I_pulse']:.3f} ({r['eta_pulse']:.3f}x), Q_ohm/Ein={r['Q_ohm_over_Ein']:.3f}, W_pump/Ein={r['W_pump_over_Ein']:+.5f}")
    for ck, cv in p0_6["spectral_wings"].items():
        print(f"    Wing {ck}: max|R_eff|={cv['max_abs_R_eff']:.3f}")

    out = {
        "elapsed_s": round(time.perf_counter() - t0, 2),
        "p0_1_modulated_mu": p0_1,
        "p0_2_subthreshold_gain": p0_2,
        "p0_5b_wave1_cleanup": p0_5b,
        "p0_6_regime2_phase_wings": p0_6,
    }
    out_path = RESULTS_DIR / "referee_p0_audits.json"
    out_path.write_text(json.dumps(out, indent=2))
    print(f"\n=== REFEREE P0 AUDITS COMPLETE ({out['elapsed_s']}s) -> {out_path} ===")


if __name__ == "__main__":
    main()
