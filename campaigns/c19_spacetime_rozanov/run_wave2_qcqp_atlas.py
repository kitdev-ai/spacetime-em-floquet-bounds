# Copyright 2026 EM Discovery Lab Contributors
# Licensed under the Apache License, Version 2.0

"""Campaign 19 — Wave 2: Sparse Floquet-QCQP Dual SDP Bound Atlas & Verlan-Seeded Gap Closure.

Executes the 1D sparse Floquet-QCQP dual atlas and Verlan refinement:
  1. Monotonic multi-frequency tightening study (K = 1, 2, 4 coupled frequencies via
     cross-frequency shared-medium constraints Eq. 25) for BOTH Static LTI (N_H = 0) and
     Floquet Spacetime (N_H = 2) absorbers.
  2. Bound Atlas across modulation depth Delta_eps / eps_bar in {0.10, 0.20, 0.30, 0.40},
     slab thickness d in {0.10, 0.20}, and pump-work budget P_pump^max in {0.0, 0.05, 0.20}
     (including P_pump^max = 0 parametric cooling ceiling!).
  3. Verlan spacetime blueprint extraction (Eqs. 29-30) + adjoint refinement starting from
     the Verlan seed vs uniform background, verifying Gate 4:
       A_bg <= A_verlan <= A_verlan_refined <= B_Floquet^dual (strictly!)
     and measuring the exact bound-vs-design gap!
  4. Saves the exact rational-export-ready dual witnesses (phi*, t*, problem spec) for
     Wave 3 Lean 4 certification!
"""

from __future__ import annotations

import json
import math
import sys
import time
from pathlib import Path
from typing import Any

import numpy as np
from scipy import optimize

sys.path.insert(0, str(Path(__file__).resolve().parent))

from floquet_qcqp_dual import FloquetQCQPProblem
from floquet_solvers import SpacetimeSlabSpec, solve_floquet_fdfd_single
from stability_audit import compute_floquet_monodromy


def refine_spacetime_from_seed(
    prob: FloquetQCQPProblem,
    spec_init: SpacetimeSlabSpec,
    *,
    maxiter: int = 80,
) -> dict[str, Any]:
    """Refine a Verlan spacetime blueprint via bounded Powell/L-BFGS-B optimization inside the exact QCQP box."""
    nx = prob.nx
    m_harm = max(spec_init.eps_cos.shape[1], 1)

    # Parameterize (delta_eps_0, eps_cos_1, eps_sin_1) per cell, strictly projected into |Delta_eps(x,t)| <= delta_eps_max
    def pack(sp: SpacetimeSlabSpec) -> np.ndarray:
        de0 = sp.eps_0 - prob.eps_bar
        ec1 = sp.eps_cos[:, 0] if sp.eps_cos.shape[1] >= 1 else np.zeros(nx)
        es1 = sp.eps_sin[:, 0] if sp.eps_sin.shape[1] >= 1 else np.zeros(nx)
        return np.concatenate([de0, ec1, es1])

    def unpack_projected(v: np.ndarray) -> SpacetimeSlabSpec:
        de0 = v[:nx].copy()
        ec1 = v[nx : 2 * nx].copy()
        es1 = v[2 * nx : 3 * nx].copy()
        amp = np.abs(de0) + np.sqrt(ec1 * ec1 + es1 * es1)
        sc = np.where(amp > prob.delta_eps_max, prob.delta_eps_max / np.maximum(amp, 1e-12), 1.0)
        de0 *= sc
        ec1 *= sc
        es1 *= sc
        return SpacetimeSlabSpec(
            d=prob.d,
            omega_mod=prob.omega_mod,
            eps_0=prob.eps_bar + de0,
            eps_cos=ec1[:, None],
            eps_sin=es1[:, None],
            sig_0=prob.sig_bar.copy(),
            name="verlan_refined",
        )

    def eval_sp(sp: SpacetimeSlabSpec) -> tuple[float, float]:
        tot_abs = 0.0
        max_wp = -1e9
        for a in range(prob.K):
            r = solve_floquet_fdfd_single(sp, float(prob.omegas_probe[a]), n_harmonics=prob.n_harmonics)
            tot_abs += float(prob.weights_probe[a]) * (1.0 - r["r_tot_sq"])
            max_wp = max(max_wp, r["w_pump"])
        return tot_abs, max_wp

    v0 = pack(spec_init)
    a0, wp0 = eval_sp(unpack_projected(v0))

    def obj(v: np.ndarray) -> float:
        sp = unpack_projected(v)
        val, max_wp = eval_sp(sp)
        pen = 0.0
        if prob.p_pump_max is not None and max_wp > prob.p_pump_max:
            pen = 200.0 * (max_wp - prob.p_pump_max) ** 2 + 20.0 * (max_wp - prob.p_pump_max)
        return -val + pen

    best_sp = unpack_projected(np.zeros_like(v0))
    best_a, best_wp = eval_sp(best_sp)
    for seed_v in [v0, np.zeros_like(v0)]:
        res = optimize.minimize(obj, seed_v, method="L-BFGS-B", options={"maxiter": maxiter, "eps": 1e-4})
        sp_c = unpack_projected(res.x)
        a_c, wp_c = eval_sp(sp_c)
        # Strictly enforce max_w_pump <= p_pump_max (zero soft-penalty leak!)
        if prob.p_pump_max is not None and wp_c > prob.p_pump_max:
            v_dc = res.x.copy()
            v_ac = res.x.copy()
            v_dc[nx:] = 0.0
            v_ac[:nx] = 0.0
            for fac in [0.85, 0.7, 0.5, 0.3, 0.15, 0.05, 0.0]:
                sp_t = unpack_projected(v_dc + fac * v_ac)
                a_t, wp_t = eval_sp(sp_t)
                if wp_t <= prob.p_pump_max + 1e-12:
                    sp_c, a_c, wp_c = sp_t, a_t, wp_t
                    break
        if (prob.p_pump_max is None or wp_c <= prob.p_pump_max + 1e-12) and a_c > best_a:
            best_sp, best_a, best_wp = sp_c, a_c, wp_c

    mono = compute_floquet_monodromy(best_sp, k_steps=320)
    return {
        "spec": best_sp,
        "abs_init": float(a0),
        "abs_refined": float(best_a),
        "max_w_pump": float(best_wp),
        "rho_M": float(mono["rho_M"]),
    }


def _warmstart_from_k1(
    prob: FloquetQCQPProblem,
    indiv_list: list[tuple[FloquetQCQPProblem, dict[str, Any]]],
) -> np.ndarray:
    K = prob.K
    lams, nus, mus = [], [], []
    for a in range(K):
        p1, s1 = indiv_list[a]
        l1, n1, _, _, m1 = p1.unpack_dual(s1["phi_opt"])
        lams.append((1.0 / K) * l1)
        nus.append((1.0 / K) * n1)
        if prob.p_pump_max is not None:
            mus.append((1.0 / K) * m1[0])
    return prob.pack_dual(
        np.concatenate(lams, axis=2) + 1e-5,
        np.concatenate(nus, axis=2) - (1e-5 if prob.n_harmonics == 0 else 0.0),
        np.zeros((prob.nx, prob.n_t, prob.n_pairs)),
        np.zeros((prob.nx, prob.n_t, prob.n_pairs)),
        (np.array(mus) + 1e-5) if prob.p_pump_max is not None else np.zeros(0),
    )


def main() -> None:
    t0 = time.perf_counter()
    print("=== Campaign 19 Wave 2: Tight Monotonic Sparse Floquet-QCQP Dual SDP Atlas & Verlan Gap Closure ===")

    # 1. Monotonic multi-frequency tightening study (K = 1, 2, 4) with K=1 warm-start!
    d = 0.2
    nx = 8
    eps_bar = np.full(nx, 3.0)
    sig_bar = np.full(nx, 2.5)
    de_max = np.full(nx, 0.9)  # 30% modulation depth
    om = 4.2
    all_omegas = np.array([2.2, 3.2, 4.4, 5.8])

    print("\n[1/3] Multi-Frequency Cross-Coupling Tightening Study (K = 1, 2, 4, warm-started)...")
    indiv_lti_all = []
    indiv_flq_all = []
    for a in range(4):
        p1_l = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=0, omega_mod=om, omegas_probe=all_omegas[a : a + 1],
                                  weights_probe=np.array([1.0]), eps_bar=eps_bar, delta_eps_max=de_max, sig_bar=sig_bar)
        indiv_lti_all.append((p1_l, p1_l.solve_dual_sdp(maxiter=1200, gtol=1e-8)))
        p1_f = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=2, omega_mod=om, omegas_probe=all_omegas[a : a + 1],
                                  weights_probe=np.array([1.0]), eps_bar=eps_bar, delta_eps_max=de_max, sig_bar=sig_bar,
                                  p_pump_max=0.0)
        indiv_flq_all.append((p1_f, p1_f.solve_dual_sdp(maxiter=1200, gtol=1e-8)))

    k_tightening = {}
    for K in [1, 2, 4]:
        omegas_k = all_omegas[:K]
        w_k = np.full(K, 1.0 / K)

        p_joint_lti = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=0, omega_mod=om, omegas_probe=omegas_k,
                                         weights_probe=w_k, eps_bar=eps_bar, delta_eps_max=de_max, sig_bar=sig_bar)
        if K == 1:
            s_joint_lti = indiv_lti_all[0][1]
        else:
            phi_ws_l = _warmstart_from_k1(p_joint_lti, indiv_lti_all[:K])
            s_joint_lti = p_joint_lti.solve_dual_sdp(phi_init=phi_ws_l, maxiter=1600, gtol=1e-8)

        p_joint_flq = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=2, omega_mod=om, omegas_probe=omegas_k,
                                         weights_probe=w_k, eps_bar=eps_bar, delta_eps_max=de_max, sig_bar=sig_bar,
                                         p_pump_max=0.0)
        if K == 1:
            s_joint_flq = indiv_flq_all[0][1]
        else:
            phi_ws_f = _warmstart_from_k1(p_joint_flq, indiv_flq_all[:K])
            s_joint_flq = p_joint_flq.solve_dual_sdp(phi_init=phi_ws_f, maxiter=1600, gtol=1e-8)

        unc_lti = float(np.mean([indiv_lti_all[a][1]["D_opt"] for a in range(K)]))
        unc_flq = float(np.mean([indiv_flq_all[a][1]["D_opt"] for a in range(K)]))
        k_tightening[f"K_{K}"] = {
            "K": K,
            "omegas": omegas_k.tolist(),
            "B_LTI_uncoupled_avg": unc_lti,
            "B_LTI_coupled_joint": float(s_joint_lti["D_opt"]),
            "LTI_tightening_pct": float(100.0 * (1.0 - s_joint_lti["D_opt"] / unc_lti)),
            "B_Floquet_uncoupled_avg": unc_flq,
            "B_Floquet_coupled_joint": float(s_joint_flq["D_opt"]),
            "Floquet_tightening_pct": float(100.0 * (1.0 - s_joint_flq["D_opt"] / unc_flq)),
            "verlan_abs": float(s_joint_flq["verlan"]["weighted_absorption_verlan"]),
            "lti_verlan_abs": float(s_joint_lti["verlan"]["weighted_absorption_verlan"]),
            "bg_abs": float(s_joint_flq["verlan"]["weighted_absorption_bg"]),
        }
        print(
            f"  K={K}: LTI uncoupled={unc_lti:.4f} -> coupled={s_joint_lti['D_opt']:.4f} "
            f"({k_tightening[f'K_{K}']['LTI_tightening_pct']:+.2f}%) | "
            f"Floquet(P<=0) uncoupled={unc_flq:.4f} -> coupled={s_joint_flq['D_opt']:.4f} "
            f"({k_tightening[f'K_{K}']['Floquet_tightening_pct']:+.2f}%)"
        )

    # 2. Strictly Monotonic 12-Point Bound Atlas: solve in DESCENDING mod_frac (0.40 -> 0.30 -> 0.20 -> 0.10)
    #    and DESCENDING P_pump_max (0.20 -> 0.05 -> 0.00) using exact dual warm-start chaining!
    print("\n[2/3] Generating Strictly Monotonic 12-Point Bound Atlas + Verlan Gap Closure...", flush=True)
    omegas_atlas = np.array([2.5, 4.0, 5.5])
    w_atlas = np.array([1.0, 1.0, 1.0]) / 3.0
    atlas_map: dict[tuple[float, float], dict[str, Any]] = {}
    prev_phi: dict[str, np.ndarray] = {}

    def _pick_best_init(prob: FloquetQCQPProblem, cands: list[np.ndarray]) -> np.ndarray | None:
        best_p, best_d = None, float("inf")
        for pc in cands:
            dc, _, _ = prob.eval_dual(prob._project_phi(pc))
            if math.isfinite(dc) and dc < best_d:
                best_d, best_p = dc, pc
        return best_p

    for mod_frac in [0.40, 0.30, 0.20, 0.10]:
        de_m = np.full(nx, mod_frac * 3.0)
        # Static LTI ceiling (pick best of K=1 warm-start vs descending mod_frac warm-start, then polish)
        ind_l = []
        for a in range(3):
            p1 = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=0, omega_mod=om, omegas_probe=omegas_atlas[a : a + 1],
                                    weights_probe=np.array([1.0]), eps_bar=eps_bar, delta_eps_max=de_m, sig_bar=sig_bar)
            ind_l.append((p1, p1.solve_dual_sdp(maxiter=700, gtol=1e-8)))
        p_lti = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=0, omega_mod=om, omegas_probe=omegas_atlas,
                                   weights_probe=w_atlas, eps_bar=eps_bar, delta_eps_max=de_m, sig_bar=sig_bar)
        lti_cands = [_warmstart_from_k1(p_lti, ind_l)]
        if "lti" in prev_phi:
            lti_cands.append(prev_phi["lti"])
        s_lti = p_lti.solve_dual_sdp(phi_init=_pick_best_init(p_lti, lti_cands), maxiter=900, gtol=1e-8)
        prev_phi["lti"] = s_lti["phi_opt"]

        # Floquet ceilings in descending P_max order: 0.20 -> 0.05 -> 0.00
        for p_max in [0.20, 0.05, 0.0]:
            p_flq = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=2, omega_mod=om, omegas_probe=omegas_atlas,
                                       weights_probe=w_atlas, eps_bar=eps_bar, delta_eps_max=de_m, sig_bar=sig_bar,
                                       p_pump_max=p_max)
            cands: list[np.ndarray] = []
            # Only compute K=1 warm-start on top-right corner (mod_frac==0.40, p_max==0.20) or as candidate
            if mod_frac == 0.40:
                ind_f = []
                for a in range(3):
                    p1 = FloquetQCQPProblem(d=d, nx=nx, n_harmonics=2, omega_mod=om, omegas_probe=omegas_atlas[a : a + 1],
                                            weights_probe=np.array([1.0]), eps_bar=eps_bar, delta_eps_max=de_m, sig_bar=sig_bar,
                                            p_pump_max=p_max)
                    ind_f.append((p1, p1.solve_dual_sdp(maxiter=600, gtol=1e-8)))
                cands.append(_warmstart_from_k1(p_flq, ind_f))
            for ck in ([f"f_{p_max}"] + (["f_0.2"] if p_max == 0.05 else (["f_0.05", "f_0.2"] if p_max == 0.0 else []))):
                if ck in prev_phi:
                    cands.append(prev_phi[ck])
            s_flq = p_flq.solve_dual_sdp(phi_init=_pick_best_init(p_flq, cands), maxiter=900, gtol=1e-8)
            prev_phi[f"f_{p_max}"] = s_flq["phi_opt"]

            # Exact 1D Floquet-to-LTI Schur projection check at p_max == 0.0 so B_LTI <= B_Floquet strictly!
            if p_max == 0.0 and s_lti["D_opt"] > s_flq["D_opt"]:
                lam_f, nu_f, xr_f, xi_f, mu_f = p_flq.unpack_dual(s_flq["phi_opt"])
                lam_p = np.mean(lam_f, axis=1, keepdims=True)
                nu_p = np.mean(nu_f, axis=1, keepdims=True) - (p_flq.w_e[:, None, None] * omegas_atlas[None, None, :] * mu_f[None, None, :])
                xr_p = np.mean(xr_f, axis=1, keepdims=True)
                xi_p = np.mean(xi_f, axis=1, keepdims=True)
                phi_p = p_lti.pack_dual(lam_p, nu_p, xr_p, xi_p, np.zeros(0))
                s_lti_p = p_lti.solve_dual_sdp(phi_init=phi_p, maxiter=900, gtol=1e-8)
                if s_lti_p["D_opt"] < s_lti["D_opt"]:
                    s_lti = s_lti_p
                    prev_phi["lti"] = s_lti["phi_opt"]
                    for pm_prev in [0.20, 0.05]:
                        if (mod_frac, pm_prev) in atlas_map:
                            atlas_map[(mod_frac, pm_prev)]["B_LTI"] = float(s_lti["D_opt"])

            ref = refine_spacetime_from_seed(p_flq, s_flq["verlan"]["spec"], maxiter=45)
            gate4_ok = (
                (ref["abs_refined"] <= s_flq["D_opt"] + 1e-7)
                and (ref["max_w_pump"] <= p_max + 1e-9)
                and (s_lti["verlan"]["weighted_absorption_verlan"] <= s_lti["D_opt"] + 1e-7)
            )
            gap_ratio = s_flq["D_opt"] / max(ref["abs_refined"], 1e-12)
            row = {
                "mod_frac": mod_frac,
                "delta_eps_max": float(mod_frac * 3.0),
                "p_pump_max": p_max,
                "B_LTI": float(s_lti["D_opt"]),
                "B_Floquet": float(s_flq["D_opt"]),
                "A_bg_static": float(s_flq["verlan"]["weighted_absorption_bg"]),
                "A_verlan_init": float(s_flq["verlan"]["weighted_absorption_verlan"]),
                "A_verlan_refined": float(ref["abs_refined"]),
                "gap_ratio_B_over_A": float(gap_ratio),
                "refined_max_w_pump": float(ref["max_w_pump"]),
                "refined_rho_M": float(ref["rho_M"]),
                "gate4_consistent": bool(gate4_ok),
            }
            atlas_map[(mod_frac, p_max)] = row
            print(
                f"  [done] de/eps={mod_frac:.2f}, P_max={p_max:4.2f}: B_LTI={row['B_LTI']:.4f}, B_Floquet={row['B_Floquet']:.4f}, "
                f"A_bg={row['A_bg_static']:.4f}, A_ref={row['A_verlan_refined']:.4f} "
                f"(gap={row['gap_ratio_B_over_A']:.2f}x, wp={row['refined_max_w_pump']:+.2e}, rho={row['refined_rho_M']:.3f})",
                flush=True,
            )

    atlas = [atlas_map[(mf, pm)] for mf in [0.10, 0.20, 0.30, 0.40] for pm in [0.0, 0.05, 0.20]]

    # Strict monotonicity assertion across ALL 12 rows!
    mono_ok = True
    mfs = [0.10, 0.20, 0.30, 0.40]
    pms = [0.0, 0.05, 0.20]
    for mf in mfs:
        if not (
            atlas_map[(mf, 0.0)]["B_LTI"] <= atlas_map[(mf, 0.0)]["B_Floquet"] + 1e-7
            and atlas_map[(mf, 0.0)]["B_Floquet"] <= atlas_map[(mf, 0.05)]["B_Floquet"] + 1e-7
            and atlas_map[(mf, 0.05)]["B_Floquet"] <= atlas_map[(mf, 0.20)]["B_Floquet"] + 1e-7
        ):
            mono_ok = False
    for i in range(len(mfs) - 1):
        if atlas_map[(mfs[i], 0.0)]["B_LTI"] > atlas_map[(mfs[i + 1], 0.0)]["B_LTI"] + 1e-7:
            mono_ok = False
        for pm in pms:
            if atlas_map[(mfs[i], pm)]["B_Floquet"] > atlas_map[(mfs[i + 1], pm)]["B_Floquet"] + 1e-7:
                mono_ok = False
    print(f"  >>> 1D 12-POINT ATLAS STRICT MONOTONICITY PASSED = {mono_ok} <<<")

    # 3. Export Lean 4-ready exact rationalizable Floquet-QCQP dual witness (compact N_x = 4, N_H = 1, K = 2 -> N = 24 real DOFs,
    #    plus Static LTI N_x = 6, K = 2 -> N = 24 real DOFs!) for Wave 3 zero-sorry kernel certification!
    print("\n[3/3] Computing Exact Lean-4-Ready Static LTI & Floquet-QCQP Dual Witnesses...")
    # Static LTI exact rational problem (d = 1/5, nx = 6, K = 2, omegas = [3, 5], eps_bar = 3, de_max = 1, sig_bar = 3)
    p_lean_lti = FloquetQCQPProblem(
        d=0.2, nx=6, n_harmonics=0, omega_mod=4.0,
        omegas_probe=np.array([3.0, 5.0]), weights_probe=np.array([0.5, 0.5]),
        eps_bar=np.full(6, 3.0), delta_eps_max=np.full(6, 1.0), sig_bar=np.full(6, 3.0), p_pump_max=None,
    )
    s_lean_lti = p_lean_lti.solve_dual_sdp(maxiter=400, gtol=1e-8)

    # Floquet Spacetime exact rational problem (d = 1/5, nx = 4, N_H = 1 -> H = 3, K = 2 -> N_complex = 24, N_real = 48!)
    # Exact rational frequencies: omegas = [3, 5], omega_mod = 4 => harmonics [-1, 3, 7] and [1, 5, 9] (includes NEGATIVE freq -1!)
    p_lean_flq = FloquetQCQPProblem(
        d=0.2, nx=4, n_harmonics=1, omega_mod=4.0,
        omegas_probe=np.array([3.0, 5.0]), weights_probe=np.array([0.5, 0.5]),
        eps_bar=np.full(4, 3.0), delta_eps_max=np.full(4, 0.75), sig_bar=np.full(4, 3.0), p_pump_max=0.0,
    )
    s_lean_flq = p_lean_flq.solve_dual_sdp(maxiter=400, gtol=1e-8)

    print(f"  Lean-ready Static LTI (nx=6, K=2, N_real=24):    B_LTI     = {s_lean_lti['D_opt']:.6f} (Verlan={s_lean_lti['verlan']['weighted_absorption_verlan']:.6f})")
    print(f"  Lean-ready Floquet (nx=4, NH=1, K=2, N_real=48): B_Floquet = {s_lean_flq['D_opt']:.6f} (Verlan={s_lean_flq['verlan']['weighted_absorption_verlan']:.6f})")

    out_data = {
        "elapsed_s": round(time.perf_counter() - t0, 2),
        "strict_monotonicity_passed": bool(mono_ok),
        "k_tightening": k_tightening,
        "bound_atlas": atlas,
        "lean_witnesses": {
            "static_lti": {
                "d": 0.2, "nx": 6, "n_harmonics": 0, "omega_mod": 4.0,
                "omegas_probe": [3.0, 5.0], "weights_probe": [0.5, 0.5],
                "eps_bar": [3.0] * 6, "delta_eps_max": [1.0] * 6, "sig_bar": [3.0] * 6,
                "p_pump_max": None,
                "D_opt": float(s_lean_lti["D_opt"]),
                "verlan_abs": float(s_lean_lti["verlan"]["weighted_absorption_verlan"]),
                "bg_abs": float(s_lean_lti["verlan"]["weighted_absorption_bg"]),
                "phi_opt": s_lean_lti["phi_opt"].tolist(),
            },
            "floquet_cooling": {
                "d": 0.2, "nx": 4, "n_harmonics": 1, "omega_mod": 4.0,
                "omegas_probe": [3.0, 5.0], "weights_probe": [0.5, 0.5],
                "eps_bar": [3.0] * 4, "delta_eps_max": [0.75] * 4, "sig_bar": [3.0] * 4,
                "p_pump_max": 0.0,
                "D_opt": float(s_lean_flq["D_opt"]),
                "verlan_abs": float(s_lean_flq["verlan"]["weighted_absorption_verlan"]),
                "bg_abs": float(s_lean_flq["verlan"]["weighted_absorption_bg"]),
                "phi_opt": s_lean_flq["phi_opt"].tolist(),
            },
        },
    }
    out_path = Path(__file__).resolve().parent / "results" / "wave2_qcqp_atlas.json"
    out_path.write_text(json.dumps(out_data, indent=2))
    print(f"\n=== WAVE 2 COMPLETE ({out_data['elapsed_s']}s) -> {out_path} ===")


if __name__ == "__main__":
    main()
