import Mathlib.LinearAlgebra.Matrix.PosDef
import Mathlib.Analysis.SpecialFunctions.Pow.Real
import Mathlib.Topology.Algebra.Order.LiminfLimsup
import EMBounds.GershgorinCert

/-!
# Discrete Lyapunov–Floquet Stability & Rigorous Perturbation Margin Certification

Machine-checked Lyapunov–Floquet stability theorems for Campaign 19 (`EMFloquetCert`):
1. `lyapunov_one_step_contraction` & `lyapunov_contraction_pow`:
   If `P.PosDef` and `(ρ^2 • P - Mᵀ * P * M).PosSemidef` (`ρ ≥ 0`), then every discrete
   Floquet trajectory `x (k + 1) = M *ᵥ x k` satisfies `‖x k‖_P ≤ ρ^k * ‖x 0‖_P`.
2. `lyapunov_tendsto_zero`: For `0 ≤ ρ < 1`, `‖x k‖_P → 0` as `k → ∞` (zero lasing!).
3. `lyapunov_real_eig_le_rho`: Every real eigenvalue `μ` of `M` satisfies `|μ| ≤ ρ < 1`.
4. `lyapunov_perturbation_sound`: Rigorous Weyl / rational-rounding perturbation margin!
   Given rationalized `M_hat`, `P` with `α • I ⪯ P ⪯ β • I` (`0 < α ≤ β`), and
   `ρ_hat^2 • P - M_hatᵀ * P * M_hat ⪰ 0`, proves that for EVERY `M_true` whose
   operator-2-norm rounding error satisfies `∀ v, ‖(M_true - M_hat) v‖₂ ≤ δ * ‖v‖₂`,
     `‖M_true *ᵥ x‖_P ≤ (ρ_hat + δ * √(β / α)) * ‖x‖_P`!
5. `checkLyapunovCongruenceInt` & `lyapunov_contraction_of_checkInt`:
   Pure integer Rump–Gershgorin `decide` certificate checker certifying `P ≻ 0` and
   `(rhoNum / rhoDen)^2 • P - (M_int / sM)ᵀ * P * (M_int / sM) ≻ 0` directly in Lean 4!

Zero `sorry`, zero custom `axiom`, zero `native_decide`.
-/

namespace EMFloquetCert

open Matrix BigOperators Filter Topology EMBounds

/-- Weighted P-norm `‖x‖_P = √(xᵀ P x)`. -/
noncomputable def pNorm {n : ℕ} (P : Matrix (Fin n) (Fin n) ℝ) (x : Fin n → ℝ) : ℝ :=
  Real.sqrt (dotProduct x (P *ᵥ x))

/-- Euclidean 2-norm `‖x‖₂ = √(xᵀ x)`. -/
noncomputable def l2Norm {n : ℕ} (x : Fin n → ℝ) : ℝ :=
  Real.sqrt (dotProduct x x)

lemma dotProduct_self_nonneg {n : ℕ} (x : Fin n → ℝ) : 0 ≤ dotProduct x x :=
  Finset.sum_nonneg fun i _ => mul_self_nonneg (x i)

lemma pNorm_nonneg {n : ℕ} (P : Matrix (Fin n) (Fin n) ℝ) (x : Fin n → ℝ) :
    0 ≤ pNorm P x :=
  Real.sqrt_nonneg _

lemma quadForm_mulVec_eq {n : ℕ} (M P : Matrix (Fin n) (Fin n) ℝ) (x : Fin n → ℝ) :
    dotProduct (M *ᵥ x) (P *ᵥ (M *ᵥ x)) = dotProduct x ((Mᵀ * P * M) *ᵥ x) := by
  symm
  rw [Matrix.mul_assoc, ← Matrix.mulVec_mulVec, ← Matrix.mulVec_mulVec,
    Matrix.dotProduct_mulVec, Matrix.vecMul_transpose]

/-- Theorem 1 (One-Step Discrete Lyapunov Contraction):
    If `0 ≤ ρ` and `(ρ^2 • P - Mᵀ * P * M).PosSemidef`, then `‖M x‖_P ≤ ρ * ‖x‖_P`. -/
theorem lyapunov_one_step_contraction {n : ℕ}
    (M P : Matrix (Fin n) (Fin n) ℝ) (rho : ℝ)
    (hrho : 0 ≤ rho)
    (hP : P.PosSemidef)
    (hLyap : (rho ^ 2 • P - Mᵀ * P * M).PosSemidef) (x : Fin n → ℝ) :
    pNorm P (M *ᵥ x) ≤ rho * pNorm P x := by
  have hq : 0 ≤ dotProduct x ((rho ^ 2 • P - Mᵀ * P * M) *ᵥ x) := by
    simpa using hLyap.dotProduct_mulVec_nonneg x
  rw [Matrix.sub_mulVec, Matrix.smul_mulVec, dotProduct_sub, dotProduct_smul, smul_eq_mul,
    ← quadForm_mulVec_eq] at hq
  have hle : dotProduct (M *ᵥ x) (P *ᵥ (M *ᵥ x)) ≤ rho ^ 2 * dotProduct x (P *ᵥ x) := by
    linarith
  have hPx : 0 ≤ dotProduct x (P *ᵥ x) := by simpa using hP.dotProduct_mulVec_nonneg x
  unfold pNorm
  calc
    Real.sqrt (dotProduct (M *ᵥ x) (P *ᵥ (M *ᵥ x)))
        ≤ Real.sqrt (rho ^ 2 * dotProduct x (P *ᵥ x)) := Real.sqrt_le_sqrt hle
    _ = Real.sqrt (rho ^ 2) * Real.sqrt (dotProduct x (P *ᵥ x)) :=
        Real.sqrt_mul (sq_nonneg rho) _
    _ = rho * Real.sqrt (dotProduct x (P *ᵥ x)) := by
        rw [Real.sqrt_sq hrho]

/-- Theorem 2 (Multi-Cycle Discrete Lyapunov–Floquet Contraction):
    Every orbit `x (k + 1) = M *ᵥ x k` satisfies `‖x k‖_P ≤ ρ^k * ‖x 0‖_P` for all `k : ℕ`. -/
theorem lyapunov_contraction_of_psd {n : ℕ}
    (M P : Matrix (Fin n) (Fin n) ℝ) (rho : ℝ)
    (hrho : 0 ≤ rho)
    (hP : P.PosSemidef)
    (hLyap : (rho ^ 2 • P - Mᵀ * P * M).PosSemidef)
    (x : ℕ → (Fin n → ℝ)) (horbit : ∀ k, x (k + 1) = M *ᵥ x k) :
    ∀ k : ℕ, pNorm P (x k) ≤ rho ^ k * pNorm P (x 0) := by
  intro k
  induction k with
  | zero => simp
  | succ m ih =>
      rw [horbit m]
      calc
        pNorm P (M *ᵥ x m) ≤ rho * pNorm P (x m) :=
          lyapunov_one_step_contraction M P rho hrho hP hLyap (x m)
        _ ≤ rho * (rho ^ m * pNorm P (x 0)) := mul_le_mul_of_nonneg_left ih hrho
        _ = rho ^ (m + 1) * pNorm P (x 0) := by ring

/-- Theorem 3 (Asymptotic Exponential Decay to Zero — Zero Parametric Lasing):
    For `0 ≤ ρ < 1`, `‖x k‖_P → 0` as `k → ∞`. -/
theorem lyapunov_tendsto_zero {n : ℕ}
    (M P : Matrix (Fin n) (Fin n) ℝ) (rho : ℝ)
    (hrho : 0 ≤ rho) (hrho_lt : rho < 1)
    (hP : P.PosSemidef)
    (hLyap : (rho ^ 2 • P - Mᵀ * P * M).PosSemidef)
    (x : ℕ → (Fin n → ℝ)) (horbit : ∀ k, x (k + 1) = M *ᵥ x k) :
    Tendsto (fun k => pNorm P (x k)) atTop (nhds 0) := by
  have h0 : Tendsto (fun k : ℕ => rho ^ k * pNorm P (x 0)) atTop (nhds (0 * pNorm P (x 0))) :=
    (tendsto_pow_atTop_nhds_zero_of_lt_one hrho hrho_lt).mul_const (pNorm P (x 0))
  rw [zero_mul] at h0
  exact tendsto_of_tendsto_of_tendsto_of_le_of_le tendsto_const_nhds h0
    (fun k => pNorm_nonneg P (x k))
    (fun k => lyapunov_contraction_of_psd M P rho hrho hP hLyap x horbit k)

/-- Theorem 4 (Real Eigenvalue Bound Corollary):
    Every real eigenvalue `μ` of `M` (with nonzero eigenvector `v`) satisfies `|μ| ≤ ρ`. -/
theorem lyapunov_real_eig_le_rho {n : ℕ}
    (M P : Matrix (Fin n) (Fin n) ℝ) (rho μ : ℝ)
    (hrho : 0 ≤ rho)
    (hP : P.PosDef)
    (hLyap : (rho ^ 2 • P - Mᵀ * P * M).PosSemidef)
    (v : Fin n → ℝ) (hv : v ≠ 0) (heig : M *ᵥ v = μ • v) :
    |μ| ≤ rho := by
  have hstep := lyapunov_one_step_contraction M P rho hrho hP.posSemidef hLyap v
  rw [heig] at hstep
  have hPv_pos : 0 < dotProduct v (P *ᵥ v) := by
    have h1 := (Matrix.posDef_iff_dotProduct_mulVec.mp hP).2 hv
    simpa [star_trivial] using h1
  have hp_pos : 0 < pNorm P v := Real.sqrt_pos.mpr hPv_pos
  have hscaled : pNorm P (μ • v) = |μ| * pNorm P v := by
    unfold pNorm
    have hdot : dotProduct (μ • v) (P *ᵥ (μ • v)) = μ ^ 2 * dotProduct v (P *ᵥ v) := by
      rw [Matrix.mulVec_smul, dotProduct_smul, smul_dotProduct, smul_eq_mul, smul_eq_mul]
      ring
    rw [hdot, Real.sqrt_mul (sq_nonneg μ), Real.sqrt_sq_eq_abs]
  rw [hscaled] at hstep
  exact le_of_mul_le_mul_right hstep hp_pos

/-- Cauchy–Schwarz inequality in the `P`-inner product for any symmetric `PosSemidef` matrix `P`. -/
lemma pNorm_triangle {n : ℕ} (P : Matrix (Fin n) (Fin n) ℝ) (hP : P.PosSemidef)
    (u v : Fin n → ℝ) :
    pNorm P (u + v) ≤ pNorm P u + pNorm P v := by
  have hsym : Pᵀ = P := by
    simpa [Matrix.IsHermitian, Matrix.conjTranspose_eq_transpose_of_trivial] using hP.isHermitian
  have hcross_eq : dotProduct u (P *ᵥ v) = dotProduct v (P *ᵥ u) := by
    rw [Matrix.dotProduct_mulVec, ← Matrix.mulVec_transpose, hsym, dotProduct_comm]
  have hu : 0 ≤ dotProduct u (P *ᵥ u) := by simpa using hP.dotProduct_mulVec_nonneg u
  have hv : 0 ≤ dotProduct v (P *ᵥ v) := by simpa using hP.dotProduct_mulVec_nonneg v
  -- Quadratic discriminant of `t ↦ (u + t • v)ᵀ P (u + t • v) ≥ 0` gives `(uᵀ P v)^2 ≤ (uᵀ P u)(vᵀ P v)`
  have hcs : dotProduct u (P *ᵥ v) ≤ Real.sqrt (dotProduct u (P *ᵥ u)) * Real.sqrt (dotProduct v (P *ᵥ v)) := by
    by_cases hv0 : dotProduct v (P *ᵥ v) = 0
    · -- If `vᵀ P v = 0`, then `∀ t, 0 ≤ uᵀ P u + 2 t (uᵀ P v)` forces `uᵀ P v = 0`
      have hlin : ∀ t : ℝ, 0 ≤ dotProduct u (P *ᵥ u) + 2 * t * dotProduct u (P *ᵥ v) := by
        intro t
        have hnn : 0 ≤ dotProduct (u + t • v) (P *ᵥ (u + t • v)) := by
          simpa using hP.dotProduct_mulVec_nonneg (u + t • v)
        rw [Matrix.mulVec_add, Matrix.mulVec_smul, add_dotProduct, dotProduct_add, dotProduct_add,
          dotProduct_smul, smul_dotProduct, smul_dotProduct, dotProduct_smul, smul_eq_mul,
          smul_eq_mul, smul_eq_mul, smul_eq_mul, hv0, mul_zero, mul_zero, add_zero, ← hcross_eq] at hnn
        linarith
      by_contra hgt
      push_neg at hgt
      rw [hv0, Real.sqrt_zero, mul_zero] at hgt
      have hcontra := hlin (-(dotProduct u (P *ᵥ u) + 1) / (2 * dotProduct u (P *ᵥ v)))
      have hne : 2 * dotProduct u (P *ᵥ v) ≠ 0 := by linarith
      have hsimp : 2 * (-(dotProduct u (P *ᵥ u) + 1) / (2 * dotProduct u (P *ᵥ v))) *
          dotProduct u (P *ᵥ v) = -(dotProduct u (P *ᵥ u) + 1) := by
        field_simp [hne]
      linarith
    · have hvpos : 0 < dotProduct v (P *ᵥ v) := lt_of_le_of_ne hv (Ne.symm hv0)
      let t := -dotProduct u (P *ᵥ v) / dotProduct v (P *ᵥ v)
      have hnn : 0 ≤ dotProduct (u + t • v) (P *ᵥ (u + t • v)) := by
        simpa using hP.dotProduct_mulVec_nonneg (u + t • v)
      rw [Matrix.mulVec_add, Matrix.mulVec_smul, add_dotProduct, dotProduct_add, dotProduct_add,
        dotProduct_smul, smul_dotProduct, smul_dotProduct, dotProduct_smul, smul_eq_mul,
        smul_eq_mul, smul_eq_mul, smul_eq_mul, hcross_eq] at hnn
      have hsq : (dotProduct u (P *ᵥ v)) ^ 2 ≤ dotProduct u (P *ᵥ u) * dotProduct v (P *ᵥ v) := by
        have hmul := mul_nonneg hnn (le_of_lt hvpos)
        have hne : dotProduct v (P *ᵥ v) ≠ 0 := ne_of_gt hvpos
        have hsimp :
            (dotProduct u (P *ᵥ u) + t * dotProduct v (P *ᵥ u) +
              (t * dotProduct v (P *ᵥ u) + t * (t * dotProduct v (P *ᵥ v)))) *
              dotProduct v (P *ᵥ v) =
            dotProduct u (P *ᵥ u) * dotProduct v (P *ᵥ v) - (dotProduct u (P *ᵥ v)) ^ 2 := by
          simp only [t, hcross_eq]
          field_simp [hne]
          ring
        linarith
      calc
        dotProduct u (P *ᵥ v) ≤ |dotProduct u (P *ᵥ v)| := le_abs_self _
        _ = Real.sqrt ((dotProduct u (P *ᵥ v)) ^ 2) := (Real.sqrt_sq_eq_abs _).symm
        _ ≤ Real.sqrt (dotProduct u (P *ᵥ u) * dotProduct v (P *ᵥ v)) := Real.sqrt_le_sqrt hsq
        _ = Real.sqrt (dotProduct u (P *ᵥ u)) * Real.sqrt (dotProduct v (P *ᵥ v)) :=
          Real.sqrt_mul hu _
  unfold pNorm
  have hrhs_nn : 0 ≤ Real.sqrt (dotProduct u (P *ᵥ u)) + Real.sqrt (dotProduct v (P *ᵥ v)) :=
    add_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)
  rw [← Real.sqrt_sq hrhs_nn]
  refine Real.sqrt_le_sqrt ?_
  have hexp :
      dotProduct (u + v) (P *ᵥ (u + v)) =
        dotProduct u (P *ᵥ u) + 2 * dotProduct u (P *ᵥ v) + dotProduct v (P *ᵥ v) := by
    rw [Matrix.mulVec_add, add_dotProduct, dotProduct_add, dotProduct_add, hcross_eq]
    ring
  rw [hexp]
  have hsq_rhs :
      (Real.sqrt (dotProduct u (P *ᵥ u)) + Real.sqrt (dotProduct v (P *ᵥ v))) ^ 2 =
        dotProduct u (P *ᵥ u) +
          2 * (Real.sqrt (dotProduct u (P *ᵥ u)) * Real.sqrt (dotProduct v (P *ᵥ v))) +
          dotProduct v (P *ᵥ v) := by
    ring_nf
    rw [Real.sq_sqrt hu, Real.sq_sqrt hv]
  linarith

/-- Theorem 5 (Rigorous Perturbation Margin Theorem for Rationalized Monodromy Matrices):
    Accounts for FP64-to-rational rounding `M_true = M_hat + ΔM` with `‖ΔM v‖₂ ≤ δ ‖v‖₂`.
    From `α I ⪯ P ⪯ β I` (`0 < α ≤ β`) and `ρ_hat² P - M_hatᵀ P M_hat ⪰ 0`, proves:
      `‖M_true x‖_P ≤ (ρ_hat + δ * √(β / α)) * ‖x‖_P` for ALL `x : Fin n → ℝ`! -/
theorem lyapunov_perturbation_sound {n : ℕ}
    (M_hat M_true P : Matrix (Fin n) (Fin n) ℝ) (rho_hat α β δ : ℝ)
    (hrho : 0 ≤ rho_hat) (hα : 0 < α) (hβ : 0 ≤ β) (hδ : 0 ≤ δ)
    (hP : P.PosSemidef)
    (hP_lo : (P - α • (1 : Matrix (Fin n) (Fin n) ℝ)).PosSemidef)
    (hP_hi : (β • (1 : Matrix (Fin n) (Fin n) ℝ) - P).PosSemidef)
    (hLyap : (rho_hat ^ 2 • P - M_hatᵀ * P * M_hat).PosSemidef)
    (hDelta : ∀ v : Fin n → ℝ, l2Norm ((M_true - M_hat) *ᵥ v) ≤ δ * l2Norm v)
    (x : Fin n → ℝ) :
    pNorm P (M_true *ᵥ x) ≤ (rho_hat + δ * Real.sqrt (β / α)) * pNorm P x := by
  have hsplit : M_true *ᵥ x = M_hat *ᵥ x + (M_true - M_hat) *ᵥ x := by
    rw [Matrix.sub_mulVec]; ext i; simp
  have htri : pNorm P (M_true *ᵥ x) ≤ pNorm P (M_hat *ᵥ x) + pNorm P ((M_true - M_hat) *ᵥ x) := by
    rw [hsplit]; exact pNorm_triangle P hP _ _
  have h1 : pNorm P (M_hat *ᵥ x) ≤ rho_hat * pNorm P x :=
    lyapunov_one_step_contraction M_hat P rho_hat hrho hP hLyap x
  -- Bound `pNorm P y ≤ √β * l2Norm y` from `β I - P ⪰ 0`
  have hhi_bound : ∀ y : Fin n → ℝ, pNorm P y ≤ Real.sqrt β * l2Norm y := by
    intro y
    have hq : 0 ≤ dotProduct y ((β • (1 : Matrix (Fin n) (Fin n) ℝ) - P) *ᵥ y) := by
      simpa using hP_hi.dotProduct_mulVec_nonneg y
    rw [Matrix.sub_mulVec, Matrix.smul_mulVec, Matrix.one_mulVec, dotProduct_sub,
      dotProduct_smul, smul_eq_mul] at hq
    unfold pNorm l2Norm
    calc
      Real.sqrt (dotProduct y (P *ᵥ y))
          ≤ Real.sqrt (β * dotProduct y y) := Real.sqrt_le_sqrt (by linarith)
      _ = Real.sqrt β * Real.sqrt (dotProduct y y) := Real.sqrt_mul hβ _
  -- Bound `√α * l2Norm x ≤ pNorm P x` from `P - α I ⪰ 0`
  have hlo_bound : Real.sqrt α * l2Norm x ≤ pNorm P x := by
    have hq : 0 ≤ dotProduct x ((P - α • (1 : Matrix (Fin n) (Fin n) ℝ)) *ᵥ x) := by
      simpa using hP_lo.dotProduct_mulVec_nonneg x
    rw [Matrix.sub_mulVec, Matrix.smul_mulVec, Matrix.one_mulVec, dotProduct_sub,
      dotProduct_smul, smul_eq_mul] at hq
    unfold pNorm l2Norm
    calc
      Real.sqrt α * Real.sqrt (dotProduct x x)
          = Real.sqrt (α * dotProduct x x) := (Real.sqrt_mul (le_of_lt hα) _).symm
      _ ≤ Real.sqrt (dotProduct x (P *ᵥ x)) := Real.sqrt_le_sqrt (by linarith)
  have hsqrt_α_pos : 0 < Real.sqrt α := Real.sqrt_pos.mpr hα
  have hl2_le : l2Norm x ≤ pNorm P x / Real.sqrt α := by
    rw [le_div_iff₀ hsqrt_α_pos]
    linarith
  have h2 : pNorm P ((M_true - M_hat) *ᵥ x) ≤ δ * Real.sqrt (β / α) * pNorm P x := by
    calc
      pNorm P ((M_true - M_hat) *ᵥ x)
          ≤ Real.sqrt β * l2Norm ((M_true - M_hat) *ᵥ x) := hhi_bound _
      _ ≤ Real.sqrt β * (δ * l2Norm x) :=
          mul_le_mul_of_nonneg_left (hDelta x) (Real.sqrt_nonneg β)
      _ ≤ Real.sqrt β * (δ * (pNorm P x / Real.sqrt α)) :=
          mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hl2_le hδ) (Real.sqrt_nonneg β)
      _ = δ * (Real.sqrt β / Real.sqrt α) * pNorm P x := by ring
      _ = δ * Real.sqrt (β / α) * pNorm P x := by rw [Real.sqrt_div hβ]
  linarith

/-! ## Pure Integer Rump–Gershgorin Lyapunov Witness Checker (`decide`-friendly) -/

/-- Exact integer matrix multiplication `A * B` via `mulTransposeInt` after transposing `B`. -/
def transposeInt (m : ℕ) (B : List (List ℤ)) : List (List ℤ) :=
  (List.range m).map fun j => (List.range m).map fun i => (B.getD i []).getD j 0

/-- Assemble the exact integer-scaled discrete Lyapunov difference matrix
    `Q_int = (rhoNum^2 * sM^2) * P_int - rhoDen^2 * (M_intᵀ * P_int * M_int)`. -/
def assembleLyapunovInt (m : ℕ) (M_int P_int : List (List ℤ)) (sM rhoNum rhoDen : ℤ) :
    List (List ℤ) :=
  let MT := transposeInt m M_int
  let MP := mulTransposeInt MT P_int  -- MT * Pᵀ = Mᵀ * P (since P is symmetric!)
  let MPM := mulTransposeInt MP MT    -- (Mᵀ * P) * (Mᵀ)ᵀ = Mᵀ * P * M
  let c1 := rhoNum * rhoNum * sM * sM
  let c2 := rhoDen * rhoDen
  (List.range m).map fun i =>
    (List.range m).map fun j =>
      c1 * ((P_int.getD i []).getD j 0) - c2 * ((MPM.getD i []).getD j 0)

/-- Shift integer matrix `P_int` by `± c * I` (`s * P_int + d * I`) for spectral enclosures `α I ⪯ P ⪯ β I`. -/
def scaleShiftDiagInt (m : ℕ) (s d : ℤ) (P_int : List (List ℤ)) : List (List ℤ) :=
  (List.range m).map fun i =>
    (List.range m).map fun j =>
      s * ((P_int.getD i []).getD j 0) + (if i == j then d else 0)

private lemma list_getD_map_range' {α : Type*} (n i : ℕ) (hi : i < n) (f : ℕ → α) (d : α) :
    ((List.range n).map f).getD i d = f i := by
  rw [list_getD_eq_getElem _ i (by simp [hi]) d, List.getElem_map, List.getElem_range]

private lemma matOfLists_transposeInt {m : ℕ} (B : List (List ℤ)) :
    matOfLists m (transposeInt m B) = (matOfLists m B)ᵀ := by
  ext i j
  simp only [matOfLists, transposeInt, Matrix.transpose_apply]
  rw [list_getD_map_range' m i.val i.isLt _ [], list_getD_map_range' m j.val j.isLt _ 0]

private lemma matOfLists_mulTransposeInt' {m : ℕ} {A B : List (List ℤ)}
    (hAlen : A.length = m) (hBlen : B.length = m)
    (hArows : ∀ r ∈ A, r.length = m) (hBrows : ∀ r ∈ B, r.length = m) :
    matOfLists m (mulTransposeInt A B) = (matOfLists m A) * (matOfLists m B)ᵀ := by
  ext i j
  have hi : i.val < A.length := hAlen.symm ▸ i.isLt
  have hj : j.val < B.length := hBlen.symm ▸ j.isLt
  have hAr : (A.getD i.val []).length ≤ m := le_of_eq (hArows _ (getD_mem_of_lt A i.val hi []))
  have hBr : (B.getD j.val []).length ≤ m := le_of_eq (hBrows _ (getD_mem_of_lt B j.val hj []))
  simp only [matOfLists, mulTransposeInt, Matrix.mul_apply, Matrix.transpose_apply]
  have h1 : (A.map fun rowA => B.map fun rowB => dotInt rowA rowB).getD i.val [] =
      B.map fun rowB => dotInt A[i.val] rowB := by
    rw [list_getD_eq_getElem _ i.val (by simpa using hi), List.getElem_map]
  rw [h1, list_getD_eq_getElem _ j.val (by simpa using hj), List.getElem_map]
  rw [← list_getD_eq_getElem A i.val hi [], ← list_getD_eq_getElem B j.val hj []]
  exact dotInt_eq_sum m (A.getD i.val []) (B.getD j.val []) hAr hBr

/-- Pure integer Rump–Gershgorin discrete Lyapunov witness checker (`decide`-friendly):
    Checks:
      1. `P_int` is symmetric and `P_int ≻ 0` via `RT_P`,
      2. `P_int - α_num * I ≻ 0` via `RT_lo` (spectral lower bound `α = α_num`),
      3. `β_num * I - P_int ≻ 0` via `RT_hi` (spectral upper bound `β = β_num`),
      4. `assembleLyapunovInt m M_int P_int sM rhoNum rhoDen ≻ 0` via `RT_Q`. -/
def checkLyapunovWitnessInt (m : ℕ) (M_int P_int : List (List ℤ))
    (sM rhoNum rhoDen α_num β_num : ℤ)
    (RT_P RT_lo RT_hi RT_Q : List (List ℤ)) : Bool :=
  (M_int.length == m) &&
  M_int.all (fun row => row.length == m) &&
  checkCongruenceGershgorinInt m P_int RT_P &&
  checkCongruenceGershgorinInt m (scaleShiftDiagInt m 1 (-α_num) P_int) RT_lo &&
  checkCongruenceGershgorinInt m (scaleShiftDiagInt m (-1) β_num P_int) RT_hi &&
  checkCongruenceGershgorinInt m (assembleLyapunovInt m M_int P_int sM rhoNum rhoDen) RT_Q

/-- **One-Shot Machine-Checked Discrete Lyapunov + Perturbation-Margin Stability Theorem**:
    If `checkLyapunovWitnessInt` returns `true` (proved purely by `decide`), then for
    `M_hat = (1 / sM) • M_int`, `P = P_int`, and EVERY `M_true` within operator-2-norm
    rounding error `δ` of `M_hat`, every orbit of `M_true` contracts at rate
    `ρ_rig = (rhoNum / rhoDen) + δ * √(β_num / α_num)`! -/
theorem lyapunov_perturbation_of_checkInt {m : ℕ}
    (M_int P_int : List (List ℤ)) (sM rhoNum rhoDen α_num β_num : ℤ)
    (RT_P RT_lo RT_hi RT_Q : List (List ℤ))
    (hsM : 0 < sM) (hrhoNum : 0 ≤ rhoNum) (hrhoDen : 0 < rhoDen)
    (hα : 0 < α_num) (hβ : 0 ≤ β_num)
    (hcheck : checkLyapunovWitnessInt m M_int P_int sM rhoNum rhoDen α_num β_num
      RT_P RT_lo RT_hi RT_Q = true)
    (M_true : Matrix (Fin m) (Fin m) ℝ) (δ : ℝ) (hδ : 0 ≤ δ)
    (hDelta : ∀ v : Fin m → ℝ,
      l2Norm ((M_true - ((sM : ℝ)⁻¹ • (matOfLists m M_int).map (Int.cast : ℤ → ℝ))) *ᵥ v) ≤
        δ * l2Norm v)
    (x : Fin m → ℝ) :
    let P := (matOfLists m P_int).map (Int.cast : ℤ → ℝ)
    pNorm P (M_true *ᵥ x) ≤
      ((rhoNum : ℝ) / (rhoDen : ℝ) + δ * Real.sqrt ((β_num : ℝ) / (α_num : ℝ))) * pNorm P x := by
  intro P
  unfold checkLyapunovWitnessInt at hcheck
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hcheck
  obtain ⟨⟨⟨⟨⟨hMlen, hMrows⟩, hP_ok⟩, hLo_ok⟩, hHi_ok⟩, hQ_ok⟩ := hcheck
  let M_hat : Matrix (Fin m) (Fin m) ℝ :=
    ((sM : ℝ)⁻¹) • (matOfLists m M_int).map (Int.cast : ℤ → ℝ)
  let rho_hat : ℝ := (rhoNum : ℝ) / (rhoDen : ℝ)
  have hP_pd : P.PosDef := posDef_of_checkCongruenceGershgorinInt hP_ok
  have hP_symZ : (matOfLists m P_int).IsSymm := by
    unfold checkCongruenceGershgorinInt at hP_ok
    simp only [Bool.and_eq_true] at hP_ok
    exact checkSymmInt_sound hP_ok.1.1.1
  have hPlen : P_int.length = m := by
    unfold checkCongruenceGershgorinInt checkSymmInt at hP_ok
    simp only [Bool.and_eq_true, beq_iff_eq] at hP_ok
    exact hP_ok.1.1.1.1.1
  have hProws : ∀ r ∈ P_int, r.length = m := by
    unfold checkCongruenceGershgorinInt checkSymmInt at hP_ok
    simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hP_ok
    exact hP_ok.1.1.1.1.2
  have hP_lo : (P - (α_num : ℝ) • (1 : Matrix (Fin m) (Fin m) ℝ)).PosSemidef := by
    have hpd := (posDef_of_checkCongruenceGershgorinInt hLo_ok).posSemidef
    have heq : (matOfLists m (scaleShiftDiagInt m 1 (-α_num) P_int)).map (Int.cast : ℤ → ℝ) =
        P - (α_num : ℝ) • (1 : Matrix (Fin m) (Fin m) ℝ) := by
      ext i j
      simp only [Matrix.map_apply, matOfLists, scaleShiftDiagInt, P, Matrix.sub_apply,
        Matrix.smul_apply, Matrix.one_apply, smul_eq_mul]
      rw [list_getD_map_range' m i.val i.isLt _ [], list_getD_map_range' m j.val j.isLt _ 0]
      by_cases hij : i = j
      · subst hij; simp; ring
      · have hne : (i.val == j.val) = false := beq_false_of_ne (fun h => hij (Fin.ext h))
        simp [hij, hne]
    rwa [heq] at hpd
  have hP_hi : ((β_num : ℝ) • (1 : Matrix (Fin m) (Fin m) ℝ) - P).PosSemidef := by
    have hpd := (posDef_of_checkCongruenceGershgorinInt hHi_ok).posSemidef
    have heq : (matOfLists m (scaleShiftDiagInt m (-1) β_num P_int)).map (Int.cast : ℤ → ℝ) =
        (β_num : ℝ) • (1 : Matrix (Fin m) (Fin m) ℝ) - P := by
      ext i j
      simp only [Matrix.map_apply, matOfLists, scaleShiftDiagInt, P, Matrix.sub_apply,
        Matrix.smul_apply, Matrix.one_apply, smul_eq_mul]
      rw [list_getD_map_range' m i.val i.isLt _ [], list_getD_map_range' m j.val j.isLt _ 0]
      by_cases hij : i = j
      · subst hij; simp; ring
      · have hne : (i.val == j.val) = false := beq_false_of_ne (fun h => hij (Fin.ext h))
        simp [hij, hne]
    rwa [heq] at hpd
  have hLyap : (rho_hat ^ 2 • P - M_hatᵀ * P * M_hat).PosSemidef := by
    have hQ_pd := (posDef_of_checkCongruenceGershgorinInt hQ_ok).posSemidef
    let MT := transposeInt m M_int
    have hMTlen : MT.length = m := by simp [MT, transposeInt]
    have hMTrows : ∀ r ∈ MT, r.length = m := by
      intro r hr; simp only [MT, transposeInt, List.mem_map] at hr
      obtain ⟨_, _, rfl⟩ := hr; simp
    let MP := mulTransposeInt MT P_int
    have hMPlen : MP.length = m := by simp [MP, mulTransposeInt, hMTlen]
    have hMProws : ∀ r ∈ MP, r.length = m := by
      intro r hr; simp only [MP, mulTransposeInt, List.mem_map] at hr
      obtain ⟨_, _, rfl⟩ := hr; simp [hPlen]
    have hMPM_eq : matOfLists m (mulTransposeInt MP MT) =
        (matOfLists m M_int)ᵀ * (matOfLists m P_int) * (matOfLists m M_int) := by
      rw [matOfLists_mulTransposeInt' hMPlen hMTlen hMProws hMTrows,
        matOfLists_mulTransposeInt' hMTlen hPlen hMTrows hProws,
        matOfLists_transposeInt, hP_symZ, Matrix.transpose_transpose]
    have hscale_pos : (0 : ℝ) < ((sM : ℝ) ^ 2 * (rhoDen : ℝ) ^ 2) := by
      have hs : (0 : ℝ) < (sM : ℝ) := by exact_mod_cast hsM
      have hd : (0 : ℝ) < (rhoDen : ℝ) := by exact_mod_cast hrhoDen
      positivity
    have hQ_eq :
        (matOfLists m (assembleLyapunovInt m M_int P_int sM rhoNum rhoDen)).map (Int.cast : ℤ → ℝ) =
          ((sM : ℝ) ^ 2 * (rhoDen : ℝ) ^ 2) • (rho_hat ^ 2 • P - M_hatᵀ * P * M_hat) := by
      have hsne : (sM : ℝ) ≠ 0 := by exact_mod_cast ne_of_gt hsM
      have hdne : (rhoDen : ℝ) ≠ 0 := by exact_mod_cast ne_of_gt hrhoDen
      ext i j
      simp only [Matrix.map_apply, matOfLists, assembleLyapunovInt, Matrix.smul_apply,
        Matrix.sub_apply, smul_eq_mul]
      rw [list_getD_map_range' m i.val i.isLt _ [], list_getD_map_range' m j.val j.isLt _ 0]
      have hentry_MPM :
          (((mulTransposeInt MP MT).getD i.val []).getD j.val 0 : ℝ) =
            (((matOfLists m M_int).map (Int.cast : ℤ → ℝ))ᵀ * P *
              ((matOfLists m M_int).map (Int.cast : ℤ → ℝ))) i j := by
        have h1 := congr_arg (Int.cast : ℤ → ℝ) (congr_fun (congr_fun hMPM_eq i) j)
        simp only [matOfLists, Matrix.mul_apply, Matrix.transpose_apply, Int.cast_sum,
          Int.cast_mul] at h1
        simpa [P, Matrix.mul_apply, Matrix.transpose_apply, Matrix.map_apply, matOfLists] using h1
      have hMhat_prod :
          (M_hatᵀ * P * M_hat) i j =
            ((sM : ℝ) ^ 2)⁻¹ *
              (((matOfLists m M_int).map (Int.cast : ℤ → ℝ))ᵀ * P *
                ((matOfLists m M_int).map (Int.cast : ℤ → ℝ))) i j := by
        simp only [M_hat, Matrix.transpose_smul, Matrix.smul_mul, Matrix.mul_smul,
          Matrix.smul_apply, smul_eq_mul]
        ring
      push_cast
      rw [hentry_MPM, hMhat_prod]
      simp only [rho_hat, P, Matrix.map_apply, matOfLists]
      field_simp [hsne, hdne]
    rw [hQ_eq] at hQ_pd
    have hinv_nn : (0 : ℝ) ≤ ((sM : ℝ) ^ 2 * (rhoDen : ℝ) ^ 2)⁻¹ :=
      le_of_lt (inv_pos.mpr hscale_pos)
    have hres := hQ_pd.smul hinv_nn
    rwa [smul_smul, inv_mul_cancel₀ (ne_of_gt hscale_pos), one_smul] at hres
  exact lyapunov_perturbation_sound M_hat M_true P rho_hat (α_num : ℝ) (β_num : ℝ) δ
    (div_nonneg (by exact_mod_cast hrhoNum) (le_of_lt (by exact_mod_cast hrhoDen)))
    (by exact_mod_cast hα) (by exact_mod_cast hβ) hδ
    hP_pd.posSemidef hP_lo hP_hi hLyap hDelta x

end EMFloquetCert
