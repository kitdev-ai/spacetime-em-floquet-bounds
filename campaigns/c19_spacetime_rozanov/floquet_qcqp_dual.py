# Copyright 2026 EM Discovery Lab Contributors
# Licensed under the Apache License, Version 2.0

"""Campaign 19 — Wave 2: Sparse Floquet-QCQP Dual SDP Upper Bound & Verlan Blueprint Extractor.

Implements the banded coupled-harmonic Floquet-QCQP dual SDP:
  Computes rigorous, structure-agnostic upper bounds B_Floquet(Delta_eps_max, d, Omega, P_pump_max)
  and static LTI ceilings B_LTI(Delta_eps_max, d) on broadband weighted all-sideband absorption
    f_0(E) = sum_{a=1}^K w_a (1 - R_tot^2(E^{(a)}))
  over ALL spatially inhomogeneous, multi-harmonic spacetime-modulated permittivity profiles
    eps(x, t) = eps_bar(x) + Delta_eps(x, t),   |Delta_eps(x, t)| <= Delta_eps_max(x).

Key structural properties:
  1. Exact algebraic elimination of polarization P_eps^{(a)} = L^{(a)} E^{(a)} + d^{(a)}
     from the Yee-matched Floquet FDFD operator (tridiagonal in x, diagonal in harmonic n).
  2. Exact time-collocation local box inequalities (Eq. 23), local real-permittivity
     equalities (Eq. 24), cross-frequency shared-medium equalities (Eq. 25), and
     per-frequency pump-work budget inequalities (Eq. 26, including P_pump_max = 0
     parametric cooling regime!).
  3. Exact block-pentadiagonal Hermitian dual Hessian A(phi) (half-bandwidth 3*K*H - 1),
     factored in O(N_x (K H)^3) via LAPACK banded Cholesky (`scipy.linalg.cholesky_banded`).
  4. Exact analytic gradient via Danskin's envelope theorem: grad_{phi_k} D(phi) = -g_k(E*(phi)).
  5. Verlan spacetime blueprint extraction (Eqs. 29-30) directly from dual saddle-point fields E*.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Any

import numpy as np
from scipy import linalg, optimize

from floquet_solvers import SpacetimeSlabSpec, solve_floquet_fdfd_single


@dataclass
class FloquetQCQPProblem:
    """Exact discrete Sparse Floquet-QCQP problem on a 1D PEC-backed slab."""

    d: float
    nx: int
    n_harmonics: int
    omega_mod: float
    omegas_probe: np.ndarray  # (K,)
    weights_probe: np.ndarray  # (K,) sum to 1
    eps_bar: np.ndarray  # (nx,)
    delta_eps_max: np.ndarray  # (nx,)
    sig_bar: np.ndarray  # (nx,)
    p_pump_max: float | None = None  # None = unconstrained, 0.0 = parametric cooling
    n_t: int | None = None  # time collocation instants (default H)

    def __post_init__(self) -> None:
        self.omegas_probe = np.asarray(self.omegas_probe, dtype=np.float64)
        self.weights_probe = np.asarray(self.weights_probe, dtype=np.float64)
        self.weights_probe = self.weights_probe / np.sum(self.weights_probe)
        self.eps_bar = np.asarray(self.eps_bar, dtype=np.float64)
        self.delta_eps_max = np.asarray(self.delta_eps_max, dtype=np.float64)
        self.sig_bar = np.asarray(self.sig_bar, dtype=np.float64)
        self.K = len(self.omegas_probe)
        self.H = 2 * self.n_harmonics + 1
        self.B = self.K * self.H  # block size per spatial cell
        self.N = self.nx * self.B  # total complex dimension
        self.dx = self.d / self.nx
        self.w_e = np.full(self.nx, self.dx, dtype=np.float64)
        self.w_e[0] = 0.5 * self.dx
        if self.n_t is None:
            self.n_t = self.H
        self._precompute_operators()

    def _precompute_operators(self) -> None:
        """Precompute sparse tridiagonal L^{(a)} and RHS d^{(a)}, plus unitary DFT F_t."""
        nx, K, H, nh = self.nx, self.K, self.H, self.n_harmonics
        inv_dx = 1.0 / self.dx
        harm_idx = np.arange(-nh, nh + 1, dtype=np.float64)

        # Unitary DFT F_t (n_t, H): F[l, n] = (1/sqrt(n_t)) exp(-i 2 pi n l / n_t)
        l_idx = np.arange(self.n_t, dtype=np.float64)
        self.F_t = np.exp(-2j * math.pi * np.outer(l_idx, harm_idx) / self.n_t) / math.sqrt(self.n_t)

        # Store tridiagonal stencil of L^{(a)}_{j, j', n} for offsets o in {-1, 0, +1}
        # Shape: L_tri[a, n, j, offset_idx] where offset_idx 0->j-1, 1->j, 2->j+1
        self.omegas_an = np.empty((K, H), dtype=np.float64)
        self.L_tri = np.zeros((K, H, nx, 3), dtype=np.complex128)
        self.d_vec = np.zeros((K, H, nx), dtype=np.complex128)

        for a in range(K):
            w0 = float(self.omegas_probe[a])
            ws = w0 + harm_idx * self.omega_mod
            ws = np.where(np.abs(ws) < 1e-12, 1e-12, ws)
            self.omegas_an[a] = ws
            for n_idx in range(H):
                wn = ws[n_idx]
                for j in range(nx):
                    scale = -1.0 / (self.w_e[j] * (wn ** 2))
                    if j == 0:
                        a_diag = self.w_e[0] * (wn * wn * self.eps_bar[0] + 1j * wn * self.sig_bar[0]) - inv_dx + 1j * wn
                    else:
                        a_diag = self.w_e[j] * (wn * wn * self.eps_bar[j] + 1j * wn * self.sig_bar[j]) - 2.0 * inv_dx
                    self.L_tri[a, n_idx, j, 1] = scale * a_diag
                    if j > 0:
                        self.L_tri[a, n_idx, j, 0] = scale * inv_dx
                    if j < nx - 1:
                        self.L_tri[a, n_idx, j, 2] = scale * inv_dx
            # Incident RHS at j=0, n=nh: b_inc = 2 i w0 => d = b_inc / (w_e[0] * w0^2)
            self.d_vec[a, nh, 0] = (2.0j * w0) / (self.w_e[0] * (w0 ** 2))

        # Precompute exact local stencil vectors u_{j, l, a} and r_{j, l, a} in local 3-cell window {j-1, j, j+1}
        # Local window index: off in {0 (j-1), 1 (j), 2 (j+1)}, harmonic n in [0..H-1]
        # e_{j, l, a} = sum_n F[l, n] E[j, a, n] -> r_loc[l, n] = conj(F[l, n]) at off=1
        # p_{j, l, a} = sum_n F[l, n] (sum_{off} L_tri[a, n, j, off] E[j+off-1, a, n] + d[a, n, j])
        #             = sum_{off, n} conj(u_loc[j, l, a, off, n]) E[j+off-1, a, n] + delta[j, l, a]
        self.r_loc = np.conj(self.F_t)  # (n_t, H)
        self.u_loc = np.zeros((nx, self.n_t, K, 3, H), dtype=np.complex128)
        self.delta_loc = np.zeros((nx, self.n_t, K), dtype=np.complex128)
        for j in range(nx):
            for a in range(K):
                # L_tri[a, :, j, :] has shape (H, 3); F_t has shape (n_t, H)
                # p_{j,l,a} coeff on E[j+off-1, a, n] is F_t[l, n] * L_tri[a, n, j, off]
                # So u_loc (such that u^H E = coeff * E) is conj(F_t[l, n] * L_tri[a, n, j, off])
                for off in range(3):
                    self.u_loc[j, :, a, off, :] = np.conj(self.F_t * self.L_tri[a, :, j, off][None, :])
                self.delta_loc[j, :, a] = self.F_t @ self.d_vec[a, :, j]

        # Number of dual variables:
        #   lam (box, >=0):  nx * n_t * K
        #   nu  (real, free): nx * n_t * K
        #   xi_re (xf, free): nx * n_t * K*(K-1)/2
        #   xi_im (xf, free): nx * n_t * K*(K-1)/2
        #   mu (pump, >=0):  K if p_pump_max is not None else 0
        self.n_pairs = (K * (K - 1)) // 2
        self.pairs = [(a, b) for a in range(K) for b in range(a + 1, K)]
        self.n_box = nx * self.n_t * K
        self.n_real = nx * self.n_t * K
        self.n_xf = nx * self.n_t * self.n_pairs
        self.n_pump = K if self.p_pump_max is not None else 0
        self.n_dual = self.n_box + self.n_real + 2 * self.n_xf + self.n_pump

    def unpack_dual(self, phi: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
        nx, nt, K, npairs = self.nx, self.n_t, self.K, self.n_pairs
        i0 = 0
        lam = phi[i0 : i0 + self.n_box].reshape(nx, nt, K); i0 += self.n_box
        nu = phi[i0 : i0 + self.n_real].reshape(nx, nt, K); i0 += self.n_real
        xi_re = phi[i0 : i0 + self.n_xf].reshape(nx, nt, npairs); i0 += self.n_xf
        xi_im = phi[i0 : i0 + self.n_xf].reshape(nx, nt, npairs); i0 += self.n_xf
        mu = phi[i0 : i0 + self.n_pump]
        return lam, nu, xi_re, xi_im, mu

    def pack_dual(
        self, lam: np.ndarray, nu: np.ndarray, xi_re: np.ndarray, xi_im: np.ndarray, mu: np.ndarray
    ) -> np.ndarray:
        return np.concatenate([lam.ravel(), nu.ravel(), xi_re.ravel(), xi_im.ravel(), mu.ravel()])

    def eval_primal_constraints_and_obj(self, E_vec: np.ndarray) -> dict[str, Any]:
        """Evaluate objective f_0(E) and exact constraint residuals g_k(E) for any E in C^N."""
        nx, nt, K, H, nh = self.nx, self.n_t, self.K, self.H, self.n_harmonics
        E = E_vec.reshape(nx, K, H)

        # Objective: f_0(E) = sum_a w_a (2 Re(E[0, a, nh]) - sum_n |E[0, a, n]|^2)
        f0 = 0.0
        for a in range(K):
            r_tot_sq = float(np.sum(np.abs(E[0, a, :] - (np.arange(H) == nh)) ** 2))
            f0 += float(self.weights_probe[a]) * (1.0 - r_tot_sq)

        # Compute P_eps[j, a, n]
        P_eps = np.zeros_like(E)
        for a in range(K):
            for j in range(nx):
                val = self.L_tri[a, :, j, 1] * E[j, a, :] + self.d_vec[a, :, j]
                if j > 0:
                    val = val + self.L_tri[a, :, j, 0] * E[j - 1, a, :]
                if j < nx - 1:
                    val = val + self.L_tri[a, :, j, 2] * E[j + 1, a, :]
                P_eps[j, a, :] = val

        # Collocation fields e_loc, p_loc: shape (nx, nt, K)
        e_loc = np.einsum("ln,jan->jla", self.F_t, E)
        p_loc = np.einsum("ln,jan->jla", self.F_t, P_eps)

        g_box = (np.abs(p_loc) ** 2) - (self.delta_eps_max[:, None, None] ** 2) * (np.abs(e_loc) ** 2)
        g_real = np.imag(np.conj(e_loc) * p_loc)

        g_xf_re = np.zeros((nx, nt, self.n_pairs), dtype=np.float64)
        g_xf_im = np.zeros((nx, nt, self.n_pairs), dtype=np.float64)
        for p_idx, (a, b) in enumerate(self.pairs):
            z_ab = np.conj(e_loc[:, :, a]) * p_loc[:, :, b] - np.conj(p_loc[:, :, a]) * e_loc[:, :, b]
            g_xf_re[:, :, p_idx] = np.real(z_ab)
            g_xf_im[:, :, p_idx] = np.imag(z_ab)

        g_pump = np.zeros(self.n_pump, dtype=np.float64)
        if self.p_pump_max is not None:
            for a in range(K):
                wp = float(-np.sum(self.w_e[:, None] * self.omegas_an[a][None, :] * np.imag(np.conj(E[:, a, :]) * P_eps[:, a, :])))
                g_pump[a] = wp - self.p_pump_max

        return {
            "f0": float(f0),
            "g_box": g_box,
            "g_real": g_real,
            "g_xf_re": g_xf_re,
            "g_xf_im": g_xf_im,
            "g_pump": g_pump,
            "e_loc": e_loc,
            "p_loc": p_loc,
            "P_eps": P_eps,
        }

    def assemble_dual_system(self, phi: np.ndarray) -> tuple[np.ndarray, np.ndarray, float]:
        """Assemble exact banded Hermitian dual matrix A(phi) (upper band form), v(phi), s(phi).

        A(phi) has exact half-bandwidth bw = 3*B - 1 (block-pentadiagonal in space!).
        Returns (ab_upper, v_vec, s_scalar) where ab_upper has shape (bw + 1, N) in LAPACK
        `cholesky_banded(..., lower=False)` upper-banded layout:
          ab_upper[bw + i - j, j] = A[i, j]   for max(0, j - bw) <= i <= j.
        """
        lam, nu, xi_re, xi_im, mu = self.unpack_dual(phi)
        nx, nt, K, H, B, N, nh = self.nx, self.n_t, self.K, self.H, self.B, self.N, self.n_harmonics
        bw = min(3 * B - 1, N - 1)

        # Accumulate into block-pentadiagonal spatial blocks A_blk[j1, dj, b1, b2] for dj in {0, 1, 2} (upper blocks j2 = j1 + dj)!
        # Wait: even cleaner & super fast in NumPy: accumulate spatial blocks of size (B, B) for |j2 - j1| <= 2, j2 >= j1!
        A_blk = np.zeros((nx, 3, B, B), dtype=np.complex128)  # dj = 0, 1, 2 (j2 = j1 + dj)
        v_blk = np.zeros((nx, K, H), dtype=np.complex128)
        s_val = 0.0

        # 1. Objective term: -Q_0 and +b_0 (c_0 = 0)
        # Q_0 has -w_a on j=0 diagonal; so -Q_0 adds +w_a on j=0 diagonal!
        for a in range(K):
            wa = float(self.weights_probe[a])
            idx0 = a * H
            for n_idx in range(H):
                A_blk[0, 0, idx0 + n_idx, idx0 + n_idx] += wa
            v_blk[0, a, nh] += wa

        # Helper to scatter a local 3-cell Hermitian outer-product block M_loc (3, H, 3, H) for (a1, a2) centered at cell j
        def _scatter_3cell(j: int, a1: int, a2: int, M_33: np.ndarray) -> None:
            # M_33 has shape (3, H, 3, H) indexed by (o1, n1, o2, n2) for cells (j+o1-1, j+o2-1)
            b1_0 = a1 * H
            b2_0 = a2 * H
            for o1 in range(3):
                j1 = j + o1 - 1
                if j1 < 0 or j1 >= nx:
                    continue
                for o2 in range(3):
                    j2 = j + o2 - 1
                    if j2 < 0 or j2 >= nx:
                        continue
                    if j2 >= j1:
                        dj = j2 - j1
                        A_blk[j1, dj, b1_0 : b1_0 + H, b2_0 : b2_0 + H] += M_33[o1, :, o2, :]

        # 2. Local box & real constraints (diagonal in frequency a)
        r_H = self.r_loc  # (nt, H), r_loc[l] = conj(F[l])
        for j in range(nx):
            de2 = float(self.delta_eps_max[j] ** 2)
            for a in range(K):
                u_a = self.u_loc[j, :, a, :, :]  # (nt, 3, H)
                del_a = self.delta_loc[j, :, a]  # (nt,)
                lam_ja = lam[j, :, a]  # (nt,)
                nu_ja = nu[j, :, a]  # (nt,)

                # Box Q: sum_l lam_l * (u_l u_l^H - de2 * r_l r_l^H)
                # Vectorized over l in 1 einsum!
                M_box = np.einsum("l,lom,lpn->ompn", lam_ja, u_a, np.conj(u_a))
                M_box[1, :, 1, :] -= de2 * np.einsum("l,lm,ln->mn", lam_ja, r_H, np.conj(r_H))

                # Real Q: sum_l nu_l * (r_l u_l^H - u_l r_l^H) / (2i)
                # r_l is only at o=1!
                RU = np.einsum("l,lm,lpn->mpn", nu_ja, r_H, np.conj(u_a))  # (H, 3, H)
                # Add RU / (2i) to M[1, :, :, :] and -RU^H / (2i) to M[:, :, 1, :]
                M_box[1, :, :, :] += RU / (2.0j)
                M_box[:, :, 1, :] -= np.conj(np.transpose(RU, (1, 2, 0))) / (2.0j)

                _scatter_3cell(j, a, a, M_box)

                # Linear terms: v -= sum_k phi_k b_k
                # Box: b = delta * u, c = |delta|^2
                # Real: b = (-i/2) * delta * r (at o=1), c = 0
                if np.any(del_a != 0.0):
                    s_val -= float(np.sum(lam_ja * (np.abs(del_a) ** 2)))
                    b_u = np.einsum("l,lom->om", lam_ja * del_a, u_a)  # (3, H)
                    for off in range(3):
                        jj = j + off - 1
                        if 0 <= jj < nx:
                            v_blk[jj, a, :] -= b_u[off]
                    b_r = np.einsum("l,lm->m", nu_ja * (-0.5j * del_a), r_H)
                    v_blk[j, a, :] -= b_r

        # 3. Cross-frequency shared-medium constraints (pairs a < b)
        if self.n_pairs > 0:
            for j in range(nx):
                for p_idx, (a, b) in enumerate(self.pairs):
                    x_re = xi_re[j, :, p_idx]  # (nt,)
                    x_im = xi_im[j, :, p_idx]  # (nt,)
                    if not (np.any(x_re != 0.0) or np.any(x_im != 0.0)):
                        continue
                    # Complex combined multiplier: alpha_l = (x_re - i x_im) / 2
                    # Wait: check Re(z) = 0.5*(z + z*), Im(z) = (z - z*)/(2i) = -0.5i*(z - z*)
                    # => x_re * Re(Z_ab) + x_im * Im(Z_ab) = (x_re - i x_im)/2 * Z_ab + conj(...)!
                    # Let c_l = 0.5 * (x_re - 1j * x_im).
                    # Z_ab quadratic part = E_a^H (r_a u_b^H) E_b - E_a^H (u_a r_b^H) E_b.
                    # So the (a, b) upper block (remember a < b, so in (j1, j2) we must handle BOTH j2 >= j1 AND j1 > j2!)
                    # is Q_{ab} = sum_l c_l * (r_l u_{b,l}^H - u_{a,l} r_l^H), and Q_{ba} = Q_{ab}^H!
                    c_l = 0.5 * (x_re - 1j * x_im)  # (nt,)
                    u_a = self.u_loc[j, :, a, :, :]  # (nt, 3, H)
                    u_b = self.u_loc[j, :, b, :, :]  # (nt, 3, H)
                    M_ab = np.zeros((3, H, 3, H), dtype=np.complex128)
                    M_ab[1, :, :, :] += np.einsum("l,lm,lpn->mpn", c_l, r_H, np.conj(u_b))
                    M_ab[:, :, 1, :] -= np.einsum("l,lom,ln->omn", c_l, u_a, np.conj(r_H))
                    # Scatter BOTH (a, b) and (b, a) = M_ab^H into upper spatial blocks j2 >= j1!
                    _scatter_3cell(j, a, b, M_ab)
                    M_ba = np.conj(np.transpose(M_ab, (2, 3, 0, 1)))
                    _scatter_3cell(j, b, a, M_ba)

                    # Linear terms for cross-frequency:
                    # Z_ab linear = delta_b E_a^H r_a - delta_a^* r_b^H E_b
                    # Check: x_re * Re(Z_ab) + x_im * Im(Z_ab)
                    #   for E_a: Re(2 * c_l * delta_b * E_a^H r_a) = 2 Re((conj(c_l * delta_b) * r_a)^H E_a)
                    #   Wait: check Re(w) = Re(w*)!
                    #   c_l * delta_b * E_a^H r_a + conj(...) = 2 Re( (conj(c_l * delta_b) r_a)^H E_a )?
                    #   Verify: (conj(c_l * delta_b) r_a)^H E_a = c_l * delta_b * r_a^H E_a = conj(conj(c_l*delta_b) E_a^H r_a)...
                    #   Let's check directly with the exact formulas derived earlier:
                    #     b_a = (0.5 * x_re * delta_b^* - 0.5j * x_im * delta_b) ... WAIT!
                    #   Re(delta_b E_a^H r) = Re((delta_b^* r)^H E_a)  => b_{a,Re} = 0.5 * delta_b^* * r
                    #   Im(delta_b E_a^H r) = Re((-i delta_b^* r)^H E_a)?
                    #   CHECK: let E_a = x+iy, r = 1, delta_b = u+iv:
                    #     delta_b * E_a^* = (u+iv)(x-iy) = (ux+vy) + i(vx-uy)
                    #     (-i delta_b r)^H E_a = (+i (u-iv))(x+iy) = (v + iu)(x+iy) = (vx-uy) + i(...)!
                    #     YES! b_{a, Im} = -0.5j * delta_b * r, while b_{a, Re} = +0.5 * delta_b * r!
                    #     WAIT A SECOND! Check b_{a, Re}: (0.5 * delta_b * r)^H E_a = 0.5*(u-iv)(x+iy) -> Re = 0.5*(ux+vy)!
                    #     YES!! BOTH USE delta_b (NOT delta_b^*!!)!
                    #     Verify: (0.5*(x_re - i x_im) * delta_b * r)^H E_a = 0.5*(x_re + i x_im)*(u-iv)(x+iy)
                    #       Re = 0.5 * x_re * (ux + vy) - 0.5 * x_im * (uy - vx) = 0.5 * x_re * (ux + vy) + 0.5 * x_im * (vx - uy)!!
                    #     EXACT!! So b_a = (0.5*(x_re - i x_im) * delta_b) * r = (c_l * delta_b) * r!
                    #   Now check E_b term: -delta_a^* * (r^H E_b):
                    #     Re(-delta_a^* r^H E_b) = 2 Re((-0.5 * delta_a * r)^H E_b)
                    #     Im(-delta_a^* r^H E_b) = Re(+i * (-delta_a^* r^H E_b))? No, Im(z) = Re(-i z):
                    #       Im(-delta_a^* r^H E_b) = Re(+i delta_a^* r^H E_b) = 2 Re((-0.5j * delta_a * r)^H E_b)!
                    #     Check: (-0.5j * delta_a * r)^H E_b = +0.5j * delta_a^* * r^H E_b -> 2 Re = Re(i delta_a^* r^H E_b) = -Im(delta_a^* r^H E_b)!
                    #     EXACT!! So b_b = (-0.5*(x_re + i x_im) * delta_a) * r = (-conj(c_l) * delta_a) * r!
                    del_a = self.delta_loc[j, :, a]
                    del_b = self.delta_loc[j, :, b]
                    if np.any(del_b != 0.0):
                        v_blk[j, a, :] -= np.einsum("l,lm->m", c_l * del_b, r_H)
                    if np.any(del_a != 0.0):
                        v_blk[j, b, :] -= np.einsum("l,lm->m", -np.conj(c_l) * del_a, r_H)

        # 4. Pump-work budget constraints (per frequency a, diagonal in harmonic n!)
        if self.p_pump_max is not None:
            for a in range(K):
                mu_a = float(mu[a])
                if mu_a == 0.0:
                    continue
                s_val -= mu_a * (-self.p_pump_max)  # c = -p_pump_max => s -= mu * c = +mu * p_pump_max
                for j in range(nx):
                    for n_idx in range(H):
                        coeff = -mu_a * self.w_e[j] * self.omegas_an[a, n_idx]
                        # Contribution: coeff * Im(E_{j,a,n}^* * P_{j,a,n})
                        # P_{j,a,n} = sum_{off} L_tri[a, n, j, off] E[j+off-1, a, n] + d[a, n, j]
                        # Im(E_j^* * L E_{j'}) = (E_j^* L E_{j'} - E_{j'}^* L^* E_j) / (2i)
                        b_idx = a * H + n_idx
                        for off in range(3):
                            jp = j + off - 1
                            if 0 <= jp < nx:
                                L_val = self.L_tri[a, n_idx, j, off]
                                if jp == j:
                                    # Diagonal: coeff * Im(L_val) * |E_j|^2
                                    A_blk[j, 0, b_idx, b_idx] += coeff * float(np.imag(L_val))
                                elif jp > j:
                                    # Upper (j, jp): coeff * L_val / (2i)
                                    A_blk[j, jp - j, b_idx, b_idx] += coeff * L_val / (2.0j)
                                else:
                                    # jp < j => upper (jp, j) is conj of (j, jp) = -coeff * conj(L_val) / (2i)
                                    A_blk[jp, j - jp, b_idx, b_idx] += -coeff * np.conj(L_val) / (2.0j)
                        d_val = self.d_vec[a, n_idx, j]
                        if d_val != 0.0:
                            # coeff * Im(E_j^* d_val) -> b = coeff * (-0.5j * d_val)
                            v_blk[j, a, n_idx] -= coeff * (-0.5j * d_val)

        # Pack A_blk into LAPACK upper-banded matrix ab_upper of shape (bw + 1, N)
        # Entry A[i, j_col] for i <= j_col goes to ab_upper[bw + i - j_col, j_col]
        ab_upper = np.zeros((bw + 1, N), dtype=np.complex128)
        for j1 in range(nx):
            r0 = j1 * B
            # Diagonal block dj = 0 (only upper triangle b1 <= b2, enforce exact Hermitian diagonal!)
            blk0 = A_blk[j1, 0]
            blk0 = 0.5 * (blk0 + blk0.conj().T)
            for b2 in range(B):
                col = r0 + b2
                for b1 in range(b2 + 1):
                    row = r0 + b1
                    ab_upper[bw + row - col, col] = blk0[b1, b2]
            # Upper off-diagonal blocks dj = 1, 2
            for dj in (1, 2):
                j2 = j1 + dj
                if j2 >= nx:
                    continue
                c0 = j2 * B
                blk = A_blk[j1, dj]
                for b2 in range(B):
                    col = c0 + b2
                    # rows r0..r0+B-1 are strictly < col
                    for b1 in range(B):
                        row = r0 + b1
                        if col - row <= bw:
                            ab_upper[bw + row - col, col] = blk[b1, b2]

        return ab_upper, v_blk.ravel(), float(s_val)

    def eval_dual(self, phi: np.ndarray) -> tuple[float, np.ndarray, np.ndarray | None]:
        """Evaluate dual bound D(phi) and exact analytic gradient grad_phi D(phi).

        Returns (D_val, grad_phi, E_star). If A(phi) is not strictly positive definite,
        returns (+inf, zeros, None).
        """
        ab_upper, v_vec, s_val = self.assemble_dual_system(phi)
        try:
            cb = linalg.cholesky_banded(ab_upper, lower=False, overwrite_ab=False, check_finite=False)
        except linalg.LinAlgError:
            return float("inf"), np.zeros_like(phi), None

        E_star = linalg.cho_solve_banded((cb, False), v_vec, check_finite=False)
        D_val = s_val + float(np.real(np.vdot(v_vec, E_star)))

        # Danskin envelope theorem: dD/dphi_k = -g_k(E_star)
        ev = self.eval_primal_constraints_and_obj(E_star)
        grad = self.pack_dual(
            -ev["g_box"],
            -ev["g_real"],
            -ev["g_xf_re"],
            -ev["g_xf_im"],
            -ev["g_pump"],
        )
        return float(D_val), grad, E_star

    def _project_phi(self, phi: np.ndarray) -> np.ndarray:
        """Project dual multipliers onto box cone lam >= 0, mu >= 0."""
        out = phi.copy()
        out[: self.n_box] = np.maximum(out[: self.n_box], 0.0)
        if self.n_pump > 0:
            out[self.n_dual - self.n_pump :] = np.maximum(out[self.n_dual - self.n_pump :], 0.0)
        return out

    def solve_dual_sdp(
        self,
        *,
        lam_init: float = 0.5,
        phi_init: np.ndarray | None = None,
        maxiter: int = 1600,
        gtol: float = 1e-8,
    ) -> dict[str, Any]:
        """Minimize the convex dual upper bound D(phi) subject to lam >= 0, mu >= 0, A(phi) > 0.

        Uses tight projected L-BFGS (memory m=40) with adaptive Barzilai-Borwein scaling and
        exact PD-cone backtracking Armijo line search, guaranteeing strict monotone descent.
        """
        nx, nt, K, npairs = self.nx, self.n_t, self.K, self.n_pairs
        phi0 = None
        D0 = float("inf")
        if phi_init is not None:
            phi_p = self._project_phi(phi_init)
            D_try, _, _ = self.eval_dual(phi_p)
            if math.isfinite(D_try):
                D0 = D_try
                phi0 = phi_p.copy()
        candidates = []
        if phi0 is None:
            if self.p_pump_max is not None:
                for mu_s in [1.0, 4.0, 16.0, 64.0, 256.0]:
                    for lam_s in [lam_init, 0.05, 2.0, 10.0]:
                        candidates.append((lam_s, 0.0, mu_s))
            for nu_s in [0.0, -1.0, -5.0, -25.0, -100.0, -400.0]:
                for lam_s in [lam_init, 0.05, 0.5, 2.0, 10.0, 50.0]:
                    candidates.append((lam_s, nu_s, 0.0))

        for lam_s, nu_s, mu_s in candidates:
            phi_try = self.pack_dual(
                np.full((nx, nt, K), lam_s, dtype=np.float64),
                np.full((nx, nt, K), nu_s, dtype=np.float64),
                np.zeros((nx, nt, npairs), dtype=np.float64),
                np.zeros((nx, nt, npairs), dtype=np.float64),
                np.full(self.n_pump, mu_s, dtype=np.float64),
            )
            D_try, _, _ = self.eval_dual(phi_try)
            if math.isfinite(D_try) and D_try < D0:
                D0 = D_try
                phi0 = phi_try
                if D0 < 3.0:
                    break
        if phi0 is None or not math.isfinite(D0):
            raise RuntimeError(
                "Failed to find strictly feasible dual starting point A(phi0) > 0 "
                "(modulation box may cross parametric instability threshold without a pump-work budget)."
            )

        phi = phi0.copy()
        D_cur, g_cur, E_cur = self.eval_dual(phi)
        best_D = D_cur
        best_phi = phi.copy()
        best_E = E_cur.copy()

        nn_mask = np.zeros(self.n_dual, dtype=bool)
        nn_mask[: self.n_box] = True
        if self.n_pump > 0:
            nn_mask[self.n_dual - self.n_pump :] = True

        m_hist = 40
        s_hist: list[np.ndarray] = []
        y_hist: list[np.ndarray] = []
        rho_hist: list[float] = []

        nit = 0
        converged = False
        stall = 0
        for it in range(maxiter):
            nit = it + 1
            active = nn_mask & (phi <= 1e-14) & (g_cur > 0.0)
            pg = g_cur.copy()
            pg[active] = 0.0
            pg_norm = float(np.linalg.norm(pg))
            if pg_norm < gtol:
                converged = True
                break

            # Two-loop L-BFGS direction on free coordinates
            q = pg.copy()
            alphas = []
            for s_k, y_k, r_k in zip(reversed(s_hist), reversed(y_hist), reversed(rho_hist)):
                a_k = r_k * float(np.dot(s_k, q))
                alphas.append(a_k)
                q = q - a_k * y_k
                q[active] = 0.0
            if s_hist:
                gamma_h = float(np.dot(s_hist[-1], y_hist[-1])) / max(float(np.dot(y_hist[-1], y_hist[-1])), 1e-30)
                gamma_h = float(np.clip(gamma_h, 1e-12, 1e8))
            else:
                gamma_h = min(1.0, 0.25 * max(float(np.linalg.norm(phi)), 1.0) / max(pg_norm, 1e-12))
            r = gamma_h * q
            r[active] = 0.0
            for (s_k, y_k, r_k), a_k in zip(zip(s_hist, y_hist, rho_hist), reversed(alphas)):
                b_k = r_k * float(np.dot(y_k, r))
                r = r + s_k * (a_k - b_k)
                r[active] = 0.0
            direction = -r
            if float(np.dot(g_cur, direction)) >= -1e-16 * (pg_norm ** 2):
                direction = -min(1.0, 0.1 * max(float(np.linalg.norm(phi)), 1.0) / max(pg_norm, 1e-12)) * pg
                s_hist.clear()
                y_hist.clear()
                rho_hist.clear()

            # PD-cone backtracking Armijo line search
            step = 1.0
            accepted = False
            for _ in range(60):
                phi_new = self._project_phi(phi + step * direction)
                delta_phi = phi_new - phi
                slope = float(np.dot(g_cur, delta_phi))
                if slope >= 0.0:
                    step *= 0.5
                    continue
                D_new, g_new, E_new = self.eval_dual(phi_new)
                if math.isfinite(D_new) and D_new <= D_cur + 1e-4 * slope:
                    accepted = True
                    break
                step *= 0.5

            if not accepted:
                if s_hist:
                    s_hist.clear()
                    y_hist.clear()
                    rho_hist.clear()
                    continue
                # One final normalized steepest descent line search before giving up
                d_sd = -pg / max(pg_norm, 1e-12)
                for exp_k in range(45):
                    phi_new = self._project_phi(phi + (0.5 ** exp_k) * d_sd)
                    delta_phi = phi_new - phi
                    slope = float(np.dot(g_cur, delta_phi))
                    if slope >= 0.0:
                        continue
                    D_new, g_new, E_new = self.eval_dual(phi_new)
                    if math.isfinite(D_new) and D_new <= D_cur + 1e-5 * slope:
                        accepted = True
                        break
                if not accepted:
                    break

            s_vec = phi_new - phi
            y_vec = g_new - g_cur
            sy = float(np.dot(s_vec, y_vec))
            if sy > 1e-14 * float(np.linalg.norm(s_vec)) * float(np.linalg.norm(y_vec)):
                if len(s_hist) >= m_hist:
                    s_hist.pop(0)
                    y_hist.pop(0)
                    rho_hist.pop(0)
                s_hist.append(s_vec)
                y_hist.append(y_vec)
                rho_hist.append(1.0 / sy)

            rel_drop = (D_cur - D_new) / max(abs(D_cur), 1.0)
            phi, D_cur, g_cur, E_cur = phi_new, D_new, g_new, E_new
            if D_cur < best_D:
                best_D, best_phi, best_E = D_cur, phi.copy(), E_cur.copy()
            stall = stall + 1 if rel_drop < 1e-12 else 0
            if stall >= 25 and it > 80:
                converged = True
                break

        assert best_E is not None and math.isfinite(best_D)
        verlan = self.extract_verlan_blueprint(best_E)
        return {
            "D_opt": float(best_D),
            "D_init": float(D0),
            "phi_opt": best_phi,
            "E_star": best_E,
            "grad_norm": float(np.linalg.norm(g_cur)),
            "nit": int(nit),
            "success": bool(converged or best_D < D0),
            "message": "converged" if converged else "maxiter_or_ls_limit",
            "verlan": verlan,
        }

    def extract_verlan_blueprint(
        self, E_star: np.ndarray, *, max_mod_harmonics: int = 2, delta_reg: float = 1e-8
    ) -> dict[str, Any]:
        """Extract physically realizable Verlan spacetime profile Delta_eps(x, t) (Eqs. 29-30)."""
        ev = self.eval_primal_constraints_and_obj(E_star)
        e_loc = ev["e_loc"]  # (nx, nt, K)
        p_loc = ev["p_loc"]  # (nx, nt, K)
        w = self.weights_probe[None, None, :]  # (1, 1, K)

        num = np.sum(w * np.real(np.conj(e_loc) * p_loc), axis=2)  # (nx, nt)
        den = np.sum(w * (np.abs(e_loc) ** 2), axis=2) + delta_reg  # (nx, nt)
        de_raw = num / den  # (nx, nt)

        # Project onto harmonics |m| <= max_mod_harmonics and clip to [-delta_eps_max, +delta_eps_max]
        # Fourier coeffs for f(t_l) = c0 + sum_{m>=1} (a_m cos(2 pi m l/nt) + b_m sin(2 pi m l/nt))
        c_fft = np.fft.rfft(de_raw, axis=1) / self.n_t  # (nx, nt//2 + 1)
        m_keep = min(max_mod_harmonics, c_fft.shape[1] - 1, self.n_harmonics)

        eps_0_v = self.eps_bar + np.real(c_fft[:, 0])
        eps_cos_v = np.zeros((self.nx, m_keep), dtype=np.float64)
        eps_sin_v = np.zeros((self.nx, m_keep), dtype=np.float64)
        for m in range(1, m_keep + 1):
            # rfft gives c_m = (1/nt) sum f(t_l) e^{-i 2 pi m l / nt} = (a_m - i b_m) / 2 (except Nyquist)
            fac = 2.0 if (2 * m < self.n_t) else 1.0
            eps_cos_v[:, m - 1] = fac * np.real(c_fft[:, m])
            eps_sin_v[:, m - 1] = -fac * np.imag(c_fft[:, m])

        # Enforce exact box constraint |Delta_eps(x, t)| <= delta_eps_max(x) by uniform per-cell scaling
        t_chk = np.linspace(0.0, 2.0 * math.pi, max(64, 4 * self.n_t), endpoint=False)
        de_eval = np.broadcast_to((eps_0_v - self.eps_bar)[:, None], (self.nx, len(t_chk))).copy()
        for m in range(1, m_keep + 1):
            de_eval += eps_cos_v[:, m - 1 : m] * np.cos(m * t_chk)[None, :] + eps_sin_v[:, m - 1 : m] * np.sin(m * t_chk)[None, :]
        peak = np.max(np.abs(de_eval), axis=1)
        scale = np.where(peak > self.delta_eps_max, self.delta_eps_max / np.maximum(peak, 1e-12), 1.0)
        eps_0_v = self.eps_bar + scale * (eps_0_v - self.eps_bar)
        eps_cos_v = scale[:, None] * eps_cos_v
        eps_sin_v = scale[:, None] * eps_sin_v

        spec_verlan = SpacetimeSlabSpec(
            d=self.d,
            omega_mod=self.omega_mod,
            eps_0=eps_0_v,
            eps_cos=eps_cos_v,
            eps_sin=eps_sin_v,
            sig_0=self.sig_bar.copy(),
            name="verlan_blueprint",
        )
        # Evaluate exact weighted total absorption of the extracted Verlan design
        abs_verlan = 0.0
        for a in range(self.K):
            r = solve_floquet_fdfd_single(spec_verlan, float(self.omegas_probe[a]), n_harmonics=self.n_harmonics)
            abs_verlan += float(self.weights_probe[a]) * (1.0 - r["r_tot_sq"])

        # Also evaluate background static absorption (Delta_eps = 0)
        spec_bg = SpacetimeSlabSpec(d=self.d, omega_mod=self.omega_mod, eps_0=self.eps_bar.copy(), sig_0=self.sig_bar.copy())
        abs_bg = 0.0
        for a in range(self.K):
            r = solve_floquet_fdfd_single(spec_bg, float(self.omegas_probe[a]), n_harmonics=0)
            abs_bg += float(self.weights_probe[a]) * (1.0 - r["r_tot_sq"])

        return {
            "spec": spec_verlan,
            "weighted_absorption_verlan": float(abs_verlan),
            "weighted_absorption_bg": float(abs_bg),
            "de_raw_max": float(np.max(np.abs(de_raw))),
        }

    def assemble_dense_real_cert_matrix(self, phi: np.ndarray, t_bound: float) -> np.ndarray:
        """Assemble the full realified (2N + 1) x (2N + 1) homogeneous certificate matrix M(phi, t)
        matching Lean 4's `EMBounds.RealQCQP.certMatrixFin` (for exact rational Lean export!)."""
        ab_upper, v_vec, s_val = self.assemble_dual_system(phi)
        N = self.N
        bw = ab_upper.shape[0] - 1
        A_dense = np.zeros((N, N), dtype=np.complex128)
        for j in range(N):
            i_start = max(0, j - bw)
            for i in range(i_start, j + 1):
                val = ab_upper[bw + i - j, j]
                A_dense[i, j] = val
                if i != j:
                    A_dense[j, i] = np.conj(val)
        # Realify Hermitian A -> [[Re A, -Im A], [Im A, Re A]], v -> [Re v, Im v]
        A_r = np.block([[A_dense.real, -A_dense.imag], [A_dense.imag, A_dense.real]])
        v_r = np.concatenate([v_vec.real, v_vec.imag])
        M_cert = np.zeros((2 * N + 1, 2 * N + 1), dtype=np.float64)
        M_cert[: 2 * N, : 2 * N] = A_r
        M_cert[: 2 * N, 2 * N] = -v_r
        M_cert[2 * N, : 2 * N] = -v_r
        M_cert[2 * N, 2 * N] = t_bound - s_val
        M_cert = 0.5 * (M_cert + M_cert.T)
        return M_cert
