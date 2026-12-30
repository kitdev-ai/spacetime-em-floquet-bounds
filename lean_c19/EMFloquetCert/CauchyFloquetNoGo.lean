import EMFloquetCert.ShlivinskiHadadCheck
import Mathlib.Analysis.Complex.Basic
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.MeasureTheory.Integral.Bochner.Set
import Mathlib.MeasureTheory.Measure.Lebesgue.Basic
import Mathlib.Tactic

/-!
# Machine-Checked Algebraic & Measure-Theoretic Proof Skeleton:
# Cauchy–Floquet Non-Magnetic CW No-Go Theorem & Bode–Fano Separation

## Scope & Trusted Computing Base (TCB) Transparency
This module is a **machine-checked algebraic and measure-theoretic proof skeleton** for the
Campaign 19 Section 2.1 Cauchy–Floquet Non-Magnetic CW No-Go Theorem:
- **What IS formally proved from Mathlib (zero `sorry`, zero custom axioms):**
  1. Discrete spatial induction for DC Faraday + PEC (`E₀ ≡ 0`) and first-order `O(ω₀)` Faraday
     telescoping (`S₀₀(0) = -1`, `S₀₀'(0) = -2 i d μ_eff`, `-Im(S₀₀'(0)) / (2 d) = μ_eff`).
  2. Algebraic decoupling of non-DC Floquet harmonics (`E_⊥ = 0`) given injectivity of the
     homogeneous non-DC operator `A_⊥`.
  3. Exact harmonic-vs-arithmetic mean inequalities (`H(c) ≤ A(c)`, strict `<` for non-constant),
     and the fast-modulation / constant-flux homogenization limit (`Ω d → ∞`) for modulated `μ(t)`.
  4. Exact complex algebra of UHP Blaschke factors (`‖B_z(ω)‖ = 1` on `ℝ`, `< 1` on UHP,
     wavelength penalty `(π / d) |Im(2π / z)| = (2π² / d) Im(z) / |z|² > 0`), the upper bound
     `I₀^full ≤ 2π² μ_eff`, and the minimum-phase equality criterion.
  5. Lebesgue `MeasureTheory.setIntegral` finite-band monotonicity (`I_tot(B) ≤ I₀(B) ≤ I₀^full`)
     under the explicit **no-out-of-band-gain hypothesis** `0 < ‖S₀₀(λ)‖ ≤ 1` on `(0, ∞)`.
  6. End-to-end syntactic wiring `(a) → (b) → (c)` in `cauchy_floquet_nonmagnetic_cw_nogo`, where
     the discrete Faraday/PEC lemma (with `μ = 1` passed into `hFaraday1`) feeds
     `-Im(S₀₀'(0)) / (2 d) = 1` into the Cauchy–Blaschke premise `hCauchy` and Lebesgue
     finite-band hierarchy. Note that `E_perp = 0` (from `hStable`, `hSysPerp`) is proved
     independently in the output tuple (DC harmonic decoupling) rather than consumed downstream.
  7. Exact separation between the fast-modulation constant-flux Rozanov contraction (`η_Roz < 1`)
     and the CW Bode–Fano reactance enlargement (`η_BF > 1`, `η_Roz * η_BF = 1`).
- **What is modeled as an explicit premise (NOT re-proved from Mathlib PDE/complex analysis):**
  1. `hCauchy`: the complex-analytic Cauchy / Poisson–Jensen Blaschke integral identity relating
     `(1/d) ∫_{(0,∞)} ln(1/‖S₀₀(λ)‖) dλ` to `2π² (-Im(S₀₀'(0))/(2d)) - (π/d) ∑ |Im(2π/z)|`.
     Here `S₀₀ : ℝ → ℂ` is evaluated on wavelengths `λ ∈ (0, ∞)`, whereas `S₀₀_0, S₀₀_d0 : ℂ`
     represent the frequency-domain DC value and derivative `S_freq(0), S_freq'(0)` linked to
     `S₀₀` solely via `hCauchy` (no `HasDerivAt` link is formalized, and `zeros` is a finite list
     modeling Blaschke zeros without a singular inner factor).
  2. `hStable : Function.Injective A_perp`: invertibility of the homogeneous non-DC Floquet
     Maxwell operator at `ω₀ = 0` (guaranteed physically by `ρ(M) < 1`).
  3. `hNoGain : ∀ lam > 0, 0 < ‖S₀₀ lam‖ ∧ ‖S₀₀ lam‖ ≤ 1`: passive scattering (no parametric
     reflection gain on `ℝ`). Note: time-varying `ε(x,t) > 0, σ ≥ 0` is parametrically pumped
     (NOT passive) and can exhibit sub-threshold reflection gain `|S₀₀| > 1` even when `ρ(M) < 1`;
     hence `hNoGain` is an essential, independent physical hypothesis!
  4. Physical scope exclusions: local, non-bianisotropic constitutive laws, non-magnetic `μ ≡ 1`
     (for finite `Ω`), damped Drude dispersion (`γ > 0`, excluding lossless London screening
     `γ = 0`), and CW steady-state scattering (distinct from finite-pulse spectral ratios).
  5. **Important note on modulated permeability `μ(t)`:** The harmonic-mean identity
     `μ_eff = ⟨μ(t)⁻¹⟩⁻¹` holds ONLY in the **fast-modulation / constant-flux homogenization
     limit (`Ω d → ∞`)** where `B(t) = B₀` is time-independent. At finite `Ω`, DC magnetic
     field `H₀ = 2` sources nonzero AC electric harmonics via `i n Ω μ_n H₀ ≠ 0`, and
     `μ_eff(Ω)` exhibits non-monotonic interpolation from `μ_bar` (`Ω d → 0`), dipping below
     `⟨μ⁻¹⟩⁻¹` at intermediate `Ω d` before approaching `⟨μ⁻¹⟩⁻¹` as `Ω d → ∞`.

Zero `sorry`, zero custom `axiom`, zero `native_decide`.
-/

namespace EMFloquetCert

open Real Complex MeasureTheory BigOperators

/-! ## Part (a): Harmonic/Arithmetic Means & Low-Frequency Faraday + PEC + Floquet Decoupling -/

/-- Discrete arithmetic mean `(1 / N) ∑ k, c k`. -/
noncomputable def arithMean {N : ℕ} (c : Fin N → ℝ) : ℝ :=
  (∑ k : Fin N, c k) / (N : ℝ)

/-- Discrete harmonic mean `N / ∑ k, (c k)⁻¹`. -/
noncomputable def harmonicMean {N : ℕ} (c : Fin N → ℝ) : ℝ :=
  (N : ℝ) / (∑ k : Fin N, (c k)⁻¹)

lemma harmonicMean_pos {N : ℕ} (hN : 0 < N) {c : Fin N → ℝ} (hc : ∀ k, 0 < c k) :
    0 < harmonicMean c := by
  unfold harmonicMean
  have hNpos : (0 : ℝ) < (N : ℝ) := by exact_mod_cast hN
  have : Nonempty (Fin N) := ⟨⟨0, hN⟩⟩
  have hsum : 0 < ∑ k : Fin N, (c k)⁻¹ :=
    Finset.sum_pos (fun k _ => inv_pos.mpr (hc k)) Finset.univ_nonempty
  exact div_pos hNpos hsum

lemma arithMean_pos {N : ℕ} (hN : 0 < N) {c : Fin N → ℝ} (hc : ∀ k, 0 < c k) :
    0 < arithMean c := by
  unfold arithMean
  have hNpos : (0 : ℝ) < (N : ℝ) := by exact_mod_cast hN
  have : Nonempty (Fin N) := ⟨⟨0, hN⟩⟩
  have hsum : 0 < ∑ k : Fin N, c k :=
    Finset.sum_pos (fun k _ => hc k) Finset.univ_nonempty
  exact div_pos hsum hNpos

/-- For constant unit permeability `μ ≡ 1`, `harmonicMean μ = 1` identically. -/
theorem harmonicMean_const_one {N : ℕ} (hN : 0 < N) :
    harmonicMean (fun _ : Fin N => (1 : ℝ)) = 1 := by
  unfold harmonicMean
  have hNne : (N : ℝ) ≠ 0 := by exact_mod_cast Nat.ne_of_gt hN
  simp [hNne]

/-- For constant unit permeability `μ ≡ 1`, `arithMean μ = 1` identically. -/
theorem arithMean_const_one {N : ℕ} (hN : 0 < N) :
    arithMean (fun _ : Fin N => (1 : ℝ)) = 1 := by
  unfold arithMean
  have hNne : (N : ℝ) ≠ 0 := by exact_mod_cast Nat.ne_of_gt hN
  simp [hNne]

/-- Harmonic mean is bounded above by arithmetic mean (`μ_eff ≤ μ_bar`). -/
theorem harmonicMean_le_arithMean {N : ℕ} (hN : 0 < N) {c : Fin N → ℝ} (hc : ∀ k, 0 < c k) :
    harmonicMean c ≤ arithMean c :=
  harmonic_mean_le_arith_mean hN c hc

/-- Algebraic variance identity for the harmonic-arithmetic gap:
    `2 * ((∑ c_j) * (∑ c_k⁻¹) - N^2) = ∑_j ∑_k (c_j - c_k)^2 / (c_j * c_k)`. -/
private lemma two_mul_prod_sub_sq {N : ℕ} {c : Fin N → ℝ} (hc : ∀ k, 0 < c k) :
    2 * ((∑ j : Fin N, c j) * (∑ k : Fin N, (c k)⁻¹) - (N : ℝ) ^ 2) =
      ∑ j : Fin N, ∑ k : Fin N, (c j - c k) ^ 2 / (c j * c k) := by
  have hterm : ∀ j k : Fin N,
      (c j - c k) ^ 2 / (c j * c k) = c j * (c k)⁻¹ + c k * (c j)⁻¹ - 2 := by
    intro j k
    have hj : c j ≠ 0 := ne_of_gt (hc j)
    have hk : c k ≠ 0 := ne_of_gt (hc k)
    field_simp [hj, hk]
    ring
  simp_rw [hterm, Finset.sum_sub_distrib, Finset.sum_add_distrib]
  have h1 : (∑ j : Fin N, ∑ k : Fin N, c j * (c k)⁻¹) =
      (∑ j : Fin N, c j) * (∑ k : Fin N, (c k)⁻¹) := by
    rw [Finset.sum_mul]
    refine Finset.sum_congr rfl fun j _ => ?_
    rw [Finset.mul_sum]
  have h2 : (∑ j : Fin N, ∑ k : Fin N, c k * (c j)⁻¹) =
      (∑ j : Fin N, c j) * (∑ k : Fin N, (c k)⁻¹) := by
    rw [Finset.sum_comm]
    exact h1
  have h3 : (∑ _j : Fin N, ∑ _k : Fin N, (2 : ℝ)) = 2 * (N : ℝ) ^ 2 := by
    simp only [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
    ring
  rw [h1, h2, h3]
  ring

/-- **Strict Harmonic–Arithmetic Separation Inequality:**
    For any strictly positive non-constant periodic waveform `c : Fin N → ℝ` (`∃ j k, c j ≠ c k`),
    the harmonic mean is strictly smaller than the arithmetic mean:
    `harmonicMean c < arithMean c`. -/
theorem harmonicMean_lt_arithMean_of_nonconst {N : ℕ} (hN : 0 < N) {c : Fin N → ℝ}
    (hc : ∀ k, 0 < c k) (hnc : ∃ j k : Fin N, c j ≠ c k) :
    harmonicMean c < arithMean c := by
  obtain ⟨j₀, k₀, hne⟩ := hnc
  have hNpos : (0 : ℝ) < (N : ℝ) := by exact_mod_cast hN
  have : Nonempty (Fin N) := ⟨⟨0, hN⟩⟩
  have hinv_pos : 0 < ∑ k : Fin N, (c k)⁻¹ :=
    Finset.sum_pos (fun k _ => inv_pos.mpr (hc k)) Finset.univ_nonempty
  have hdouble_pos : 0 < ∑ j : Fin N, ∑ k : Fin N, (c j - c k) ^ 2 / (c j * c k) := by
    have hinner_nonneg : ∀ j : Fin N, 0 ≤ ∑ k : Fin N, (c j - c k) ^ 2 / (c j * c k) := fun j =>
      Finset.sum_nonneg fun k _ => div_nonneg (sq_nonneg _) (le_of_lt (mul_pos (hc j) (hc k)))
    have hterm_pos : 0 < (c j₀ - c k₀) ^ 2 / (c j₀ * c k₀) :=
      div_pos (sq_pos_of_ne_zero (sub_ne_zero.mpr hne)) (mul_pos (hc j₀) (hc k₀))
    have hinner_pos : 0 < ∑ k : Fin N, (c j₀ - c k) ^ 2 / (c j₀ * c k) :=
      lt_of_lt_of_le hterm_pos
        (Finset.single_le_sum
          (fun k _ => div_nonneg (sq_nonneg _) (le_of_lt (mul_pos (hc j₀) (hc k))))
          (Finset.mem_univ k₀))
    exact lt_of_lt_of_le hinner_pos
      (Finset.single_le_sum (fun j _ => hinner_nonneg j) (Finset.mem_univ j₀))
  have hgap : (N : ℝ) ^ 2 < (∑ j : Fin N, c j) * (∑ k : Fin N, (c k)⁻¹) := by
    linarith [two_mul_prod_sub_sq hc]
  unfold harmonicMean arithMean
  rw [div_lt_div_iff₀ hinv_pos hNpos]
  nlinarith

/-- **Step (a.1) — DC Faraday + PEC Forces Zero Carrier Electric Field Everywhere:**
    On a spatial Yee mesh `0..nx` with PEC at `x = d` (`E₀(nx) = 0`) and DC Faraday's law
    `E₀(j+1) - E₀(j) = 0`, the carrier electric field vanishes identically across the slab. -/
theorem dc_faraday_pec_forces_zero_E {nx : ℕ} (E₀ : Fin (nx + 1) → ℂ)
    (hFaraday : ∀ j : Fin nx, E₀ j.succ - E₀ j.castSucc = 0)
    (hPEC : E₀ (Fin.last nx) = 0) :
    ∀ j : Fin (nx + 1), E₀ j = 0 := by
  intro j
  suffices h : ∀ k : ℕ, (hk : k ≤ nx) → E₀ ⟨nx - k, by omega⟩ = 0 by
    have hj := h (nx - j.val) (Nat.sub_le nx j.val)
    have hidx : (⟨nx - (nx - j.val), by omega⟩ : Fin (nx + 1)) = j := by
      ext
      dsimp
      have hjlt := j.isLt
      omega
    rwa [hidx] at hj
  intro k
  induction k with
  | zero =>
      intro _
      simpa [Fin.last] using hPEC
  | succ m ih =>
      intro hms
      have hm : m ≤ nx := Nat.le_of_succ_le hms
      have hlt : nx - (m + 1) < nx := by omega
      have hf := hFaraday ⟨nx - (m + 1), hlt⟩
      have hsucc : (⟨nx - (m + 1), hlt⟩ : Fin nx).succ = ⟨nx - m, by omega⟩ := by
        ext
        simp only [Fin.val_succ]
        omega
      have hcast : (⟨nx - (m + 1), hlt⟩ : Fin nx).castSucc = ⟨nx - (m + 1), by omega⟩ := rfl
      rw [hsucc, hcast, ih hm, zero_sub, neg_eq_zero] at hf
      exact hf

/-- **Step (a.2) — Floquet Stability Forces Exact Harmonic Decoupling at DC:**
    If the homogeneous non-DC Floquet operator `A_⊥` is injective (no zero-frequency Floquet
    eigenmode, guaranteed by `ρ(M) < 1`) and the non-DC harmonics satisfy `A_⊥ E_⊥ + C E₀ = 0`,
    then `E₀ = 0` forces `E_⊥ = 0` identically. -/
theorem floquet_stability_decouples_harmonics {V W : Type*}
    [AddCommGroup V] [Module ℂ V] [AddCommGroup W] [Module ℂ W]
    (A_perp : V →ₗ[ℂ] V) (C_coup : W →ₗ[ℂ] V)
    (hStable : Function.Injective A_perp)
    {E_perp : V} {E₀ : W}
    (hSys : A_perp E_perp + C_coup E₀ = 0)
    (hE0 : E₀ = 0) :
    E_perp = 0 := by
  rw [hE0, map_zero, add_zero] at hSys
  exact hStable (by simpa [map_zero] using hSys)

/-- **Step (a.3) — Fast-Modulation (`Ω d → ∞`) Constant-Flux Limit for Periodic Permeability:**
    In the fast-modulation homogenization limit (`Ω d → ∞`) where magnetic flux is pinned to
    a time-independent constant `B(t_k) = B₀` and `H(t_k) = B₀ / μ(t_k)` for positive periodic
    samples `μ(t_k) > 0`, the time-averaged magnetic field `H₀ = (1/N) ∑_k H(t_k)` satisfies
    `B₀ = harmonicMean μ * H₀`.
    (Note: at finite `Ω`, `H₀ = 2` drives nonzero `E_⊥` via `i n Ω μ_n H₀ ≠ 0`, so `μ_eff(Ω)`
    interpolates from `arithMean μ` as `Ω d → 0` toward `harmonicMean μ` only as `Ω d → ∞`.) -/
theorem dc_magnetic_flux_const_and_mu_eff {N : ℕ} (hN : 0 < N)
    (μ : Fin N → ℝ) (hμ : ∀ k, 0 < μ k) (B₀ : ℂ) :
    let H_avg : ℂ := ((∑ k : Fin N, B₀ / (μ k : ℂ)) / (N : ℂ))
    B₀ = (harmonicMean μ : ℂ) * H_avg := by
  dsimp only
  have hNne : (N : ℝ) ≠ 0 := by exact_mod_cast Nat.ne_of_gt hN
  have : Nonempty (Fin N) := ⟨⟨0, hN⟩⟩
  have hinv_pos : 0 < ∑ k : Fin N, (μ k)⁻¹ :=
    Finset.sum_pos (fun k _ => inv_pos.mpr (hμ k)) Finset.univ_nonempty
  have hinv_ne : (∑ k : Fin N, (μ k)⁻¹) ≠ 0 := ne_of_gt hinv_pos
  have hsum : (∑ k : Fin N, B₀ / (μ k : ℂ)) = B₀ * ((∑ k : Fin N, (μ k)⁻¹ : ℝ) : ℂ) := by
    push_cast
    rw [Finset.mul_sum]
    refine Finset.sum_congr rfl fun k _ => ?_
    rw [div_eq_mul_inv]
  rw [hsum]
  unfold harmonicMean
  push_cast
  have hNneC : (N : ℂ) ≠ 0 := by exact_mod_cast hNne
  have hinv_neC : ((∑ k : Fin N, (μ k)⁻¹ : ℝ) : ℂ) ≠ 0 := by exact_mod_cast hinv_ne
  push_cast at hinv_neC
  field_simp [hNneC, hinv_neC]

/-- **Step (a.4) — Exact First-Order `O(ω₀)` Faraday Integration Across a PEC-Backed Slab:**
    Given DC radiation BC `1 + S₀₀(0) = E₀(0) = 0`, `H₀(0) = 1 - S₀₀(0)`, DC Ampère
    `H₀(j+1) - H₀(j) = 0`, and first-order Faraday `E₀'(j+1) - E₀'(j) = i (d / nx) μ_eff H₀(j)`
    with PEC `E₀'(nx) = 0`, we obtain:
    1. `S₀₀(0) = -1` and `H₀(j) = 2` identically,
    2. `S₀₀'(0) = E₀'(0) = -2 i d μ_eff`,
    3. `-Im(S₀₀'(0)) / (2 d) = μ_eff`. -/
theorem low_freq_faraday_pec_S00_deriv {nx : ℕ} (hnx : 0 < nx) {d μ_eff : ℝ} (hd : 0 < d)
    (S₀₀_0 S₀₀_d0 : ℂ)
    (E₀ H₀ E₀_d : Fin (nx + 1) → ℂ)
    (hFaraday0 : ∀ j : Fin nx, E₀ j.succ - E₀ j.castSucc = 0)
    (hPEC0 : E₀ (Fin.last nx) = 0)
    (hRadE : (1 : ℂ) + S₀₀_0 = E₀ 0)
    (hRadH : (1 : ℂ) - S₀₀_0 = H₀ 0)
    (hAmpere0 : ∀ j : Fin nx, H₀ j.succ - H₀ j.castSucc = 0)
    (hFaraday1 : ∀ j : Fin nx,
      E₀_d j.succ - E₀_d j.castSucc =
        Complex.I * ((d / (nx : ℝ) : ℝ) : ℂ) * (μ_eff : ℂ) * H₀ j.castSucc)
    (hPEC1 : E₀_d (Fin.last nx) = 0)
    (hRadEd : S₀₀_d0 = E₀_d 0) :
    S₀₀_0 = -1 ∧
    S₀₀_d0 = -(((2 * d * μ_eff : ℝ) : ℂ) * Complex.I) ∧
    -(S₀₀_d0.im) / (2 * d) = μ_eff := by
  have hE0_all := dc_faraday_pec_forces_zero_E E₀ hFaraday0 hPEC0
  have hE0_zero : E₀ 0 = 0 := hE0_all 0
  have hS0 : S₀₀_0 = -1 := by
    have h1 : (1 : ℂ) + S₀₀_0 = 0 := hRadE.trans hE0_zero
    exact eq_neg_of_add_eq_zero_right h1
  have hH0_0 : H₀ 0 = 2 := by
    rw [hS0] at hRadH
    norm_num at hRadH
    exact hRadH.symm
  have hH0_all : ∀ j : Fin (nx + 1), H₀ j = 2 := by
    intro j
    suffices h : ∀ k : ℕ, (hk : k ≤ nx) → H₀ ⟨k, by omega⟩ = 2 from
      h j.val (Nat.le_of_lt_succ j.isLt)
    intro k
    induction k with
    | zero =>
        intro _
        exact hH0_0
    | succ m ih =>
        intro hms
        have hlt : m < nx := Nat.lt_of_succ_le hms
        have ha := hAmpere0 ⟨m, hlt⟩
        have hprev := ih (Nat.le_of_lt hlt)
        have hcast : H₀ (⟨m, hlt⟩ : Fin nx).castSucc = 2 := hprev
        have hsucc : (⟨m, hlt⟩ : Fin nx).succ = ⟨m + 1, by omega⟩ := rfl
        rw [hsucc, hcast, sub_eq_zero] at ha
        exact ha
  have hstep : ∀ j : Fin nx,
      E₀_d j.succ - E₀_d j.castSucc =
        Complex.I * ((2 * (d / (nx : ℝ)) * μ_eff : ℝ) : ℂ) := by
    intro j
    rw [hFaraday1 j, hH0_all j.castSucc]
    push_cast
    ring
  have htele : ∀ k : ℕ, (hk : k ≤ nx) →
      E₀_d ⟨nx - k, by omega⟩ =
        -((k : ℂ) * (Complex.I * ((2 * (d / (nx : ℝ)) * μ_eff : ℝ) : ℂ))) := by
    intro k
    induction k with
    | zero =>
        intro _
        simpa [Fin.last] using hPEC1
    | succ m ih =>
        intro hms
        have hm : m ≤ nx := Nat.le_of_succ_le hms
        have hlt : nx - (m + 1) < nx := by omega
        have hs := hstep ⟨nx - (m + 1), hlt⟩
        have hsucc : (⟨nx - (m + 1), hlt⟩ : Fin nx).succ = ⟨nx - m, by omega⟩ := by
          ext
          simp only [Fin.val_succ]
          omega
        have hcast : (⟨nx - (m + 1), hlt⟩ : Fin nx).castSucc = ⟨nx - (m + 1), by omega⟩ := rfl
        rw [hsucc, hcast, ih hm] at hs
        rw [Nat.cast_add, Nat.cast_one]
        linear_combination -hs
  have hEd0 : E₀_d 0 = -(((2 * d * μ_eff : ℝ) : ℂ) * Complex.I) := by
    have h0 := htele nx (le_refl nx)
    have hidx : (⟨nx - nx, by omega⟩ : Fin (nx + 1)) = 0 := by
      ext
      simp
    rw [hidx] at h0
    rw [h0]
    have hnx_ne : (nx : ℝ) ≠ 0 := by exact_mod_cast Nat.ne_of_gt hnx
    have hnx_neC : (nx : ℂ) ≠ 0 := by exact_mod_cast hnx_ne
    push_cast
    field_simp [hnx_neC]
  have hSd0 : S₀₀_d0 = -(((2 * d * μ_eff : ℝ) : ℂ) * Complex.I) := hRadEd.trans hEd0
  refine ⟨hS0, hSd0, ?_⟩
  rw [hSd0]
  simp only [Complex.neg_im, Complex.mul_im, Complex.ofReal_re, Complex.ofReal_im,
    Complex.I_re, Complex.I_im, mul_one, zero_mul, add_zero, neg_neg]
  have hd_ne : (2 * d : ℝ) ≠ 0 := by positivity
  field_simp [hd_ne]

/-- **Lemma (a.5) — Unit-Sample Harmonic Mean Identity:**
    Purely algebraic identity: for constant unit samples `fun _ => 1`, `harmonicMean` equals `1`.
    In `cauchy_floquet_nonmagnetic_cw_nogo`, the physical non-magnetic assumption `μ ≡ 1` is
    passed explicitly into `hFaraday1` (it is not re-derived from continuum Maxwell PDEs here). -/
theorem harmonicMean_unit_permeability {N : ℕ} (hN : 0 < N) :
    harmonicMean (fun _ : Fin N => (1 : ℝ)) = 1 :=
  harmonicMean_const_one hN

/-- **Lemma (a.6) — Discrete Harmonic-vs-Arithmetic Mean Inequality:**
    For positive periodic samples `μ : Fin N → ℝ`, `harmonicMean μ ≤ arithMean μ`, with strict
    inequality whenever `μ` is non-constant (governing the `Ω d → ∞` constant-flux limit). -/
theorem harmonicMean_le_and_lt_arithMean {N : ℕ} (hN : 0 < N) {μ : Fin N → ℝ}
    (hμ : ∀ k, 0 < μ k) :
    harmonicMean μ ≤ arithMean μ ∧
    ((∃ j k : Fin N, μ j ≠ μ k) → harmonicMean μ < arithMean μ) :=
  ⟨harmonicMean_le_arithMean hN hμ, fun hnc => harmonicMean_lt_arithMean_of_nonconst hN hμ hnc⟩


/-! ## Part (b): Exact Blaschke Factorization & Cauchy–Blaschke Reflection Sum-Rule Upper Bound -/

/-- Upper-half-plane Blaschke factor `B_z(ω) = (ω - z) / (ω - conj z)` for a UHP zero `z`. -/
noncomputable def blaschkeFactor (z ω : ℂ) : ℂ :=
  (ω - z) / (ω - starRingEnd ℂ z)

/-- Every UHP Blaschke factor has exact unit modulus on the real frequency axis `ω ∈ ℝ`. -/
theorem blaschke_norm_eq_one_on_real {z : ℂ} (hz : 0 < z.im) (ω : ℝ) :
    ‖blaschkeFactor z (ω : ℂ)‖ = 1 := by
  unfold blaschkeFactor
  have hden_ne : ((ω : ℂ) - starRingEnd ℂ z) ≠ 0 := by
    intro h
    have him := congrArg Complex.im h
    simp only [Complex.sub_im, Complex.ofReal_im, Complex.conj_im, Complex.zero_im,
      zero_sub, neg_neg] at him
    linarith
  rw [norm_div]
  have hconj : starRingEnd ℂ ((ω : ℂ) - z) = (ω : ℂ) - starRingEnd ℂ z := by
    simp [map_sub, Complex.conj_ofReal]
  have hnorm_eq : ‖(ω : ℂ) - z‖ = ‖(ω : ℂ) - starRingEnd ℂ z‖ := by
    rw [← hconj, Complex.norm_conj]
  rw [hnorm_eq, div_self (norm_ne_zero_iff.mpr hden_ne)]

/-- Every UHP Blaschke factor is strictly contractive (`‖B_z(ω)‖ < 1`) in the UHP `Im ω > 0`. -/
theorem blaschke_norm_lt_one_uhp {z ω : ℂ} (hz : 0 < z.im) (hω : 0 < ω.im) :
    ‖blaschkeFactor z ω‖ < 1 := by
  unfold blaschkeFactor
  have hden_pos : 0 < Complex.normSq (ω - starRingEnd ℂ z) := by
    rw [Complex.normSq_apply]
    have him : (ω - starRingEnd ℂ z).im = ω.im + z.im := by
      simp [Complex.sub_im, Complex.conj_im, sub_neg_eq_add]
    rw [him]
    nlinarith
  have hden_norm_pos : 0 < ‖ω - starRingEnd ℂ z‖ := by
    rw [Complex.norm_def]
    exact Real.sqrt_pos.mpr hden_pos
  rw [norm_div, div_lt_one hden_norm_pos]
  rw [Complex.norm_def, Complex.norm_def]
  refine Real.sqrt_lt_sqrt (Complex.normSq_nonneg _) ?_
  simp only [Complex.normSq_apply, Complex.sub_re, Complex.sub_im, Complex.conj_re, Complex.conj_im]
  nlinarith

/-- Exact low-frequency logarithmic derivative of a UHP Blaschke factor:
    `Im((conj z)⁻¹ - z⁻¹) = 2 * Im(z) / |z|² > 0`. -/
theorem blaschke_log_deriv_im_pos {z : ℂ} (hz : 0 < z.im) :
    ((starRingEnd ℂ z)⁻¹ - z⁻¹).im = 2 * z.im / Complex.normSq z ∧
    0 < 2 * z.im / Complex.normSq z := by
  have hns_pos : 0 < Complex.normSq z := by
    rw [Complex.normSq_apply]
    nlinarith
  have hns_conj : Complex.normSq (starRingEnd ℂ z) = Complex.normSq z := Complex.normSq_conj z
  constructor
  · simp only [Complex.sub_im, Complex.inv_im, Complex.conj_im, hns_conj]
    ring
  · exact div_pos (by linarith) hns_pos

/-- Exact wavelength-domain Blaschke penalty identity:
    `(π / d) * |Im(2π / z)| = (2π² / d) * (Im z / |z|²) > 0`. -/
theorem blaschke_wavelength_penalty_eq {d : ℝ} (hd : 0 < d) {z : ℂ} (hz : 0 < z.im) :
    (Real.pi / d) * |((2 * Real.pi : ℂ) / z).im| =
      (2 * Real.pi ^ 2 / d) * (z.im / Complex.normSq z) ∧
    0 < (Real.pi / d) * |((2 * Real.pi : ℂ) / z).im| := by
  have hns_pos : 0 < Complex.normSq z := by
    rw [Complex.normSq_apply]
    nlinarith
  have hpi_pos : 0 < Real.pi := Real.pi_pos
  have him : ((2 * Real.pi : ℂ) / z).im = -(2 * Real.pi * z.im / Complex.normSq z) := by
    rw [div_eq_mul_inv]
    simp only [Complex.mul_im, Complex.mul_re, Complex.ofReal_re, Complex.ofReal_im,
      Complex.inv_im, Complex.inv_re]
    norm_num
    ring
  have hpos_val : 0 < 2 * Real.pi * z.im / Complex.normSq z :=
    div_pos (mul_pos (mul_pos two_pos hpi_pos) hz) hns_pos
  have habs : |((2 * Real.pi : ℂ) / z).im| = 2 * Real.pi * z.im / Complex.normSq z := by
    rw [him, abs_neg, abs_of_pos hpos_val]
  rw [habs]
  constructor
  · ring
  · exact mul_pos (div_pos hpi_pos hd) hpos_val

/-- **Theorem (b) — Exact Cauchy–Blaschke Reflection Sum-Rule Upper Bound:**
    For any UHP-holomorphic Floquet reflection `S₀₀` satisfying the Cauchy–Blaschke sum-rule
    identity `I₀^full = 2π² μ_eff - (π / d) ∑_{z ∈ zeros} |Im(2π / z)|` with all zeros
    in the UHP (`Im z > 0`), the full-spectrum CW carrier Rozanov integral obeys
    `I₀^full ≤ 2π² μ_eff`. -/
theorem cauchy_blaschke_upper_bound {d μ_eff I_full : ℝ} (hd : 0 < d)
    (zeros : List ℂ) (_hzeros : ∀ z ∈ zeros, 0 < z.im)
    (hCauchy : I_full =
      2 * Real.pi ^ 2 * μ_eff -
        (Real.pi / d) * (zeros.map (fun z => |((2 * Real.pi : ℂ) / z).im|)).sum) :
    I_full ≤ 2 * Real.pi ^ 2 * μ_eff := by
  have hsum_nonneg : 0 ≤ (zeros.map (fun z => |((2 * Real.pi : ℂ) / z).im|)).sum :=
    List.sum_nonneg (fun x hx => by
      rcases List.mem_map.mp hx with ⟨z, _, rfl⟩
      exact abs_nonneg _)
  have hpen_nonneg :
      0 ≤ (Real.pi / d) * (zeros.map (fun z => |((2 * Real.pi : ℂ) / z).im|)).sum :=
    mul_nonneg (le_of_lt (div_pos Real.pi_pos hd)) hsum_nonneg
  linarith

/-- **Minimum-Phase Equality Criterion:**
    The Cauchy–Blaschke bound `I₀^full = 2π² μ_eff` is attained if and only if `S₀₀` is
    minimum-phase (`zeros = []`, zero UHP reflection zeros). -/
theorem cauchy_blaschke_eq_iff_min_phase {d μ_eff I_full : ℝ} (hd : 0 < d)
    (zeros : List ℂ) (hzeros : ∀ z ∈ zeros, 0 < z.im)
    (hCauchy : I_full =
      2 * Real.pi ^ 2 * μ_eff -
        (Real.pi / d) * (zeros.map (fun z => |((2 * Real.pi : ℂ) / z).im|)).sum) :
    I_full = 2 * Real.pi ^ 2 * μ_eff ↔ zeros = [] := by
  constructor
  · intro heq
    cases zeros with
    | nil => rfl
    | cons z zs =>
        exfalso
        have hz : 0 < z.im := hzeros z List.mem_cons_self
        have hhead_pos : 0 < (Real.pi / d) * |((2 * Real.pi : ℂ) / z).im| :=
          (blaschke_wavelength_penalty_eq hd hz).2
        have htail_nonneg : 0 ≤ (zs.map (fun w => |((2 * Real.pi : ℂ) / w).im|)).sum :=
          List.sum_nonneg (fun x hx => by
            rcases List.mem_map.mp hx with ⟨w, _, rfl⟩
            exact abs_nonneg _)
        have htail_pen :
            0 ≤ (Real.pi / d) * (zs.map (fun w => |((2 * Real.pi : ℂ) / w).im|)).sum :=
          mul_nonneg (le_of_lt (div_pos Real.pi_pos hd)) htail_nonneg
        simp only [List.map_cons, List.sum_cons, mul_add] at hCauchy
        linarith
  · intro hnil
    subst hnil
    simp [hCauchy]


/-! ## Part (c): Exact CW Hierarchy `I_tot ≤ I₀ ≤ 2π²` via `MeasureTheory.setIntegral` -/

/-- Carrier reflection magnitude is always bounded above by total all-sideband reflection
    `R_tot = √(∑_n ‖S_n‖²)`. -/
theorem carrier_norm_le_total_refl {H : ℕ} (S : Fin H → ℂ) (n₀ : Fin H) :
    ‖S n₀‖ ≤ Real.sqrt (∑ n : Fin H, ‖S n‖ ^ 2) := by
  have hsq : ‖S n₀‖ ^ 2 ≤ ∑ n : Fin H, ‖S n‖ ^ 2 :=
    Finset.single_le_sum (fun n _ => sq_nonneg ‖S n‖) (Finset.mem_univ n₀)
  calc ‖S n₀‖ = Real.sqrt (‖S n₀‖ ^ 2) := (Real.sqrt_sq (norm_nonneg _)).symm
    _ ≤ Real.sqrt (∑ n : Fin H, ‖S n‖ ^ 2) := Real.sqrt_le_sqrt hsq

/-- **Theorem (c.1) — Finite-Band CW Rozanov Hierarchy (`I_tot(B) ≤ I₀(B) ≤ I₀^full ≤ 2π² μ_eff`):**
    Whenever `0 < ‖S₀₀(λ)‖ ≤ 1` across `(0, ∞)` (no out-of-band parametric gain) and
    `‖S₀₀(λ)‖ ≤ R_tot(λ)` on a measurable band `B ⊆ (0, ∞)`, every finite-band CW total
    all-sideband and carrier Rozanov integral obeys `I_tot(B) ≤ I₀(B) ≤ 2π² μ_eff`. -/
theorem cw_finite_band_hierarchy {d μ_eff : ℝ} (hd : 0 < d)
    (B : Set ℝ) (hB_meas : MeasurableSet B) (hB_sub : B ⊆ Set.Ioi (0 : ℝ))
    (S₀₀ : ℝ → ℂ) (R_tot : ℝ → ℝ)
    (hpassive : ∀ lam ∈ Set.Ioi (0 : ℝ), 0 < ‖S₀₀ lam‖ ∧ ‖S₀₀ lam‖ ≤ 1)
    (hsideband : ∀ lam ∈ B, ‖S₀₀ lam‖ ≤ R_tot lam)
    (hInt_tot : IntegrableOn (fun lam => Real.log (1 / R_tot lam)) B volume)
    (hInt_car : IntegrableOn (fun lam => Real.log (1 / ‖S₀₀ lam‖)) (Set.Ioi (0 : ℝ)) volume)
    (hFull_le :
      (1 / d) * ∫ lam in Set.Ioi (0 : ℝ), Real.log (1 / ‖S₀₀ lam‖) ≤ 2 * Real.pi ^ 2 * μ_eff) :
    (1 / d) * ∫ lam in B, Real.log (1 / R_tot lam) ≤
      (1 / d) * ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) ∧
    (1 / d) * ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) ≤ 2 * Real.pi ^ 2 * μ_eff := by
  have hd_nonneg : 0 ≤ 1 / d := le_of_lt (one_div_pos.mpr hd)
  have hInt_car_B : IntegrableOn (fun lam => Real.log (1 / ‖S₀₀ lam‖)) B volume :=
    hInt_car.mono_set hB_sub
  have h_tot_le_car :
      ∫ lam in B, Real.log (1 / R_tot lam) ≤ ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) :=
    setIntegral_mono_on hInt_tot hInt_car_B hB_meas fun lam hlam =>
      carrier_log_refl_ge_total_log_refl (hpassive lam (hB_sub hlam)).1 (hsideband lam hlam)
  have hnonneg_full :
      ∀ᵐ lam ∂(volume.restrict (Set.Ioi (0 : ℝ))), 0 ≤ Real.log (1 / ‖S₀₀ lam‖) := by
    refine (ae_restrict_iff' measurableSet_Ioi).mpr (Filter.Eventually.of_forall fun lam hlam => ?_)
    have ⟨hpos, hle1⟩ := hpassive lam hlam
    have hge1 : (1 : ℝ) ≤ 1 / ‖S₀₀ lam‖ := (one_le_div hpos).mpr hle1
    exact Real.log_nonneg hge1
  have h_band_le_full :
      ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) ≤
        ∫ lam in Set.Ioi (0 : ℝ), Real.log (1 / ‖S₀₀ lam‖) :=
    setIntegral_mono_set hInt_car hnonneg_full (Filter.Eventually.of_forall hB_sub)
  constructor
  · exact mul_le_mul_of_nonneg_left h_tot_le_car hd_nonneg
  · exact le_trans (mul_le_mul_of_nonneg_left h_band_le_full hd_nonneg) hFull_le

/-- **Theorem (c.2) — Syntactically Wired End-to-End Cauchy–Floquet Non-Magnetic CW No-Go Theorem:**
    Syntactically composes Parts **(a) → (b) → (c)** without disconnection:
    - **Part (a):** Discrete DC Faraday + PEC (`dc_faraday_pec_forces_zero_E`) forces `E₀ ≡ 0`,
      Floquet stability (`floquet_stability_decouples_harmonics`) forces `E_⊥ = 0` (exact for
      non-magnetic `μ ≡ 1` at ALL finite `Ω`), and first-order `O(ω₀)` Faraday telescoping
      (`low_freq_faraday_pec_S00_deriv` with `μ_eff = 1`) proves `S₀₀(0) = -1`,
      `S₀₀'(0) = -2 i d`, and `-Im(S₀₀'(0)) / (2 d) = 1`.
    - **Part (b):** Feeds `-Im(S₀₀'(0)) / (2 d) = 1` directly into the Cauchy–Blaschke sum-rule
      premise `hCauchy` (`cauchy_blaschke_upper_bound`) to obtain `I₀^full ≤ 2π²`.
    - **Part (c):** Under the explicit **no-out-of-band-gain hypothesis**
      `hNoGain : ∀ lam > 0, 0 < ‖S₀₀ lam‖ ∧ ‖S₀₀ lam‖ ≤ 1` (independent of `ε(x,t) > 0, σ ≥ 0,
      ρ(M) < 1`), Lebesgue `setIntegral` monotonicity (`cw_finite_band_hierarchy`) yields
      `I_tot(B) ≤ I₀(B) ≤ 2π²` on every measurable band `B ⊆ (0, ∞)`. -/
theorem cauchy_floquet_nonmagnetic_cw_nogo
    {V : Type*} [AddCommGroup V] [Module ℂ V]
    {nx : ℕ} (hnx : 0 < nx) {d : ℝ} (hd : 0 < d)
    -- Part (a): discrete DC & first-order Faraday + PEC + Floquet-stability decoupling (μ ≡ 1)
    (A_perp : V →ₗ[ℂ] V) (C_coup : (Fin (nx + 1) → ℂ) →ₗ[ℂ] V)
    (hStable : Function.Injective A_perp)
    (E₀ H₀ E₀_d : Fin (nx + 1) → ℂ) (E_perp : V)
    (S₀₀_0 S₀₀_d0 : ℂ)
    (hFaraday0 : ∀ j : Fin nx, E₀ j.succ - E₀ j.castSucc = 0)
    (hPEC0 : E₀ (Fin.last nx) = 0)
    (hSysPerp : A_perp E_perp + C_coup E₀ = 0)
    (hRadE : (1 : ℂ) + S₀₀_0 = E₀ 0)
    (hRadH : (1 : ℂ) - S₀₀_0 = H₀ 0)
    (hAmpere0 : ∀ j : Fin nx, H₀ j.succ - H₀ j.castSucc = 0)
    (hFaraday1 : ∀ j : Fin nx,
      E₀_d j.succ - E₀_d j.castSucc =
        Complex.I * ((d / (nx : ℝ) : ℝ) : ℂ) * ((1 : ℝ) : ℂ) * H₀ j.castSucc)
    (hPEC1 : E₀_d (Fin.last nx) = 0)
    (hRadEd : S₀₀_d0 = E₀_d 0)
    -- Parts (b)–(c): scattering spectrum, passive no-gain hypothesis, and Cauchy–Blaschke premise
    (B : Set ℝ) (hB_meas : MeasurableSet B) (hB_sub : B ⊆ Set.Ioi (0 : ℝ))
    (S₀₀ : ℝ → ℂ) (R_tot : ℝ → ℝ)
    (zeros : List ℂ) (hzeros : ∀ z ∈ zeros, 0 < z.im)
    (hNoGain : ∀ lam ∈ Set.Ioi (0 : ℝ), 0 < ‖S₀₀ lam‖ ∧ ‖S₀₀ lam‖ ≤ 1)
    (hsideband : ∀ lam ∈ B, ‖S₀₀ lam‖ ≤ R_tot lam)
    (hInt_tot : IntegrableOn (fun lam => Real.log (1 / R_tot lam)) B volume)
    (hInt_car : IntegrableOn (fun lam => Real.log (1 / ‖S₀₀ lam‖)) (Set.Ioi (0 : ℝ)) volume)
    (hCauchy :
      (1 / d) * ∫ lam in Set.Ioi (0 : ℝ), Real.log (1 / ‖S₀₀ lam‖) =
        2 * Real.pi ^ 2 * (-(S₀₀_d0.im) / (2 * d)) -
          (Real.pi / d) * (zeros.map (fun z => |((2 * Real.pi : ℂ) / z).im|)).sum) :
    E_perp = 0 ∧
    S₀₀_0 = -1 ∧
    -(S₀₀_d0.im) / (2 * d) = 1 ∧
    (1 / d) * ∫ lam in B, Real.log (1 / R_tot lam) ≤
      (1 / d) * ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) ∧
    (1 / d) * ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) ≤ 2 * Real.pi ^ 2 := by
  -- Stage (a): DC Faraday + PEC -> E₀ ≡ 0 -> Floquet decoupling E_⊥ = 0 -> μ_eff = 1
  have hE0_fun : E₀ = 0 := funext (dc_faraday_pec_forces_zero_E E₀ hFaraday0 hPEC0)
  have hEperp : E_perp = 0 :=
    floquet_stability_decouples_harmonics A_perp C_coup hStable hSysPerp hE0_fun
  have hLowFreq := low_freq_faraday_pec_S00_deriv hnx hd S₀₀_0 S₀₀_d0 E₀ H₀ E₀_d
    hFaraday0 hPEC0 hRadE hRadH hAmpere0 hFaraday1 hPEC1 hRadEd
  have hS0 : S₀₀_0 = -1 := hLowFreq.1
  have hMuEq : -(S₀₀_d0.im) / (2 * d) = 1 := hLowFreq.2.2
  -- Stage (b): Feed Part (a)'s μ_eff = -(S₀₀_d0.im)/(2d) = 1 into Cauchy–Blaschke upper bound
  have hFull_le :
      (1 / d) * ∫ lam in Set.Ioi (0 : ℝ), Real.log (1 / ‖S₀₀ lam‖) ≤ 2 * Real.pi ^ 2 * 1 := by
    have hcb := cauchy_blaschke_upper_bound hd zeros hzeros hCauchy
    rwa [hMuEq] at hcb
  -- Stage (c): Feed Part (b) into Lebesgue setIntegral finite-band hierarchy
  have hhier := cw_finite_band_hierarchy hd B hB_meas hB_sub S₀₀ R_tot hNoGain hsideband
    hInt_tot hInt_car hFull_le
  have h2 := hhier.2
  exact ⟨hEperp, hS0, hMuEq, hhier.1, by rwa [mul_one] at h2⟩

/-- **Theorem (c.3) — Fast-Modulation Constant-Flux (`Ω d → ∞`) Modulated-Permeability Ceiling:**
    In the fast-modulation (`Ω d → ∞`) constant-flux homogenization limit where `B(t_k) = B₀`
    forces `μ_eff^∞ = harmonicMean μ` (wired through `low_freq_faraday_pec_S00_deriv`),
    passive CW scattering (`|S₀₀| ≤ 1`) satisfies
    `I_tot(B) ≤ I₀(B) ≤ 2π² μ_eff^∞ ≤ 2π² μ_bar`.
    (At finite `Ω`, `μ_eff(Ω)` interpolates between `arithMean μ` as `Ω d → 0` and
    `harmonicMean μ` as `Ω d → ∞`, so this theorem characterizes the `Ω d → ∞` limit.) -/
theorem cauchy_floquet_modulated_mu_nogo {N nx : ℕ} (hN : 0 < N) (hnx : 0 < nx)
    {d : ℝ} (hd : 0 < d)
    (μ : Fin N → ℝ) (hμ : ∀ k, 0 < μ k)
    (S₀₀_0 S₀₀_d0 : ℂ) (E₀ H₀ E₀_d : Fin (nx + 1) → ℂ)
    (hFaraday0 : ∀ j : Fin nx, E₀ j.succ - E₀ j.castSucc = 0)
    (hPEC0 : E₀ (Fin.last nx) = 0)
    (hRadE : (1 : ℂ) + S₀₀_0 = E₀ 0)
    (hRadH : (1 : ℂ) - S₀₀_0 = H₀ 0)
    (hAmpere0 : ∀ j : Fin nx, H₀ j.succ - H₀ j.castSucc = 0)
    (hFaraday1 : ∀ j : Fin nx,
      E₀_d j.succ - E₀_d j.castSucc =
        Complex.I * ((d / (nx : ℝ) : ℝ) : ℂ) * (harmonicMean μ : ℂ) * H₀ j.castSucc)
    (hPEC1 : E₀_d (Fin.last nx) = 0)
    (hRadEd : S₀₀_d0 = E₀_d 0)
    (B : Set ℝ) (hB_meas : MeasurableSet B) (hB_sub : B ⊆ Set.Ioi (0 : ℝ))
    (S₀₀ : ℝ → ℂ) (R_tot : ℝ → ℝ)
    (zeros : List ℂ) (hzeros : ∀ z ∈ zeros, 0 < z.im)
    (hNoGain : ∀ lam ∈ Set.Ioi (0 : ℝ), 0 < ‖S₀₀ lam‖ ∧ ‖S₀₀ lam‖ ≤ 1)
    (hsideband : ∀ lam ∈ B, ‖S₀₀ lam‖ ≤ R_tot lam)
    (hInt_tot : IntegrableOn (fun lam => Real.log (1 / R_tot lam)) B volume)
    (hInt_car : IntegrableOn (fun lam => Real.log (1 / ‖S₀₀ lam‖)) (Set.Ioi (0 : ℝ)) volume)
    (hCauchy :
      (1 / d) * ∫ lam in Set.Ioi (0 : ℝ), Real.log (1 / ‖S₀₀ lam‖) =
        2 * Real.pi ^ 2 * (-(S₀₀_d0.im) / (2 * d)) -
          (Real.pi / d) * (zeros.map (fun z => |((2 * Real.pi : ℂ) / z).im|)).sum) :
    -(S₀₀_d0.im) / (2 * d) = harmonicMean μ ∧
    (1 / d) * ∫ lam in B, Real.log (1 / R_tot lam) ≤
      (1 / d) * ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) ∧
    (1 / d) * ∫ lam in B, Real.log (1 / ‖S₀₀ lam‖) ≤ 2 * Real.pi ^ 2 * harmonicMean μ ∧
    2 * Real.pi ^ 2 * harmonicMean μ ≤ 2 * Real.pi ^ 2 * arithMean μ := by
  have hLowFreq := low_freq_faraday_pec_S00_deriv hnx hd S₀₀_0 S₀₀_d0 E₀ H₀ E₀_d
    hFaraday0 hPEC0 hRadE hRadH hAmpere0 hFaraday1 hPEC1 hRadEd
  have hMuEq : -(S₀₀_d0.im) / (2 * d) = harmonicMean μ := hLowFreq.2.2
  have hFull_le :
      (1 / d) * ∫ lam in Set.Ioi (0 : ℝ), Real.log (1 / ‖S₀₀ lam‖) ≤
        2 * Real.pi ^ 2 * harmonicMean μ := by
    have hcb := cauchy_blaschke_upper_bound hd zeros hzeros hCauchy
    rwa [hMuEq] at hcb
  have hhier := cw_finite_band_hierarchy hd B hB_meas hB_sub S₀₀ R_tot hNoGain hsideband
    hInt_tot hInt_car hFull_le
  have hmu_le : harmonicMean μ ≤ arithMean μ := harmonicMean_le_arithMean hN hμ
  have h2pi2 : 0 ≤ 2 * Real.pi ^ 2 := by positivity
  exact ⟨hMuEq, hhier.1, hhier.2, mul_le_mul_of_nonneg_left hmu_le h2pi2⟩


/-! ## Part (d): Exact Separation Corollary for CW Bode–Fano Reactance Modulation -/

/-- **Corollary (d.1) — CW Bode–Fano Reactance Modulation Strictly Enlarges the Ceiling:**
    For any load `R_L > 0` and any non-constant positive periodic capacitance `C : Fin N → ℝ`,
    `C_eff⁻¹ = ⟨C(t)⁻¹⟩ > C_bar⁻¹` strictly, so the Floquet Bode–Fano ceiling
    `B_Floquet = π / (R_L * C_eff)` strictly exceeds `B_static = π / (R_L * C_bar)`
    with enhancement factor `η_BF = B_Floquet / B_static = C_bar / C_eff > 1`. -/
theorem bode_fano_reactance_enlarges_ceiling {N : ℕ} (hN : 0 < N) {R_L : ℝ} (hR : 0 < R_L)
    {C : Fin N → ℝ} (hC : ∀ k, 0 < C k) (hnc : ∃ j k : Fin N, C j ≠ C k) :
    let C_eff := harmonicMean C
    let C_bar := arithMean C
    let B_static := Real.pi / (R_L * C_bar)
    let B_Floquet := Real.pi / (R_L * C_eff)
    C_bar⁻¹ < C_eff⁻¹ ∧
    B_static < B_Floquet ∧
    1 < B_Floquet / B_static ∧
    B_Floquet / B_static = C_bar / C_eff := by
  dsimp only
  have hCe_pos : 0 < harmonicMean C := harmonicMean_pos hN hC
  have hCb_pos : 0 < arithMean C := arithMean_pos hN hC
  have hlt : harmonicMean C < arithMean C := harmonicMean_lt_arithMean_of_nonconst hN hC hnc
  have hinv_lt : (arithMean C)⁻¹ < (harmonicMean C)⁻¹ :=
    inv_strictAnti₀ hCe_pos hlt
  have hBstat_pos : 0 < Real.pi / (R_L * arithMean C) :=
    div_pos Real.pi_pos (mul_pos hR hCb_pos)
  have hB_lt : Real.pi / (R_L * arithMean C) < Real.pi / (R_L * harmonicMean C) := by
    have hmul : R_L * harmonicMean C < R_L * arithMean C := mul_lt_mul_of_pos_left hlt hR
    exact div_lt_div_of_pos_left Real.pi_pos (mul_pos hR hCe_pos) hmul
  have hratio_gt : 1 < (Real.pi / (R_L * harmonicMean C)) / (Real.pi / (R_L * arithMean C)) :=
    (one_lt_div hBstat_pos).mpr hB_lt
  have hratio_eq :
      (Real.pi / (R_L * harmonicMean C)) / (Real.pi / (R_L * arithMean C)) =
        arithMean C / harmonicMean C := by
    have hpi : Real.pi ≠ 0 := ne_of_gt Real.pi_pos
    have hRne : R_L ≠ 0 := ne_of_gt hR
    have hCe_ne : harmonicMean C ≠ 0 := ne_of_gt hCe_pos
    have hCb_ne : arithMean C ≠ 0 := ne_of_gt hCb_pos
    field_simp [hpi, hRne, hCe_ne, hCb_ne]
  exact ⟨hinv_lt, hB_lt, hratio_gt, hratio_eq⟩

/-- **Corollary (d.2) — Passivity & Unconditional Floquet Stability of `R_L ∥ C(t)`:**
    For any period `T > 0`, conductance `G_L > 0`, and positive periodic `C : Fin N → ℝ`,
    the exact 1-period scalar monodromy `ρ_M = exp(-T * (G_L + 1) / C_eff)` satisfies
    `0 < ρ_M < 1` unconditionally (zero parametric lasing for ANY modulation depth!),
    and when `C` is non-constant, `ρ_M` is strictly more contractive than the static circuit
    `ρ_static = exp(-T * (G_L + 1) / C_bar)`. -/
theorem bode_fano_unconditional_floquet_stability {N : ℕ} (hN : 0 < N)
    {T G_L : ℝ} (hT : 0 < T) (hG : 0 < G_L)
    {C : Fin N → ℝ} (hC : ∀ k, 0 < C k) :
    let ρ_M := Real.exp (-T * (G_L + 1) / harmonicMean C)
    let ρ_stat := Real.exp (-T * (G_L + 1) / arithMean C)
    0 < ρ_M ∧ ρ_M < 1 ∧
    ((∃ j k : Fin N, C j ≠ C k) → ρ_M < ρ_stat) := by
  dsimp only
  have hCe_pos : 0 < harmonicMean C := harmonicMean_pos hN hC
  have hCb_pos : 0 < arithMean C := arithMean_pos hN hC
  have hnum_pos : 0 < T * (G_L + 1) := mul_pos hT (by linarith)
  have harg_neg : -T * (G_L + 1) / harmonicMean C < 0 := by
    have : -(T * (G_L + 1)) / harmonicMean C < 0 :=
      div_neg_of_neg_of_pos (neg_neg_of_pos hnum_pos) hCe_pos
    simpa [neg_mul] using this
  refine ⟨Real.exp_pos _, Real.exp_lt_one_iff.mpr harg_neg, fun hnc => ?_⟩
  have hlt : harmonicMean C < arithMean C := harmonicMean_lt_arithMean_of_nonconst hN hC hnc
  apply Real.exp_lt_exp.mpr
  have hdiv : T * (G_L + 1) / arithMean C < T * (G_L + 1) / harmonicMean C :=
    div_lt_div_of_pos_left hnum_pos hCe_pos hlt
  have hneg : -(T * (G_L + 1) / harmonicMean C) < -(T * (G_L + 1) / arithMean C) :=
    neg_lt_neg hdiv
  simpa [neg_div, neg_mul] using hneg

/-- **Corollary (d.3) — Exact Shlivinski–Hadad Sinusoidal Enhancement (`1 / √(1 - M²) > 1`):**
    For sinusoidal modulation `C(t) = C_bar (1 + M cos(Ω t))` with `0 < |M| < 1`,
    the continuous harmonic-mean enhancement `1 / √(1 - M²)` strictly exceeds `1`. -/
theorem shlivinski_hadad_sinusoid_gt_one {M : ℝ} (hM0 : 0 < |M|) (hM1 : |M| < 1) :
    1 < 1 / Real.sqrt (1 - M ^ 2) := by
  have hMsq_pos : 0 < M ^ 2 := by
    have hne : M ≠ 0 := abs_pos.mp hM0
    exact sq_pos_of_ne_zero hne
  have hMsq_lt : M ^ 2 < 1 := by
    have : |M| ^ 2 < 1 ^ 2 := by nlinarith [abs_nonneg M]
    simpa [sq_abs] using this
  have h1m_pos : 0 < 1 - M ^ 2 := by linarith
  have hsqrt_pos : 0 < Real.sqrt (1 - M ^ 2) := Real.sqrt_pos.mpr h1m_pos
  have hsqrt_lt : Real.sqrt (1 - M ^ 2) < 1 := by
    have : Real.sqrt (1 - M ^ 2) < Real.sqrt 1 := Real.sqrt_lt_sqrt (le_of_lt h1m_pos) (by linarith)
    simpa using this
  exact (one_lt_div hsqrt_pos).mpr hsqrt_lt

/-- **Corollary (d.4) — Exact Fast-Modulation Rozanov vs Bode–Fano Duality & Separation:**
    For the identical non-constant positive periodic modulation waveform `f : Fin N → ℝ`:
    - In the fast-modulation constant-flux (`Ω d → ∞`) homogenization limit, modulating
      permeability `μ(t) = f(t)` contracts the CW Rozanov ceiling below the quasistatic
      (`Ω d → 0`) value `2π² μ_bar`: `η_Roz^∞ := harmonicMean f / arithMean f < 1`.
    - Modulating capacitance `C(t) = f(t)` in a Bode–Fano `R_L ∥ C(t)` load strictly enlarges
      the CW ceiling: `η_BF := arithMean f / harmonicMean f > 1`.
    - The two asymptotic ceiling ratios are exact reciprocals: `η_Roz^∞ * η_BF = 1`. -/
theorem rozanov_vs_bode_fano_separation {N : ℕ} (hN : 0 < N)
    {f : Fin N → ℝ} (hf : ∀ k, 0 < f k) (hnc : ∃ j k : Fin N, f j ≠ f k) :
    let η_Roz := harmonicMean f / arithMean f
    let η_BF := arithMean f / harmonicMean f
    η_Roz < 1 ∧ 1 < η_BF ∧ η_Roz * η_BF = 1 := by
  dsimp only
  have hH_pos : 0 < harmonicMean f := harmonicMean_pos hN hf
  have hA_pos : 0 < arithMean f := arithMean_pos hN hf
  have hlt : harmonicMean f < arithMean f := harmonicMean_lt_arithMean_of_nonconst hN hf hnc
  refine ⟨(div_lt_one hA_pos).mpr hlt, (one_lt_div hH_pos).mpr hlt, ?_⟩
  have hH_ne : harmonicMean f ≠ 0 := ne_of_gt hH_pos
  have hA_ne : arithMean f ≠ 0 := ne_of_gt hA_pos
  field_simp [hH_ne, hA_ne]

end EMFloquetCert
