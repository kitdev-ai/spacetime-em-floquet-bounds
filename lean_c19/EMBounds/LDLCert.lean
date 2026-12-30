import Mathlib.LinearAlgebra.Matrix.PosDef
import Mathlib.Algebra.Order.Star.Real
import Mathlib.Data.Rat.Cast.Order
import Mathlib.Tactic.Ring
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity

/-!
# Verified Exact Rational and Integer `LDLᵀ` PSD Certificate Checker

This module provides kernel-verified positive-semidefiniteness checkers based on
exact `LDLᵀ` factorizations (zero `sorry`, zero `native_decide`, standard axioms only):

1. **Core rational `LDLᵀ` soundness (`posSemidef_of_ldl_rat`, `quadForm_nonneg_of_ldl_rat`)**:
   If a rational matrix `M : Matrix (Fin m) (Fin m) ℚ` satisfies `M = L * diagonal d * Lᵀ`
   with `∀ i, 0 ≤ d i`, then its real embedding `M.map Rat.cast` is positive semidefinite
   (`∀ z : Fin m → ℝ, 0 ≤ zᵀ M_ℝ z`).
2. **Cleared-denominator integer `LDLᵀ` soundness (`posSemidef_of_ldl_int`)**:
   If `cM * M i j = cLDL * ∑ k, L i k * d k * L j k` over `ℤ` with `0 < cM`, `0 ≤ cLDL`,
   and `∀ k, 0 ≤ d k`, then `M.map Int.cast` is positive semidefinite.
3. **Kernel-friendly list-based checkers (`checkLDLRat`, `checkLDLInt`)**:
   Designed with linear list traversals (zero random `List.get` indexing in the inner loop)
   so `decide` verifies certificates in pure GMP integer arithmetic without `native_decide`.
   Rows of `L` may be stored in truncated lower-triangular form (length `i + 1`).
-/

namespace EMBounds

open Matrix BigOperators

/-! ## Core algebraic `LDLᵀ` soundness theorems -/

/-- Exact rational `LDLᵀ` soundness: if `M = L * diagonal d * Lᵀ` over `ℚ` and `∀ k, 0 ≤ d k`,
then the real-cast matrix `M.map Rat.cast` is `PosSemidef`. -/
theorem posSemidef_of_ldl_rat {m : ℕ}
    (M L : Matrix (Fin m) (Fin m) ℚ) (d : Fin m → ℚ)
    (hfac : ∀ i j : Fin m, M i j = ∑ k : Fin m, L i k * d k * L j k)
    (hd : ∀ k : Fin m, 0 ≤ d k) :
    (M.map (Rat.cast : ℚ → ℝ)).PosSemidef := by
  let Lr : Matrix (Fin m) (Fin m) ℝ := L.map (Rat.cast : ℚ → ℝ)
  let dr : Fin m → ℝ := fun k => (d k : ℝ)
  have hMr : M.map (Rat.cast : ℚ → ℝ) = Lr * Matrix.diagonal dr * Lrᴴ := by
    ext i j
    simp only [Matrix.map_apply, Matrix.mul_apply, Matrix.diagonal_apply,
      Matrix.conjTranspose_apply, star_trivial, Lr, dr]
    rw [hfac i j]
    push_cast
    refine Finset.sum_congr rfl fun k _ => ?_
    simp [Finset.sum_ite_eq', Finset.mem_univ]
  rw [hMr]
  have hD : (Matrix.diagonal dr).PosSemidef :=
    Matrix.PosSemidef.diagonal fun k => by
      change (0 : ℝ) ≤ (d k : ℝ)
      exact_mod_cast hd k
  exact hD.mul_mul_conjTranspose_same Lr

/-- Quadratic-form corollary of `posSemidef_of_ldl_rat`. -/
theorem quadForm_nonneg_of_ldl_rat {m : ℕ}
    (M L : Matrix (Fin m) (Fin m) ℚ) (d : Fin m → ℚ)
    (hfac : ∀ i j : Fin m, M i j = ∑ k : Fin m, L i k * d k * L j k)
    (hd : ∀ k : Fin m, 0 ≤ d k) :
    ∀ z : Fin m → ℝ, 0 ≤ dotProduct z ((M.map (Rat.cast : ℚ → ℝ)) *ᵥ z) := by
  intro z
  simpa using (posSemidef_of_ldl_rat M L d hfac hd).dotProduct_mulVec_nonneg z

/-- Cleared-denominator integer `LDLᵀ` soundness: if `cM * M i j = cLDL * ∑ k, L i k * d k * L j k`
over `ℤ` with `0 < cM`, `0 ≤ cLDL`, and `∀ k, 0 ≤ d k`, then `M.map Int.cast` is `PosSemidef`. -/
theorem posSemidef_of_ldl_int {m : ℕ}
    (cM cLDL : ℤ) (hcM : 0 < cM) (hcLDL : 0 ≤ cLDL)
    (M L : Matrix (Fin m) (Fin m) ℤ) (d : Fin m → ℤ)
    (hfac : ∀ i j : Fin m, cM * M i j = cLDL * ∑ k : Fin m, L i k * d k * L j k)
    (hd : ∀ k : Fin m, 0 ≤ d k) :
    (M.map (Int.cast : ℤ → ℝ)).PosSemidef := by
  let Lr : Matrix (Fin m) (Fin m) ℝ := L.map (Int.cast : ℤ → ℝ)
  let dr : Fin m → ℝ := fun k => (d k : ℝ)
  have hcMr : (0 : ℝ) < (cM : ℝ) := by exact_mod_cast hcM
  have hcLDLr : (0 : ℝ) ≤ (cLDL : ℝ) := by exact_mod_cast hcLDL
  have hMr : M.map (Int.cast : ℤ → ℝ) =
      ((cLDL : ℝ) / (cM : ℝ)) • (Lr * Matrix.diagonal dr * Lrᴴ) := by
    ext i j
    simp only [Matrix.map_apply, Matrix.smul_apply, smul_eq_mul, Matrix.mul_apply,
      Matrix.diagonal_apply, Matrix.conjTranspose_apply, star_trivial, Lr, dr]
    have hcast : (cM : ℝ) * (M i j : ℝ) =
        (cLDL : ℝ) * ∑ k : Fin m, (L i k : ℝ) * (d k : ℝ) * (L j k : ℝ) := by
      exact_mod_cast hfac i j
    have hsum :
        (∑ x : Fin m, (∑ k : Fin m, (L i k : ℝ) * if k = x then (d k : ℝ) else 0) * (L j x : ℝ)) =
        ∑ k : Fin m, (L i k : ℝ) * (d k : ℝ) * (L j k : ℝ) := by
      refine Finset.sum_congr rfl fun k _ => ?_
      simp [Finset.mem_univ]
    rw [hsum]
    have hne : (cM : ℝ) ≠ 0 := ne_of_gt hcMr
    field_simp [hne]
    linarith
  rw [hMr]
  have hD : (Matrix.diagonal dr).PosSemidef :=
    Matrix.PosSemidef.diagonal fun k => by
      change (0 : ℝ) ≤ (d k : ℝ)
      exact_mod_cast hd k
  exact (hD.mul_mul_conjTranspose_same Lr).smul (div_nonneg hcLDLr hcMr.le)

/-- Positive rational rescaling preserves `PosSemidef`: if `M_Q` satisfies
`(denM : ℚ) * M_Q i j = (M_Z i j : ℚ)` with `0 < denM` and `M_Z.map Int.cast` is PSD,
then `M_Q.map Rat.cast` is PSD. -/
theorem posSemidef_rat_of_scaled_int {m : ℕ}
    (denM : ℤ) (hden : 0 < denM)
    (MQ : Matrix (Fin m) (Fin m) ℚ) (MZ : Matrix (Fin m) (Fin m) ℤ)
    (heq : ∀ i j : Fin m, (denM : ℚ) * MQ i j = (MZ i j : ℚ))
    (hPSD : (MZ.map (Int.cast : ℤ → ℝ)).PosSemidef) :
    (MQ.map (Rat.cast : ℚ → ℝ)).PosSemidef := by
  have hdenR : (0 : ℝ) < (denM : ℝ) := by exact_mod_cast hden
  have hMr : MQ.map (Rat.cast : ℚ → ℝ) = ((denM : ℝ)⁻¹) • MZ.map (Int.cast : ℤ → ℝ) := by
    ext i j
    simp only [Matrix.map_apply, Matrix.smul_apply, smul_eq_mul]
    have h1 : (denM : ℝ) * (MQ i j : ℝ) = (MZ i j : ℝ) := by exact_mod_cast heq i j
    have hne : (denM : ℝ) ≠ 0 := ne_of_gt hdenR
    field_simp [hne]
    linarith
  rw [hMr]
  exact hPSD.smul (inv_nonneg.mpr hdenR.le)

/-! ## List-of-lists matrix representation for fast kernel reduction -/

/-- Interpret a list of rows `rows : List (List α)` as a `Matrix (Fin m) (Fin m) α`,
padding out-of-bounds entries with `0`. -/
def matOfLists {α : Type*} [Zero α] (m : ℕ) (rows : List (List α)) : Matrix (Fin m) (Fin m) α :=
  fun i j => (rows.getD i.val []).getD j.val 0

/-- Interpret a list `v : List α` as a vector `Fin m → α`,
padding out-of-bounds entries with `0`. -/
def vecOfList {α : Type*} [Zero α] (m : ℕ) (v : List α) : Fin m → α :=
  fun i => v.getD i.val 0

/-! ### Fast linear-pass `ℤ` checker (`checkLDLInt`) -/

/-- Linear-pass weighted dot product `∑ k, a[k] * d[k] * b[k]` with zero random indexing.
Automatically stops at `min(a.length, b.length, d.length)`, supporting compact
lower-triangular rows of `L`. -/
def weightedDotInt : List ℤ → List ℤ → List ℤ → ℤ
  | a :: as, b :: bs, d :: ds => a * d * b + weightedDotInt as bs ds
  | _, _, _ => 0

lemma weightedDotInt_eq_sum :
    ∀ (m : ℕ) (a b d : List ℤ),
      a.length ≤ m → b.length ≤ m → d.length ≤ m →
      weightedDotInt a b d =
        ∑ k : Fin m, a.getD k.val 0 * d.getD k.val 0 * b.getD k.val 0
  | 0, a, b, d, ha, hb, hd => by
      cases a with
      | nil => simp [weightedDotInt]
      | cons _ _ => simp at ha
  | m + 1, a, b, d, ha, hb, hd => by
      rw [Fin.sum_univ_succ]
      cases a with
      | nil =>
          simp [weightedDotInt]
      | cons x xs =>
          cases b with
          | nil =>
              simp [weightedDotInt]
          | cons y ys =>
              cases d with
              | nil =>
                  simp [weightedDotInt]
              | cons z zs =>
                  simp only [weightedDotInt, List.getD_cons_zero, Fin.val_zero,
                    Fin.val_succ, List.getD_cons_succ]
                  congr 1
                  exact weightedDotInt_eq_sum m xs ys zs
                    (Nat.le_of_succ_le_succ ha)
                    (Nat.le_of_succ_le_succ hb)
                    (Nat.le_of_succ_le_succ hd)

/-- Check one row `mi` of `M` against `li` and all rows `L_all` of `L`. -/
def checkLDLRowInt (cM cLDL : ℤ) (d : List ℤ) (li : List ℤ) :
    List ℤ → List (List ℤ) → Bool
  | mij :: mrest, lj :: lrest =>
      (cM * mij == cLDL * weightedDotInt li lj d) &&
      checkLDLRowInt cM cLDL d li mrest lrest
  | [], [] => true
  | _, _ => false

lemma checkLDLRowInt_sound (cM cLDL : ℤ) (d li : List ℤ) :
    ∀ (mRow : List ℤ) (lRows : List (List ℤ)),
      checkLDLRowInt cM cLDL d li mRow lRows = true →
      mRow.length = lRows.length ∧
      ∀ j : ℕ, j < mRow.length →
        cM * mRow.getD j 0 = cLDL * weightedDotInt li (lRows.getD j []) d
  | [], [], _ => ⟨rfl, fun _ h => (Nat.not_lt_zero _ h).elim⟩
  | [], _ :: _, h => by simp [checkLDLRowInt] at h
  | _ :: _, [], h => by simp [checkLDLRowInt] at h
  | mij :: mrest, lj :: lrest, h => by
      simp only [checkLDLRowInt, Bool.and_eq_true, beq_iff_eq] at h
      obtain ⟨hhead, htail⟩ := h
      obtain ⟨hlen, hrec⟩ := checkLDLRowInt_sound cM cLDL d li mrest lrest htail
      refine ⟨by simp [hlen], fun j hj => ?_⟩
      cases j with
      | zero => simpa using hhead
      | succ j' =>
          simp only [List.getD_cons_succ]
          exact hrec j' (Nat.lt_of_succ_lt_succ hj)

/-- Check all rows of `M` against `L` and `d`. -/
def checkLDLRowsInt (cM cLDL : ℤ) (d : List ℤ) (Lall : List (List ℤ)) :
    List (List ℤ) → List (List ℤ) → Bool
  | mi :: mrest, li :: lrest =>
      checkLDLRowInt cM cLDL d li mi Lall &&
      checkLDLRowsInt cM cLDL d Lall mrest lrest
  | [], [] => true
  | _, _ => false

lemma checkLDLRowsInt_sound (cM cLDL : ℤ) (d : List ℤ) (Lall : List (List ℤ)) :
    ∀ (mRows lRows : List (List ℤ)),
      checkLDLRowsInt cM cLDL d Lall mRows lRows = true →
      mRows.length = lRows.length ∧
      ∀ i : ℕ, i < mRows.length →
        (mRows.getD i []).length = Lall.length ∧
        ∀ j : ℕ, j < Lall.length →
          cM * (mRows.getD i []).getD j 0 =
            cLDL * weightedDotInt (lRows.getD i []) (Lall.getD j []) d
  | [], [], _ => ⟨rfl, fun _ h => (Nat.not_lt_zero _ h).elim⟩
  | [], _ :: _, h => by simp [checkLDLRowsInt] at h
  | _ :: _, [], h => by simp [checkLDLRowsInt] at h
  | mi :: mrest, li :: lrest, h => by
      simp only [checkLDLRowsInt, Bool.and_eq_true] at h
      obtain ⟨hrow, hrest⟩ := h
      obtain ⟨hrowLen, hrowAll⟩ := checkLDLRowInt_sound cM cLDL d li mi Lall hrow
      obtain ⟨hlen, hrec⟩ := checkLDLRowsInt_sound cM cLDL d Lall mrest lrest hrest
      refine ⟨by simp [hlen], fun i hi => ?_⟩
      cases i with
      | zero =>
          simp only [List.getD_cons_zero]
          refine ⟨hrowLen, fun j hj => hrowAll j (hrowLen ▸ hj)⟩
      | succ i' =>
          simp only [List.getD_cons_succ]
          exact hrec i' (Nat.lt_of_succ_lt_succ hi)

/-- Computable kernel-friendly checker for a cleared-denominator integer `LDLᵀ` certificate:
verifies `0 < cM`, `0 ≤ cLDL`, `d ≥ 0`, dimension consistency, and
`cM * M = cLDL * L * diag(d) * Lᵀ` with zero random indexing. -/
def checkLDLInt (m : ℕ) (cM cLDL : ℤ)
    (M L : List (List ℤ)) (d : List ℤ) : Bool :=
  decide (0 < cM) && decide (0 ≤ cLDL) &&
  (M.length == m) && (L.length == m) && (d.length == m) &&
  L.all (fun row => decide (row.length ≤ m)) &&
  d.all (fun x => decide (0 ≤ x)) &&
  checkLDLRowsInt cM cLDL d L M L

lemma list_getD_eq_getElem {α : Type*} :
    ∀ (xs : List α) (i : ℕ) (hi : i < xs.length) (d : α),
      xs.getD i d = xs[i]
  | [], _, hi, _ => (Nat.not_lt_zero _ hi).elim
  | _ :: _, 0, _, _ => rfl
  | _ :: xs, i + 1, hi, d => list_getD_eq_getElem xs i (Nat.lt_of_succ_lt_succ hi) d

lemma getD_mem_of_lt {α : Type*} (xs : List α) (i : ℕ) (hi : i < xs.length) (d : α) :
    xs.getD i d ∈ xs := by
  rw [list_getD_eq_getElem xs i hi d]
  exact List.getElem_mem hi

/-- **Soundness of `checkLDLInt`**: if `checkLDLInt m cM cLDL M L d = true` (proved by `decide`),
then `(matOfLists m M).map Int.cast` is positive semidefinite! -/
theorem posSemidef_of_checkLDLInt {m : ℕ} {cM cLDL : ℤ}
    {M L : List (List ℤ)} {d : List ℤ}
    (h : checkLDLInt m cM cLDL M L d = true) :
    ((matOfLists m M).map (Int.cast : ℤ → ℝ)).PosSemidef := by
  unfold checkLDLInt at h
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq, List.all_eq_true] at h
  obtain ⟨⟨⟨⟨⟨⟨⟨hcM, hcLDL⟩, hMlen⟩, hLlen⟩, hdlen⟩, hLrows⟩, hdnonneg⟩, hrows⟩ := h
  have hsound := (checkLDLRowsInt_sound cM cLDL d L M L hrows).2
  refine posSemidef_of_ldl_int cM cLDL hcM hcLDL
    (matOfLists m M) (matOfLists m L) (vecOfList m d) ?_ ?_
  · intro i j
    have hiM : i.val < M.length := hMlen.symm ▸ i.isLt
    have hiL : i.val < L.length := hLlen.symm ▸ i.isLt
    have hjL : j.val < L.length := hLlen.symm ▸ j.isLt
    have hEntry := (hsound i.val hiM).2 j.val hjL
    have hliLen : (L.getD i.val []).length ≤ m :=
      hLrows (L.getD i.val []) (getD_mem_of_lt L i.val hiL [])
    have hljLen : (L.getD j.val []).length ≤ m :=
      hLrows (L.getD j.val []) (getD_mem_of_lt L j.val hjL [])
    have hdot := weightedDotInt_eq_sum m (L.getD i.val []) (L.getD j.val []) d
      hliLen hljLen (le_of_eq hdlen)
    simpa only [matOfLists, vecOfList, hdot] using hEntry
  · intro k
    have hk : k.val < d.length := hdlen.symm ▸ k.isLt
    exact hdnonneg (d.getD k.val 0) (getD_mem_of_lt d k.val hk 0)

/-- Quadratic-form corollary of `posSemidef_of_checkLDLInt`. -/
theorem quadForm_nonneg_of_checkLDLInt {m : ℕ} {cM cLDL : ℤ}
    {M L : List (List ℤ)} {d : List ℤ}
    (h : checkLDLInt m cM cLDL M L d = true) :
    ∀ z : Fin m → ℝ, 0 ≤ dotProduct z (((matOfLists m M).map (Int.cast : ℤ → ℝ)) *ᵥ z) := by
  intro z
  simpa using (posSemidef_of_checkLDLInt h).dotProduct_mulVec_nonneg z

/-! ### Direct rational `ℚ` checker (`checkLDLRat`) -/

/-- Linear-pass weighted dot product over `ℚ` with zero random indexing. -/
def weightedDotRat : List ℚ → List ℚ → List ℚ → ℚ
  | a :: as, b :: bs, d :: ds => a * d * b + weightedDotRat as bs ds
  | _, _, _ => 0

lemma weightedDotRat_eq_sum :
    ∀ (m : ℕ) (a b d : List ℚ),
      a.length ≤ m → b.length ≤ m → d.length ≤ m →
      weightedDotRat a b d =
        ∑ k : Fin m, a.getD k.val 0 * d.getD k.val 0 * b.getD k.val 0
  | 0, a, b, d, ha, hb, hd => by
      cases a with
      | nil => simp [weightedDotRat]
      | cons _ _ => simp at ha
  | m + 1, a, b, d, ha, hb, hd => by
      rw [Fin.sum_univ_succ]
      cases a with
      | nil => simp [weightedDotRat]
      | cons x xs =>
          cases b with
          | nil => simp [weightedDotRat]
          | cons y ys =>
              cases d with
              | nil => simp [weightedDotRat]
              | cons z zs =>
                  simp only [weightedDotRat, List.getD_cons_zero, Fin.val_zero,
                    Fin.val_succ, List.getD_cons_succ]
                  congr 1
                  exact weightedDotRat_eq_sum m xs ys zs
                    (Nat.le_of_succ_le_succ ha)
                    (Nat.le_of_succ_le_succ hb)
                    (Nat.le_of_succ_le_succ hd)

def checkLDLRowRat (d : List ℚ) (li : List ℚ) :
    List ℚ → List (List ℚ) → Bool
  | mij :: mrest, lj :: lrest =>
      (mij == weightedDotRat li lj d) &&
      checkLDLRowRat d li mrest lrest
  | [], [] => true
  | _, _ => false

lemma checkLDLRowRat_sound (d li : List ℚ) :
    ∀ (mRow : List ℚ) (lRows : List (List ℚ)),
      checkLDLRowRat d li mRow lRows = true →
      mRow.length = lRows.length ∧
      ∀ j : ℕ, j < mRow.length →
        mRow.getD j 0 = weightedDotRat li (lRows.getD j []) d
  | [], [], _ => ⟨rfl, fun _ h => (Nat.not_lt_zero _ h).elim⟩
  | [], _ :: _, h => by simp [checkLDLRowRat] at h
  | _ :: _, [], h => by simp [checkLDLRowRat] at h
  | mij :: mrest, lj :: lrest, h => by
      simp only [checkLDLRowRat, Bool.and_eq_true, beq_iff_eq] at h
      obtain ⟨hhead, htail⟩ := h
      obtain ⟨hlen, hrec⟩ := checkLDLRowRat_sound d li mrest lrest htail
      refine ⟨by simp [hlen], fun j hj => ?_⟩
      cases j with
      | zero => simpa using hhead
      | succ j' =>
          simp only [List.getD_cons_succ]
          exact hrec j' (Nat.lt_of_succ_lt_succ hj)

def checkLDLRowsRat (d : List ℚ) (Lall : List (List ℚ)) :
    List (List ℚ) → List (List ℚ) → Bool
  | mi :: mrest, li :: lrest =>
      checkLDLRowRat d li mi Lall &&
      checkLDLRowsRat d Lall mrest lrest
  | [], [] => true
  | _, _ => false

lemma checkLDLRowsRat_sound (d : List ℚ) (Lall : List (List ℚ)) :
    ∀ (mRows lRows : List (List ℚ)),
      checkLDLRowsRat d Lall mRows lRows = true →
      mRows.length = lRows.length ∧
      ∀ i : ℕ, i < mRows.length →
        (mRows.getD i []).length = Lall.length ∧
        ∀ j : ℕ, j < Lall.length →
          (mRows.getD i []).getD j 0 = weightedDotRat (lRows.getD i []) (Lall.getD j []) d
  | [], [], _ => ⟨rfl, fun _ h => (Nat.not_lt_zero _ h).elim⟩
  | [], _ :: _, h => by simp [checkLDLRowsRat] at h
  | _ :: _, [], h => by simp [checkLDLRowsRat] at h
  | mi :: mrest, li :: lrest, h => by
      simp only [checkLDLRowsRat, Bool.and_eq_true] at h
      obtain ⟨hrow, hrest⟩ := h
      obtain ⟨hrowLen, hrowAll⟩ := checkLDLRowRat_sound d li mi Lall hrow
      obtain ⟨hlen, hrec⟩ := checkLDLRowsRat_sound d Lall mrest lrest hrest
      refine ⟨by simp [hlen], fun i hi => ?_⟩
      cases i with
      | zero =>
          simp only [List.getD_cons_zero]
          refine ⟨hrowLen, fun j hj => hrowAll j (hrowLen ▸ hj)⟩
      | succ i' =>
          simp only [List.getD_cons_succ]
          exact hrec i' (Nat.lt_of_succ_lt_succ hi)

/-- Direct rational `LDLᵀ` checker (`decide`-friendly, zero `native_decide`). -/
def checkLDLRat (m : ℕ) (M L : List (List ℚ)) (d : List ℚ) : Bool :=
  (M.length == m) && (L.length == m) && (d.length == m) &&
  L.all (fun row => decide (row.length ≤ m)) &&
  d.all (fun x => decide (0 ≤ x)) &&
  checkLDLRowsRat d L M L

/-- **Soundness of `checkLDLRat`**: if `checkLDLRat m M L d = true` (proved by `decide`),
then `(matOfLists m M).map Rat.cast` is positive semidefinite! -/
theorem posSemidef_of_checkLDLRat {m : ℕ}
    {M L : List (List ℚ)} {d : List ℚ}
    (h : checkLDLRat m M L d = true) :
    ((matOfLists m M).map (Rat.cast : ℚ → ℝ)).PosSemidef := by
  unfold checkLDLRat at h
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq, List.all_eq_true] at h
  obtain ⟨⟨⟨⟨⟨hMlen, hLlen⟩, hdlen⟩, hLrows⟩, hdnonneg⟩, hrows⟩ := h
  have hsound := (checkLDLRowsRat_sound d L M L hrows).2
  refine posSemidef_of_ldl_rat (matOfLists m M) (matOfLists m L) (vecOfList m d) ?_ ?_
  · intro i j
    have hiM : i.val < M.length := hMlen.symm ▸ i.isLt
    have hiL : i.val < L.length := hLlen.symm ▸ i.isLt
    have hjL : j.val < L.length := hLlen.symm ▸ j.isLt
    have hEntry := (hsound i.val hiM).2 j.val hjL
    have hliLen : (L.getD i.val []).length ≤ m :=
      hLrows (L.getD i.val []) (getD_mem_of_lt L i.val hiL [])
    have hljLen : (L.getD j.val []).length ≤ m :=
      hLrows (L.getD j.val []) (getD_mem_of_lt L j.val hjL [])
    have hdot := weightedDotRat_eq_sum m (L.getD i.val []) (L.getD j.val []) d
      hliLen hljLen (le_of_eq hdlen)
    simpa only [matOfLists, vecOfList, hdot] using hEntry
  · intro k
    have hk : k.val < d.length := hdlen.symm ▸ k.isLt
    exact hdnonneg (d.getD k.val 0) (getD_mem_of_lt d k.val hk 0)

end EMBounds
