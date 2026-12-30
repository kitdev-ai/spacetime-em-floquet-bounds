import Mathlib.LinearAlgebra.Matrix.PosDef
import Mathlib.LinearAlgebra.Matrix.Gershgorin
import Mathlib.Algebra.Order.Star.Real
import Mathlib.Data.Rat.Cast.Order
import Mathlib.Tactic.Ring
import Mathlib.Tactic.Linarith
import EMBounds.LDLCert

/-!
# Gershgorin Diagonal-Dominance & Rump Congruence PSD Certificate Checker

This module formalizes Gershgorin diagonal-dominance PSD certificates and the
Rump / `ValidSDP` preconditioned congruence lifting theorem (foundation for
bounded-precision scaling to `n ~ 1000` without Bareiss integer blowup):

1. `posSemidef_of_diag_dominant`: Every real symmetric diagonally dominant matrix
   (`M_{ii} ≥ ∑_{j ≠ i} |M_{ij}|`) is positive semidefinite.
2. `posDef_of_strict_diag_dominant`: Every real symmetric strictly diagonally dominant
   matrix (`M_{ii} > ∑_{j ≠ i} |M_{ij}|`) is positive definite.
3. `eigenvalue_nonneg_of_diag_dominant`: Direct link to Mathlib's Gershgorin circle
   theorem (`eigenvalue_mem_ball`), proving all real eigenvalues are nonnegative.
4. `posDef_of_congruence_strict_diag_dominant` (**Rump / `ValidSDP` theorem**):
   If `M` is symmetric and `C = Rᵀ M R` is strictly diagonally dominant for ANY
   real matrix `R`, then `R` is automatically nonsingular and `M` is positive definite
   (hence `PosSemidef`) — no separate invertibility proof for `R` is required!
5. Fast `decide`-friendly integer and rational checkers (`checkDiagDomInt`,
   `checkDiagDomRat`, `checkStrictDiagDomInt`, `checkCongruenceGershgorinInt`).
-/

namespace EMBounds

open Matrix BigOperators

/-! ## Core Gershgorin & diagonal-dominance PSD theorems -/

/-- Key quadratic-form lower bound for any real symmetric matrix:
`zᵀ M z ≥ ∑ i, (M i i - ∑ j ≠ i, |M i j|) * (z i)^2`. -/
theorem quadForm_ge_diag_minus_offdiag {n : Type*} [Fintype n] [DecidableEq n]
    (M : Matrix n n ℝ) (hSym : M.IsSymm) (z : n → ℝ) :
    ∑ i : n, (M i i - ∑ j ∈ Finset.univ.erase i, |M i j|) * (z i) ^ 2 ≤
      dotProduct z (M *ᵥ z) := by
  have hsym_entry : ∀ i j : n, M j i = M i j := fun i j => by
    have h := congr_fun (congr_fun hSym i) j
    simpa [Matrix.transpose_apply] using h
  -- Split `zᵀ M z` into diagonal and off-diagonal sums
  have hsplit :
      dotProduct z (M *ᵥ z) =
        (∑ i : n, M i i * (z i) ^ 2) +
          ∑ i : n, ∑ j ∈ Finset.univ.erase i, M i j * z i * z j := by
    simp only [dotProduct, mulVec, Finset.mul_sum, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun i _ => ?_
    rw [← Finset.add_sum_erase _ _ (Finset.mem_univ i)]
    congr 1
    · ring
    · refine Finset.sum_congr rfl fun j _ => by ring
  -- Bound each off-diagonal term: `-(|M i j| * (z i^2 + z j^2) / 2) ≤ M i j * z i * z j`
  have hoff_pair :
      ∀ i j : n, -(|M i j| * ((z i) ^ 2 + (z j) ^ 2) / 2) ≤ M i j * z i * z j := by
    intro i j
    have habs : -(|M i j| * |z i| * |z j|) ≤ M i j * z i * z j := by
      have h1 : |M i j * z i * z j| = |M i j| * |z i| * |z j| := by
        rw [abs_mul, abs_mul]
      linarith [neg_abs_le (M i j * z i * z j)]
    have hsq : 2 * (|z i| * |z j|) ≤ (z i) ^ 2 + (z j) ^ 2 := by
      have h0 : 0 ≤ (|z i| - |z j|) ^ 2 := sq_nonneg _
      have hzi : |z i| ^ 2 = (z i) ^ 2 := sq_abs (z i)
      have hzj : |z j| ^ 2 = (z j) ^ 2 := sq_abs (z j)
      nlinarith
    have hm0 : 0 ≤ |M i j| := abs_nonneg _
    nlinarith
  have hoff_sum :
      -(∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * ((z i) ^ 2 + (z j) ^ 2) / 2) ≤
        ∑ i : n, ∑ j ∈ Finset.univ.erase i, M i j * z i * z j := by
    rw [← Finset.sum_neg_distrib]
    refine Finset.sum_le_sum fun i _ => ?_
    rw [← Finset.sum_neg_distrib]
    exact Finset.sum_le_sum fun j _ => hoff_pair i j
  -- By symmetry `|M j i| = |M i j|`, the two halves of `(z i^2 + z j^2)/2` sum identically
  have hsym_sum :
      (∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * ((z i) ^ 2 + (z j) ^ 2) / 2) =
        ∑ i : n, (∑ j ∈ Finset.univ.erase i, |M i j|) * (z i) ^ 2 := by
    have hswap :
        (∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * (z j) ^ 2) =
          ∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * (z i) ^ 2 := by
      have hfilt : ∀ f : n → n → ℝ,
          (∑ i : n, ∑ j ∈ Finset.univ.erase i, f i j) =
            ∑ i : n, ∑ j : n, if j ≠ i then f i j else 0 := by
        intro f
        refine Finset.sum_congr rfl fun i _ => ?_
        rw [Finset.sum_ite, Finset.sum_const_zero, add_zero]
        congr 1
        ext j
        simp [Finset.mem_erase]
      rw [hfilt, hfilt, Finset.sum_comm]
      refine Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ => ?_
      by_cases hij : j = i
      · subst hij; simp
      · have hji : i ≠ j := Ne.symm hij
        simp [hij, hji, hsym_entry]
    have hsplit2 :
        (∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * ((z i) ^ 2 + (z j) ^ 2) / 2) =
          ((∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * (z i) ^ 2) +
           (∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * (z j) ^ 2)) / 2 := by
      have hhalf : ∀ (s : Finset n) (f : n → ℝ), (∑ x ∈ s, f x / 2) = (∑ x ∈ s, f x) / 2 := by
        intro s f; simp [div_eq_mul_inv, ← Finset.sum_mul]
      rw [← Finset.sum_add_distrib, ← hhalf]
      refine Finset.sum_congr rfl fun i _ => ?_
      rw [← Finset.sum_add_distrib, ← hhalf]
      refine Finset.sum_congr rfl fun j _ => by ring
    rw [hsplit2, hswap]
    have hsimp :
        ((∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * (z i) ^ 2) +
         (∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * (z i) ^ 2)) / 2 =
          ∑ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| * (z i) ^ 2 := by ring
    rw [hsimp]
    refine Finset.sum_congr rfl fun i _ => ?_
    rw [Finset.sum_mul]
  rw [hsplit]
  have hgoal :
      (∑ i : n, (M i i - ∑ j ∈ Finset.univ.erase i, |M i j|) * (z i) ^ 2) =
        (∑ i : n, M i i * (z i) ^ 2) -
          ∑ i : n, (∑ j ∈ Finset.univ.erase i, |M i j|) * (z i) ^ 2 := by
    rw [← Finset.sum_sub_distrib]
    refine Finset.sum_congr rfl fun i _ => by ring
  rw [hgoal]
  linarith

/-- **Gershgorin diagonal-dominance PSD theorem**: every real symmetric matrix with
`M i i ≥ ∑ j ≠ i, |M i j|` for all `i` is positive semidefinite. -/
theorem posSemidef_of_diag_dominant {n : Type*} [Fintype n] [DecidableEq n]
    (M : Matrix n n ℝ) (hSym : M.IsSymm)
    (hDom : ∀ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| ≤ M i i) :
    M.PosSemidef := by
  refine Matrix.PosSemidef.of_dotProduct_mulVec_nonneg ?_ fun z => ?_
  · simpa [Matrix.IsHermitian, Matrix.conjTranspose_eq_transpose_of_trivial] using hSym.eq
  · have hge := quadForm_ge_diag_minus_offdiag M hSym z
    have hnonneg : 0 ≤ ∑ i : n, (M i i - ∑ j ∈ Finset.univ.erase i, |M i j|) * (z i) ^ 2 :=
      Finset.sum_nonneg fun i _ => mul_nonneg (sub_nonneg.mpr (hDom i)) (sq_nonneg _)
    simpa using le_trans hnonneg hge

/-- **Strict Gershgorin diagonal-dominance PD theorem**: every real symmetric matrix with
`M i i > ∑ j ≠ i, |M i j|` for all `i` is strictly positive definite. -/
theorem posDef_of_strict_diag_dominant {n : Type*} [Fintype n] [DecidableEq n]
    (M : Matrix n n ℝ) (hSym : M.IsSymm)
    (hDom : ∀ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| < M i i) :
    M.PosDef := by
  rw [Matrix.posDef_iff_dotProduct_mulVec]
  refine ⟨by simpa [Matrix.IsHermitian, Matrix.conjTranspose_eq_transpose_of_trivial] using hSym.eq,
    fun z hz => ?_⟩
  have hex : ∃ i : n, z i ≠ 0 := by
    by_contra hall
    push Not at hall
    exact hz (funext hall)
  obtain ⟨i₀, hi₀⟩ := hex
  have hge := quadForm_ge_diag_minus_offdiag M hSym z
  have hpos : 0 < ∑ i : n, (M i i - ∑ j ∈ Finset.univ.erase i, |M i j|) * (z i) ^ 2 := by
    refine Finset.sum_pos' (fun i _ => mul_nonneg (sub_nonneg.mpr (hDom i).le) (sq_nonneg _))
      ⟨i₀, Finset.mem_univ i₀, mul_pos (sub_pos.mpr (hDom i₀)) (sq_pos_of_ne_zero hi₀)⟩
  simpa using lt_of_lt_of_le hpos hge

/-- Direct corollary of Mathlib's `eigenvalue_mem_ball`: every real eigenvalue of a
diagonally dominant matrix is nonnegative. -/
theorem eigenvalue_nonneg_of_diag_dominant {n : Type*} [Fintype n] [DecidableEq n]
    (M : Matrix n n ℝ)
    (hDom : ∀ i : n, ∑ j ∈ Finset.univ.erase i, |M i j| ≤ M i i)
    {μ : ℝ} (hμ : Module.End.HasEigenvalue (Matrix.toLin' M) μ) :
    0 ≤ μ := by
  obtain ⟨k, hk⟩ := eigenvalue_mem_ball hμ
  rw [Metric.mem_closedBall, Real.dist_eq] at hk
  have hle : M k k - μ ≤ ∑ j ∈ Finset.univ.erase k, |M k j| := by
    have h1 : M k k - μ ≤ |μ - M k k| := by
      rw [abs_sub_comm]; exact le_abs_self _
    have h2 : (∑ j ∈ Finset.univ.erase k, ‖M k j‖) = ∑ j ∈ Finset.univ.erase k, |M k j| := by
      simp [Real.norm_eq_abs]
    linarith
  linarith [hDom k]

/-- **Rump / `ValidSDP` Preconditioned Congruence Lifting Theorem**:
If `M` is symmetric and `C = Rᵀ * M * R` is strictly diagonally dominant for ANY
matrix `R : Matrix n n ℝ`, then `R` is automatically nonsingular and `M` is positive
definite (hence `PosSemidef`)! -/
theorem posDef_of_congruence_strict_diag_dominant {n : Type*} [Fintype n] [DecidableEq n]
    (M R : Matrix n n ℝ) (hSym : M.IsSymm)
    (hDom : ∀ i : n, ∑ j ∈ Finset.univ.erase i, |(Rᵀ * M * R) i j| < (Rᵀ * M * R) i i) :
    M.PosDef := by
  have hCsym : (Rᵀ * M * R).IsSymm := by
    rw [Matrix.IsSymm, Matrix.transpose_mul, Matrix.transpose_mul, Matrix.transpose_transpose,
      hSym, Matrix.mul_assoc]
  have hCpd : (Rᵀ * M * R).PosDef := posDef_of_strict_diag_dominant (Rᵀ * M * R) hCsym hDom
  -- Step 1: `R` is injective because `R *ᵥ w = 0 → wᵀ (Rᵀ M R) w = 0 → w = 0`
  have hRinj : Function.Injective (Matrix.toLin' R) := by
    rw [← LinearMap.ker_eq_bot, Submodule.eq_bot_iff]
    intro w hw
    rw [LinearMap.mem_ker, Matrix.toLin'_apply] at hw
    by_contra hw0
    have hpos : 0 < dotProduct w ((Rᵀ * M * R) *ᵥ w) := by
      simpa using (Matrix.posDef_iff_dotProduct_mulVec.mp hCpd).2 hw0
    have hzero : dotProduct w ((Rᵀ * M * R) *ᵥ w) = 0 := by
      rw [Matrix.mul_assoc, ← Matrix.mulVec_mulVec, ← Matrix.mulVec_mulVec, hw,
        Matrix.mulVec_zero, Matrix.mulVec_zero, dotProduct_zero]
    linarith
  -- Step 2: Finite-dimensional injective endomorphism is surjective
  have hRsurj : Function.Surjective (Matrix.toLin' R) :=
    LinearMap.injective_iff_surjective.mp hRinj
  -- Step 3: Transport strict positivity from `Rᵀ M R` to `M`
  rw [Matrix.posDef_iff_dotProduct_mulVec]
  refine ⟨by simpa [Matrix.IsHermitian, Matrix.conjTranspose_eq_transpose_of_trivial] using hSym.eq,
    fun z hz => ?_⟩
  obtain ⟨w, hw⟩ := hRsurj z
  rw [Matrix.toLin'_apply] at hw
  have hw0 : w ≠ 0 := by
    intro h0; subst h0; simp at hw; exact hz hw.symm
  have hpos : 0 < dotProduct w ((Rᵀ * M * R) *ᵥ w) := by
    simpa using (Matrix.posDef_iff_dotProduct_mulVec.mp hCpd).2 hw0
  have heq : dotProduct w ((Rᵀ * M * R) *ᵥ w) = dotProduct z (M *ᵥ z) := by
    rw [Matrix.mul_assoc, ← Matrix.mulVec_mulVec, ← Matrix.mulVec_mulVec,
      Matrix.dotProduct_mulVec, Matrix.vecMul_transpose, hw]
  simpa [heq] using hpos

/-! ## Fast kernel-reducible Gershgorin & congruence checkers (`decide`-friendly) -/

/-- Check symmetry of an `m × m` list-of-lists matrix over `ℤ`. -/
def checkSymmInt (m : ℕ) (M : List (List ℤ)) : Bool :=
  (M.length == m) &&
  M.all (fun row => row.length == m) &&
  (List.range m).all fun i =>
    (List.range m).all fun j =>
      (M.getD i []).getD j 0 == (M.getD j []).getD i 0

lemma checkSymmInt_sound {m : ℕ} {M : List (List ℤ)}
    (h : checkSymmInt m M = true) :
    (matOfLists m M).IsSymm := by
  unfold checkSymmInt at h
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨_, _⟩, hsym⟩ := h
  ext i j
  exact hsym j.val j.isLt i.val i.isLt

/-- Linear-pass sum of absolute values of a row of `ℤ`. -/
def sumAbsInt : List ℤ → ℤ
  | [] => 0
  | x :: xs => x.natAbs + sumAbsInt xs

lemma sumAbsInt_eq_sum :
    ∀ (m : ℕ) (row : List ℤ),
      row.length ≤ m →
      (sumAbsInt row : ℝ) = ∑ j : Fin m, |(row.getD j.val 0 : ℝ)|
  | 0, row, hlen => by
      cases row with
      | nil => simp [sumAbsInt]
      | cons _ _ => simp at hlen
  | m + 1, row, hlen => by
      rw [Fin.sum_univ_succ]
      cases row with
      | nil => simp [sumAbsInt]
      | cons x xs =>
          simp only [sumAbsInt, List.getD_cons_zero, Fin.val_zero, Fin.val_succ,
            List.getD_cons_succ, Int.cast_add, Int.cast_natCast]
          congr 1
          · rw [← Int.cast_natCast (R := ℝ), ← Int.abs_eq_natAbs, Int.cast_abs]
          · exact sumAbsInt_eq_sum m xs (Nat.le_of_succ_le_succ hlen)

/-- Check weak diagonal dominance `∑ j, |M_{ij}| ≤ 2 * M_{ii}` (equivalently
`∑_{j ≠ i} |M_{ij}| ≤ M_{ii}` and `0 ≤ M_{ii}`) across all rows with zero random indexing
in the row sum. -/
def checkDiagDomRowsInt (idx : ℕ) : List (List ℤ) → Bool
  | [] => true
  | row :: rest =>
      let diag := row.getD idx 0
      decide (0 ≤ diag) && decide (sumAbsInt row ≤ 2 * diag) &&
      checkDiagDomRowsInt (idx + 1) rest

lemma checkDiagDomRowsInt_sound :
    ∀ (idx : ℕ) (rows : List (List ℤ)),
      checkDiagDomRowsInt idx rows = true →
      ∀ k : ℕ, k < rows.length →
        let row := rows.getD k []
        let diag := row.getD (idx + k) 0
        0 ≤ diag ∧ sumAbsInt row ≤ 2 * diag
  | _, [], _, _, h => (Nat.not_lt_zero _ h).elim
  | idx, row :: rest, h, k, hk => by
      simp only [checkDiagDomRowsInt, Bool.and_eq_true, decide_eq_true_eq] at h
      obtain ⟨⟨h0, hdom⟩, hrest⟩ := h
      cases k with
      | zero => simpa using And.intro h0 hdom
      | succ k' =>
          have hrec := checkDiagDomRowsInt_sound (idx + 1) rest hrest k' (Nat.lt_of_succ_lt_succ hk)
          have hadd : idx + 1 + k' = idx + (k' + 1) := by omega
          simpa [List.getD_cons_succ, hadd] using hrec

/-- Computable kernel checker for weak Gershgorin diagonal dominance over `ℤ`. -/
def checkDiagDomInt (m : ℕ) (M : List (List ℤ)) : Bool :=
  checkSymmInt m M && checkDiagDomRowsInt 0 M

/-- **Soundness of `checkDiagDomInt`**: if `checkDiagDomInt m M = true` (proved by `decide`),
then `(matOfLists m M).map Int.cast` is positive semidefinite! -/
theorem posSemidef_of_checkDiagDomInt {m : ℕ} {M : List (List ℤ)}
    (h : checkDiagDomInt m M = true) :
    ((matOfLists m M).map (Int.cast : ℤ → ℝ)).PosSemidef := by
  unfold checkDiagDomInt at h
  simp only [Bool.and_eq_true] at h
  obtain ⟨hsymB, hdomB⟩ := h
  have hSymZ : (matOfLists m M).IsSymm := checkSymmInt_sound hsymB
  have hSymR : ((matOfLists m M).map (Int.cast : ℤ → ℝ)).IsSymm := by
    ext i j
    simp only [Matrix.transpose_apply, Matrix.map_apply]
    exact congr_arg (Int.cast : ℤ → ℝ) (congr_fun (congr_fun hSymZ i) j)
  unfold checkSymmInt at hsymB
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hsymB
  obtain ⟨⟨hMlen, hRowLen⟩, _⟩ := hsymB
  refine posSemidef_of_diag_dominant _ hSymR fun i => ?_
  have hi : i.val < M.length := hMlen.symm ▸ i.isLt
  have hrow_mem : M.getD i.val [] ∈ M := getD_mem_of_lt M i.val hi []
  have hrow_len : (M.getD i.val []).length = m := hRowLen _ hrow_mem
  have ⟨h0, hdom⟩ := checkDiagDomRowsInt_sound 0 M hdomB i.val hi
  simp only [zero_add] at h0 hdom
  have hsum := sumAbsInt_eq_sum m (M.getD i.val []) (le_of_eq hrow_len)
  have hdomR : (sumAbsInt (M.getD i.val []) : ℝ) ≤ 2 * ((M.getD i.val []).getD i.val 0 : ℝ) := by
    exact_mod_cast hdom
  have h0R : (0 : ℝ) ≤ ((M.getD i.val []).getD i.val 0 : ℝ) := by exact_mod_cast h0
  rw [hsum, ← Finset.add_sum_erase _ _ (Finset.mem_univ i), abs_of_nonneg h0R] at hdomR
  simp only [Matrix.map_apply, matOfLists]
  linarith

/-- Check strict diagonal dominance `∑ j, |M_{ij}| < 2 * M_{ii}` across all rows. -/
def checkStrictDiagDomRowsInt (idx : ℕ) : List (List ℤ) → Bool
  | [] => true
  | row :: rest =>
      let diag := row.getD idx 0
      decide (0 < diag) && decide (sumAbsInt row < 2 * diag) &&
      checkStrictDiagDomRowsInt (idx + 1) rest

lemma checkStrictDiagDomRowsInt_sound :
    ∀ (idx : ℕ) (rows : List (List ℤ)),
      checkStrictDiagDomRowsInt idx rows = true →
      ∀ k : ℕ, k < rows.length →
        let row := rows.getD k []
        let diag := row.getD (idx + k) 0
        0 < diag ∧ sumAbsInt row < 2 * diag
  | _, [], _, _, h => (Nat.not_lt_zero _ h).elim
  | idx, row :: rest, h, k, hk => by
      simp only [checkStrictDiagDomRowsInt, Bool.and_eq_true, decide_eq_true_eq] at h
      obtain ⟨⟨h0, hdom⟩, hrest⟩ := h
      cases k with
      | zero => simpa using And.intro h0 hdom
      | succ k' =>
          have hrec := checkStrictDiagDomRowsInt_sound (idx + 1) rest hrest k'
            (Nat.lt_of_succ_lt_succ hk)
          have hadd : idx + 1 + k' = idx + (k' + 1) := by omega
          simpa [List.getD_cons_succ, hadd] using hrec

/-- Computable kernel checker for strict Gershgorin diagonal dominance over `ℤ`. -/
def checkStrictDiagDomInt (m : ℕ) (M : List (List ℤ)) : Bool :=
  checkSymmInt m M && checkStrictDiagDomRowsInt 0 M

/-- **Soundness of `checkStrictDiagDomInt`**: proves `PosDef` (hence `PosSemidef`). -/
theorem posDef_of_checkStrictDiagDomInt {m : ℕ} {M : List (List ℤ)}
    (h : checkStrictDiagDomInt m M = true) :
    ((matOfLists m M).map (Int.cast : ℤ → ℝ)).PosDef := by
  unfold checkStrictDiagDomInt at h
  simp only [Bool.and_eq_true] at h
  obtain ⟨hsymB, hdomB⟩ := h
  have hSymZ : (matOfLists m M).IsSymm := checkSymmInt_sound hsymB
  have hSymR : ((matOfLists m M).map (Int.cast : ℤ → ℝ)).IsSymm := by
    ext i j
    simp only [Matrix.transpose_apply, Matrix.map_apply]
    exact congr_arg (Int.cast : ℤ → ℝ) (congr_fun (congr_fun hSymZ i) j)
  unfold checkSymmInt at hsymB
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hsymB
  obtain ⟨⟨hMlen, hRowLen⟩, _⟩ := hsymB
  refine posDef_of_strict_diag_dominant _ hSymR fun i => ?_
  have hi : i.val < M.length := hMlen.symm ▸ i.isLt
  have hrow_mem : M.getD i.val [] ∈ M := getD_mem_of_lt M i.val hi []
  have hrow_len : (M.getD i.val []).length = m := hRowLen _ hrow_mem
  have ⟨h0, hdom⟩ := checkStrictDiagDomRowsInt_sound 0 M hdomB i.val hi
  simp only [zero_add] at h0 hdom
  have hsum := sumAbsInt_eq_sum m (M.getD i.val []) (le_of_eq hrow_len)
  have hdomR : (sumAbsInt (M.getD i.val []) : ℝ) < 2 * ((M.getD i.val []).getD i.val 0 : ℝ) := by
    exact_mod_cast hdom
  have h0R : (0 : ℝ) < ((M.getD i.val []).getD i.val 0 : ℝ) := by exact_mod_cast h0
  rw [hsum, ← Finset.add_sum_erase _ _ (Finset.mem_univ i), abs_of_pos h0R] at hdomR
  simp only [Matrix.map_apply, matOfLists]
  linarith

/-! ### Direct rational `ℚ` diagonal-dominance checker -/

def checkSymmRat (m : ℕ) (M : List (List ℚ)) : Bool :=
  (M.length == m) &&
  M.all (fun row => row.length == m) &&
  (List.range m).all fun i =>
    (List.range m).all fun j =>
      (M.getD i []).getD j 0 == (M.getD j []).getD i 0

lemma checkSymmRat_sound {m : ℕ} {M : List (List ℚ)}
    (h : checkSymmRat m M = true) :
    (matOfLists m M).IsSymm := by
  unfold checkSymmRat at h
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨_, _⟩, hsym⟩ := h
  ext i j
  exact hsym j.val j.isLt i.val i.isLt

def sumAbsRat : List ℚ → ℚ
  | [] => 0
  | x :: xs => |x| + sumAbsRat xs

lemma sumAbsRat_eq_sum :
    ∀ (m : ℕ) (row : List ℚ),
      row.length ≤ m →
      (sumAbsRat row : ℝ) = ∑ j : Fin m, |(row.getD j.val 0 : ℝ)|
  | 0, row, hlen => by
      cases row with
      | nil => simp [sumAbsRat]
      | cons _ _ => simp at hlen
  | m + 1, row, hlen => by
      rw [Fin.sum_univ_succ]
      cases row with
      | nil => simp [sumAbsRat]
      | cons x xs =>
          simp only [sumAbsRat, List.getD_cons_zero, Fin.val_zero, Fin.val_succ,
            List.getD_cons_succ, Rat.cast_add, Rat.cast_abs]
          congr 1
          exact sumAbsRat_eq_sum m xs (Nat.le_of_succ_le_succ hlen)

def checkDiagDomRowsRat (idx : ℕ) : List (List ℚ) → Bool
  | [] => true
  | row :: rest =>
      let diag := row.getD idx 0
      decide (0 ≤ diag) && decide (sumAbsRat row ≤ 2 * diag) &&
      checkDiagDomRowsRat (idx + 1) rest

lemma checkDiagDomRowsRat_sound :
    ∀ (idx : ℕ) (rows : List (List ℚ)),
      checkDiagDomRowsRat idx rows = true →
      ∀ k : ℕ, k < rows.length →
        let row := rows.getD k []
        let diag := row.getD (idx + k) 0
        0 ≤ diag ∧ sumAbsRat row ≤ 2 * diag
  | _, [], _, _, h => (Nat.not_lt_zero _ h).elim
  | idx, row :: rest, h, k, hk => by
      simp only [checkDiagDomRowsRat, Bool.and_eq_true, decide_eq_true_eq] at h
      obtain ⟨⟨h0, hdom⟩, hrest⟩ := h
      cases k with
      | zero => simpa using And.intro h0 hdom
      | succ k' =>
          have hrec := checkDiagDomRowsRat_sound (idx + 1) rest hrest k' (Nat.lt_of_succ_lt_succ hk)
          have hadd : idx + 1 + k' = idx + (k' + 1) := by omega
          simpa [List.getD_cons_succ, hadd] using hrec

/-- Direct rational Gershgorin diagonal-dominance checker (`decide`-friendly). -/
def checkDiagDomRat (m : ℕ) (M : List (List ℚ)) : Bool :=
  checkSymmRat m M && checkDiagDomRowsRat 0 M

/-- Soundness of `checkDiagDomRat`. -/
theorem posSemidef_of_checkDiagDomRat {m : ℕ} {M : List (List ℚ)}
    (h : checkDiagDomRat m M = true) :
    ((matOfLists m M).map (Rat.cast : ℚ → ℝ)).PosSemidef := by
  unfold checkDiagDomRat at h
  simp only [Bool.and_eq_true] at h
  obtain ⟨hsymB, hdomB⟩ := h
  have hSymQ : (matOfLists m M).IsSymm := checkSymmRat_sound hsymB
  have hSymR : ((matOfLists m M).map (Rat.cast : ℚ → ℝ)).IsSymm := by
    ext i j
    simp only [Matrix.transpose_apply, Matrix.map_apply]
    exact congr_arg (Rat.cast : ℚ → ℝ) (congr_fun (congr_fun hSymQ i) j)
  unfold checkSymmRat at hsymB
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hsymB
  obtain ⟨⟨hMlen, hRowLen⟩, _⟩ := hsymB
  refine posSemidef_of_diag_dominant _ hSymR fun i => ?_
  have hi : i.val < M.length := hMlen.symm ▸ i.isLt
  have hrow_mem : M.getD i.val [] ∈ M := getD_mem_of_lt M i.val hi []
  have hrow_len : (M.getD i.val []).length = m := hRowLen _ hrow_mem
  have ⟨h0, hdom⟩ := checkDiagDomRowsRat_sound 0 M hdomB i.val hi
  simp only [zero_add] at h0 hdom
  have hsum := sumAbsRat_eq_sum m (M.getD i.val []) (le_of_eq hrow_len)
  have hdomR : (sumAbsRat (M.getD i.val []) : ℝ) ≤ 2 * ((M.getD i.val []).getD i.val 0 : ℝ) := by
    exact_mod_cast hdom
  have h0R : (0 : ℝ) ≤ ((M.getD i.val []).getD i.val 0 : ℝ) := by exact_mod_cast h0
  rw [hsum, ← Finset.add_sum_erase _ _ (Finset.mem_univ i), abs_of_nonneg h0R] at hdomR
  simp only [Matrix.map_apply, matOfLists]
  linarith

/-! ### Fast Rump Congruence + Gershgorin Integer Checker (`checkCongruenceGershgorinInt`) -/

/-- Linear-pass dot product of two integer lists. -/
def dotInt : List ℤ → List ℤ → ℤ
  | a :: as, b :: bs => a * b + dotInt as bs
  | _, _ => 0

lemma dotInt_eq_sum :
    ∀ (m : ℕ) (a b : List ℤ),
      a.length ≤ m → b.length ≤ m →
      dotInt a b = ∑ k : Fin m, a.getD k.val 0 * b.getD k.val 0
  | 0, a, b, ha, _ => by
      cases a with
      | nil => simp [dotInt]
      | cons _ _ => simp at ha
  | m + 1, a, b, ha, hb => by
      rw [Fin.sum_univ_succ]
      cases a with
      | nil => simp [dotInt]
      | cons x xs =>
          cases b with
          | nil => simp [dotInt]
          | cons y ys =>
              simp only [dotInt, List.getD_cons_zero, Fin.val_zero, Fin.val_succ,
                List.getD_cons_succ]
              congr 1
              exact dotInt_eq_sum m xs ys
                (Nat.le_of_succ_le_succ ha)
                (Nat.le_of_succ_le_succ hb)

/-- Compute `A * Bᵀ` where rows of `A` and `B` are given as `List (List ℤ)`. -/
def mulTransposeInt (A B : List (List ℤ)) : List (List ℤ) :=
  A.map fun rowA => B.map fun rowB => dotInt rowA rowB

/-- Given symmetric `M` and `RT` (the transpose `Rᵀ` stored row-by-row), compute
`C = Rᵀ * M * R = (RT * Mᵀ) * RTᵀ` in two linear-pass `mulTransposeInt` calls and check
strict diagonal dominance of `C`! -/
def checkCongruenceGershgorinInt (m : ℕ) (M RT : List (List ℤ)) : Bool :=
  checkSymmInt m M &&
  (RT.length == m) &&
  RT.all (fun row => row.length == m) &&
  let RTM := mulTransposeInt RT M
  let C := mulTransposeInt RTM RT
  checkStrictDiagDomInt m C

private lemma matOfLists_mulTransposeInt {m : ℕ} {A B : List (List ℤ)}
    (hAlen : A.length = m) (hBlen : B.length = m)
    (hArows : ∀ r ∈ A, r.length = m) (hBrows : ∀ r ∈ B, r.length = m) :
    matOfLists m (mulTransposeInt A B) = (matOfLists m A) * (matOfLists m B)ᵀ := by
  ext i j
  have hi : i.val < A.length := hAlen.symm ▸ i.isLt
  have hj : j.val < B.length := hBlen.symm ▸ j.isLt
  have hAr : (A.getD i.val []).length ≤ m :=
    le_of_eq (hArows _ (getD_mem_of_lt A i.val hi []))
  have hBr : (B.getD j.val []).length ≤ m :=
    le_of_eq (hBrows _ (getD_mem_of_lt B j.val hj []))
  simp only [matOfLists, mulTransposeInt, Matrix.mul_apply, Matrix.transpose_apply]
  have h1 : (A.map fun rowA => B.map fun rowB => dotInt rowA rowB).getD i.val [] =
      B.map fun rowB => dotInt A[i.val] rowB := by
    rw [list_getD_eq_getElem _ i.val (by simpa using hi), List.getElem_map]
  rw [h1, list_getD_eq_getElem _ j.val (by simpa using hj), List.getElem_map]
  rw [← list_getD_eq_getElem A i.val hi [], ← list_getD_eq_getElem B j.val hj []]
  exact dotInt_eq_sum m (A.getD i.val []) (B.getD j.val []) hAr hBr

/-- **Soundness of `checkCongruenceGershgorinInt`** (kernel-verified Rump / `ValidSDP`
certificate): if `checkCongruenceGershgorinInt m M RT = true` (proved by `decide`),
then `(matOfLists m M).map Int.cast` is strictly positive definite (hence `PosSemidef`),
with NO separate invertibility proof for `R`! -/
theorem posDef_of_checkCongruenceGershgorinInt {m : ℕ} {M RT : List (List ℤ)}
    (h : checkCongruenceGershgorinInt m M RT = true) :
    ((matOfLists m M).map (Int.cast : ℤ → ℝ)).PosDef := by
  unfold checkCongruenceGershgorinInt at h
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at h
  obtain ⟨⟨⟨hsymB, hRTlen⟩, hRTrows⟩, hCstrict⟩ := h
  have hSymZ : (matOfLists m M).IsSymm := checkSymmInt_sound hsymB
  have hSymR : ((matOfLists m M).map (Int.cast : ℤ → ℝ)).IsSymm := by
    ext i j
    simp only [Matrix.transpose_apply, Matrix.map_apply]
    exact congr_arg (Int.cast : ℤ → ℝ) (congr_fun (congr_fun hSymZ i) j)
  unfold checkSymmInt at hsymB
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hsymB
  obtain ⟨⟨hMlen, hMrows⟩, _⟩ := hsymB
  let RTM := mulTransposeInt RT M
  have hRTMlen : RTM.length = m := by simp [RTM, mulTransposeInt, hRTlen]
  have hRTMrows : ∀ r ∈ RTM, r.length = m := by
    intro r hr
    simp only [RTM, mulTransposeInt, List.mem_map] at hr
    obtain ⟨_, _, rfl⟩ := hr
    simp [hMlen]
  have hRTM_eq : matOfLists m RTM = (matOfLists m RT) * (matOfLists m M)ᵀ :=
    matOfLists_mulTransposeInt hRTlen hMlen hRTrows hMrows
  have hC_eq : matOfLists m (mulTransposeInt RTM RT) =
      (matOfLists m RT) * (matOfLists m M) * (matOfLists m RT)ᵀ := by
    rw [matOfLists_mulTransposeInt hRTMlen hRTlen hRTMrows hRTrows, hRTM_eq, hSymZ]
  -- Extract strict diagonal dominance from `hCstrict`
  have hCpd : ((matOfLists m (mulTransposeInt RTM RT)).map (Int.cast : ℤ → ℝ)).PosDef :=
    posDef_of_checkStrictDiagDomInt hCstrict
  -- Connect to `posDef_of_congruence_strict_diag_dominant` with `R = (matOfLists m RT)ᵀ`
  let Mr : Matrix (Fin m) (Fin m) ℝ := (matOfLists m M).map (Int.cast : ℤ → ℝ)
  let RTr : Matrix (Fin m) (Fin m) ℝ := (matOfLists m RT).map (Int.cast : ℤ → ℝ)
  have hCr : (matOfLists m (mulTransposeInt RTM RT)).map (Int.cast : ℤ → ℝ) =
      RTrᵀᵀ * Mr * RTrᵀ := by
    rw [Matrix.transpose_transpose, hC_eq]
    ext i j
    simp only [Matrix.map_apply, Matrix.mul_apply, Matrix.transpose_apply, Mr, RTr,
      Int.cast_sum, Int.cast_mul]
  -- Use `hCpd` directly via `R = RTrᵀ`
  have hCr' : RTrᵀᵀ * Mr * RTrᵀ = (RTrᵀ)ᵀ * Mr * RTrᵀ := rfl
  -- Pull back strict diagonal dominance directly from `checkStrictDiagDomInt`
  unfold checkStrictDiagDomInt at hCstrict
  simp only [Bool.and_eq_true] at hCstrict
  obtain ⟨hCsymB, hCdomB⟩ := hCstrict
  unfold checkSymmInt at hCsymB
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hCsymB
  obtain ⟨⟨hClen, hCrowLen⟩, _⟩ := hCsymB
  refine posDef_of_congruence_strict_diag_dominant Mr RTrᵀ hSymR fun i => ?_
  have hi : i.val < (mulTransposeInt RTM RT).length := hClen.symm ▸ i.isLt
  have hrow_mem : (mulTransposeInt RTM RT).getD i.val [] ∈ mulTransposeInt RTM RT :=
    getD_mem_of_lt (mulTransposeInt RTM RT) i.val hi []
  have hrow_len : ((mulTransposeInt RTM RT).getD i.val []).length = m := hCrowLen _ hrow_mem
  have ⟨h0, hdom⟩ := checkStrictDiagDomRowsInt_sound 0 (mulTransposeInt RTM RT) hCdomB i.val hi
  simp only [zero_add] at h0 hdom
  have hsum := sumAbsInt_eq_sum m ((mulTransposeInt RTM RT).getD i.val []) (le_of_eq hrow_len)
  have hdomR : (sumAbsInt ((mulTransposeInt RTM RT).getD i.val []) : ℝ) <
      2 * (((mulTransposeInt RTM RT).getD i.val []).getD i.val 0 : ℝ) := by exact_mod_cast hdom
  have h0R : (0 : ℝ) < (((mulTransposeInt RTM RT).getD i.val []).getD i.val 0 : ℝ) := by
    exact_mod_cast h0
  rw [hsum, ← Finset.add_sum_erase _ _ (Finset.mem_univ i), abs_of_pos h0R] at hdomR
  have hentry : ∀ a b : Fin m, (RTrᵀᵀ * Mr * RTrᵀ) a b =
      (((mulTransposeInt RTM RT).getD a.val []).getD b.val 0 : ℝ) := fun a b => by
    have := congr_fun (congr_fun hCr a) b
    simpa [matOfLists] using this.symm
  simp only [hentry]
  linarith

end EMBounds
