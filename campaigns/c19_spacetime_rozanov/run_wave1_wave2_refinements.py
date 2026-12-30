# Copyright 2026 EM Discovery Lab Contributors
# Licensed under the Apache License, Version 2.0

"""Campaign 19 — Targeted Wave 1 & Wave 2 Refinements:
1. Wave 2 K=4 warm-started coupled Floquet-QCQP tightening (initializing joint K=4 dual from
   the exact K=1 uncoupled dual solutions + xi=0 so K=1, 2, 4 tightening is strictly monotonic!).
2. Wave 1 Regime 2 high-impact periodic resistive-switched (W_pump = 0 identically) and
   spacetime permittivity-modulated pulse absorbers under synchronized broadband pulse excitation
   (verifying I_pulse > 2*pi^2 = 19.74 with BOTH independent D-B CN-Yee FDTD and 4th-order SBP-RK4,
   while simultaneously auditing exact CW I_0, I_tot, W_pump/E_in, and rho(M) <= 0.95!).
"""

from __future__ import annotations

import json
import math
import sys
import time
from pathlib import Path
from typing import Any

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))

from floquet_qcqp_dual import FloquetQCQPProblem
from floquet_solvers import (
    SpacetimeSlabSpec,
    compute_ieee_fsv,
    evaluate_floquet_spectrum,
    solve_cn_yee_inhomogeneous,
    solve_sbp_rk4_inhomogeneous,
)
from stability_audit import compute_floquet_monodromy

ROZANOV_CONST = 2.0 * math.pi ** 2
RESULTS_DIR = Path(__file__).resolve().parent / "results"


def refine_wave2_k4_warmstart() -> dict[str, Any]:
    """Warm-start K=4 coupled LTI & Floquet-QCQP from the exact K=1 uncoupled dual solutions!"""
    d = 0.2
    nx = 8
    eps_bar = np.full(nx, 3.0)
    sig_bar = np.full(nx, 2.5)
    de_max = np.full(nx, 0.9)
    om = 4.2
    omegas_4 = np.array([2.2, 3.2, 4.4, 5.8])
    w_4 = np.full(4, 0.25)

    out = {}
    for label, n_harm, p_max in [("LTI", 0, None), ("Floquet_P0", 2, 0.0)]:
        indiv_D = []
        lams, nus, mus = [], [], []
        for a in range(4):
            p1 = FloquetQCQPProblem(
                d=d, nx=nx, n_harmonics=n_harm, omega_mod=om,
                omegas_probe=omegas_4[a : a + 1], weights_probe=np.array([1.0]),
                eps_bar=eps_bar, delta_eps_max=de_max, sig_bar=sig_bar, p_pump_max=p_max,
            )
            s1 = p1.solve_dual_sdp(maxiter=240)
            indiv_D.append(s1["D_opt"])
            lam1, nu1, _, _, mu1 = p1.unpack_dual(s1["phi_opt"])
            lams.append(0.25 * lam1)
            nus.append(0.25 * nu1)
            if p_max is not None:
                mus.append(0.25 * mu1[0])

        p4 = FloquetQCQPProblem(
            d=d, nx=nx, n_harmonics=n_harm, omega_mod=om,
            omegas_probe=omegas_4, weights_probe=w_4,
            eps_bar=eps_bar, delta_eps_max=de_max, sig_bar=sig_bar, p_pump_max=p_max,
        )
        lam0 = np.concatenate(lams, axis=2)
        nu0 = np.concatenate(nus, axis=2)
        xi_re0 = np.zeros((p4.nx, p4.n_t, p4.n_pairs))
        xi_im0 = np.zeros((p4.nx, p4.n_t, p4.n_pairs))
        mu0 = np.array(mus) if p_max is not None else np.zeros(0)
        phi_init = p4.pack_dual(
            lam0 + 1e-4,
            nu0 - (1e-4 if n_harm == 0 else 0.0),
            xi_re0, xi_im0,
            mu0 + (1e-4 if p_max is not None else 0.0),
        )
        D_init, _, _ = p4.eval_dual(phi_init)
        s4 = p4.solve_dual_sdp(phi_init=phi_init, maxiter=400, gtol=1e-7)
        unc_avg = float(np.mean(indiv_D))
        tight_pct = 100.0 * (1.0 - s4["D_opt"] / unc_avg)
        out[label] = {
            "B_uncoupled_avg": unc_avg,
            "D_warmstart_init": float(D_init),
            "B_coupled_joint": float(s4["D_opt"]),
            "tightening_pct": float(tight_pct),
            "verlan_abs": float(s4["verlan"]["weighted_absorption_verlan"]),
            "bg_abs": float(s4["verlan"]["weighted_absorption_bg"]),
            "nit": int(s4.get("nit", 0)),
        }
        print(
            f"  [Wave 2 K=4 Warm-Start {label}] uncoupled={unc_avg:.4f}, init={D_init:.4f} -> "
            f"coupled={s4['D_opt']:.4f} ({tight_pct:+.2f}%, verlan={s4['verlan']['weighted_absorption_verlan']:.4f})"
        )
    return out


def discover_synchronized_pulse_beyond_rozanov() -> dict[str, Any]:
    """Explore broadband pulse excitation on Floquet-stable periodic slabs (d=0.2, rho(M) <= 0.90)
    in two modes:
      1. Purely resistive periodic switching (sigma(x,t) >= 0, eps static -> W_pump == 0 identically!)
      2. Combined periodic permittivity + resistive spacetime modulation (|Delta_eps/eps_bar| <= 0.40)
    Cross-verify winners with BOTH D-B CN-Yee FDTD and 4th-order SBP-RK4 AND exact CW Floquet FDFD!"""
    d = 0.2
    nx = 24
    dt = 0.004
    t_total = 32.0
    n_steps = int(round(t_total / dt))
    t_mid = (np.arange(n_steps, dtype=np.float64) + 0.5) * dt
    t0_p = 7.0
    lams_eval = np.linspace(0.5, 5.0, 200)
    freqs_eval = 1.0 / lams_eval
    dft_mat = np.exp(-2j * math.pi * np.outer(freqs_eval, t_mid)) * dt

    def make_pulse(tau_p: float, fc_p: float) -> tuple[np.ndarray, np.ndarray]:
        u = (t_mid - t0_p) / tau_p
        e_inc = np.where(np.abs(u) <= 9.0, np.exp(-0.5 * u * u), 0.0) * np.cos(2.0 * math.pi * fc_p * (t_mid - t0_p))
        s_inc = dft_mat @ e_inc
        return e_inc, s_inc

    def eval_pulse(spec: SpacetimeSlabSpec, tau_p: float, fc_p: float, verify_sbp: bool = False) -> dict[str, Any]:
        e_inc, s_inc = make_pulse(tau_p, fc_p)
        res_yee = solve_cn_yee_inhomogeneous(spec, dt=dt, t_total=t_total, e_inc_mid_arr=e_inc)
        s_refl = dft_mat @ res_yee["e_refl_mid"]
        # Referee-proof: integrate over wavelengths where |s_inc| >= 10% of peak
        valid = np.abs(s_inc) >= 0.10 * np.max(np.abs(s_inc))
        lams_v = lams_eval[valid]
        r_yee = np.abs(s_refl[valid] / s_inc[valid])
        I_yee = float(np.trapezoid(-np.log(np.maximum(r_yee, 1e-6)), lams_v) / d)
        e_in = res_yee["E_inc"]
        out = {
            "I_pulse_yee": I_yee,
            "eta_pulse_yee": I_yee / ROZANOV_CONST,
            "lam_valid_range": [float(lams_v[0]), float(lams_v[-1])],
            "E_refl_over_Ein": float(res_yee["E_refl_tot"] / e_in),
            "Q_ohm_over_Ein": float(res_yee["Q_ohm"] / e_in),
            "W_pump_over_Ein": float(res_yee["W_pump_eps"] / e_in),
            "balance_rel_err": float(res_yee["balance_rel_err"]),
            "r_yee_min": float(np.min(r_yee)),
            "r_yee_max": float(np.max(r_yee)),
        }
        if verify_sbp:
            # 4th-order SBP-RK4 independent solver
            dt_sbp = 0.002
            def inc_sbp(t: float) -> float:
                us = (t - t0_p) / tau_p
                return (math.exp(-0.5 * us * us) if abs(us) <= 9.0 else 0.0) * math.cos(2.0 * math.pi * fc_p * (t - t0_p))
            res_sbp = solve_sbp_rk4_inhomogeneous(spec, dt=dt_sbp, t_total=t_total, inc_fn=inc_sbp)
            t_sbp = res_sbp["t"]
            e_inc_sbp = np.array([inc_sbp(float(tt)) for tt in t_sbp], dtype=np.float64)
            dft_sbp = np.exp(-2j * math.pi * np.outer(freqs_eval[valid], t_sbp)) * dt_sbp
            s_inc_sbp = dft_sbp @ e_inc_sbp
            s_refl_sbp = dft_sbp @ res_sbp["e_refl"]
            r_sbp = np.abs(s_refl_sbp / np.maximum(np.abs(s_inc_sbp), 1e-30))
            I_sbp = float(np.trapezoid(-np.log(np.maximum(r_sbp, 1e-6)), lams_v) / d)
            fsv = compute_ieee_fsv(r_yee, r_sbp)
            out["I_pulse_sbp"] = I_sbp
            out["eta_pulse_sbp"] = I_sbp / ROZANOV_CONST
            out["fsv_yee_sbp_GDM"] = fsv["GDM"]
        return out

    rng = np.random.default_rng(20260419)
    x = np.linspace(0.0, 1.0, nx, endpoint=False)
    results = {}
    for mode in ["pure_resistive_zero_pump", "spacetime_eps_sig"]:
        best_I = -1e9
        best_cfg = None
        for _ in range(45):
            om_mod = float(rng.uniform(0.6, 5.0))
            tau_p = float(rng.uniform(0.30, 0.70))
            fc_p = float(rng.uniform(0.65, 1.30))
            eps_0 = np.clip(float(rng.uniform(1.5, 9.0)) * (1.0 + float(rng.uniform(-0.4, 1.2)) * (x - 0.5)), 1.05, 15.0)
            sig_0 = np.clip(float(rng.uniform(3.0, 16.0)) * (1.0 + float(rng.uniform(-0.5, 1.6)) * (x - 0.5)), 0.2, 24.0)
            m_sig = float(rng.uniform(0.5, 0.96))
            phi_s = float(rng.uniform(0.0, 2 * math.pi))
            sig_c = (m_sig * sig_0 * math.cos(phi_s))[:, None]
            sig_s = (-m_sig * sig_0 * math.sin(phi_s))[:, None]
            if mode == "pure_resistive_zero_pump":
                eps_c = np.zeros((nx, 1))
                eps_s = np.zeros((nx, 1))
            else:
                m_eps = float(rng.uniform(0.20, 0.395))
                phi_e = float(rng.uniform(0.0, 2 * math.pi))
                k_tw = float(rng.uniform(-3.0, 3.0))
                eps_c = (m_eps * eps_0 * np.cos(k_tw * x + phi_e))[:, None]
                eps_s = (-m_eps * eps_0 * np.sin(k_tw * x + phi_e))[:, None]
            sp = SpacetimeSlabSpec(
                d=d, omega_mod=om_mod, eps_0=eps_0, eps_cos=eps_c, eps_sin=eps_s,
                sig_0=sig_0, sig_cos=sig_c, sig_sin=sig_s, name=f"pulse_{mode}",
            )
            mono = compute_floquet_monodromy(sp.resample_nx(16), k_steps=36)
            if mono["rho_M"] > 0.90:
                continue
            ev = eval_pulse(sp, tau_p, fc_p, verify_sbp=False)
            if ev["I_pulse_yee"] > best_I:
                best_I = ev["I_pulse_yee"]
                best_cfg = (sp, tau_p, fc_p, mono["rho_M"])

        sp, tau_p, fc_p, rho_16 = best_cfg
        ev_full = eval_pulse(sp, tau_p, fc_p, verify_sbp=True)
        cw = evaluate_floquet_spectrum(sp, np.linspace(0.5, 5.0, 120), n_harmonics=3)
        results[mode] = {
            "tau_p": tau_p, "fc_p": fc_p, "rho_M_nx16": float(rho_16),
            "pulse_metrics": ev_full,
            "cw_metrics": {
                "I_0": cw["I_0"], "eta_0": cw["eta_0"],
                "I_tot": cw["I_tot"], "eta_tot": cw["eta_tot"],
                "I_ohm": cw["I_ohm"], "mean_w_pump": cw["mean_w_pump"],
            },
        }
        print(
            f"  [Pulse {mode}] I_pulse(Yee)={ev_full['I_pulse_yee']:.2f} ({ev_full['eta_pulse_yee']:.2f}x), "
            f"I_pulse(SBP)={ev_full['I_pulse_sbp']:.2f} (GDM={ev_full['fsv_yee_sbp_GDM']:.4f}), "
            f"W_pump/Ein={ev_full['W_pump_over_Ein']:+.5f}, Q_ohm/Ein={ev_full['Q_ohm_over_Ein']:.3f}, "
            f"CW I0={cw['I_0']:.2f}, rho={rho_16:.4f}"
        )
    return results


def main() -> None:
    t0 = time.perf_counter()
    print("=== Campaign 19 Wave 1 & Wave 2 Targeted Refinements ===")
    k4_res = refine_wave2_k4_warmstart()
    pulse_res = discover_synchronized_pulse_beyond_rozanov()
    out = {
        "elapsed_s": round(time.perf_counter() - t0, 2),
        "wave2_k4_warmstart": k4_res,
        "wave1_pulse_refinements": pulse_res,
    }
    out_path = RESULTS_DIR / "wave1_wave2_refinements.json"
    out_path.write_text(json.dumps(out, indent=2))
    print(f"=== REFINEMENTS DONE ({out['elapsed_s']}s) -> {out_path} ===")


if __name__ == "__main__":
    main()
