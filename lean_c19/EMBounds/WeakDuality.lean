import Mathlib.LinearAlgebra.Matrix.PosDef
import Mathlib.Analysis.Complex.Basic
import Mathlib.Algebra.Order.Star.Real
import Mathlib.Tactic.Ring
import Mathlib.Tactic.Linarith

/-!
# Quadratic Conservation-Law QCQP Weak Duality & Complex-to-Real Embedding

This module formalizes the finite-dimensional Lagrange weak-duality engine underlying
computational electromagnetic and photonic performance bounds (Kuang–Miller 2020,
Chao et al. 2022, `dolphindes`, Miller–Monticone 2026):

1. **Real QCQP weak duality (`weak_duality_general`, `weak_duality_eq`, `weak_duality_le`,
   `weak_duality_fin`)**: Given an objective quadratic form `f(x) = xᵀ Q₀ x + 2 b₀ᵀ x + c₀`
   and a finite family of quadratic conservation laws `g_k(x) = xᵀ Q_k x + 2 b_kᵀ x + c_k = 0`
   (or `≤ 0`), any dual multipliers `φ` and scalar `t` whose homogeneous `(n+1)×(n+1)`
   Lagrangian certificate matrix
   ```
   M(φ, t) = [  A(φ)    -v(φ)   ]
             [ -v(φ)ᵀ   t - s(φ) ]
   ```
   is positive semidefinite certify `f(x) ≤ t` for every feasible vector `x`.
2. **Schur-complement form (`weak_duality_schur`)**: When `A(φ)` is positive definite,
   `f(x) ≤ s(φ) + v(φ)ᵀ A(φ)⁻¹ v(φ)`.
3. **Complex-to-real embedding (`realifyVecEquiv`, `realifyMat`, `re_quadForm_eq`,
   `complex_weak_duality_eq`)**: Lossless realification of `ℂ^N` Hermitian quadratic forms
   `Re(pᴴ H p)` and linear terms `Re(bᴴ p)` to `ℝ^(2N)` symmetric quadratic forms.
-/

namespace EMBounds

open Matrix BigOperators

/-! ## Real quadratic forms and QCQP problems -/

/-- A real quadratic form `f(x) = xᵀ Q x + 2 bᵀ x + c` on `n → ℝ`. -/
structure RealQuadForm (n : Type*) where
  Q : Matrix n n ℝ
  b : n → ℝ
  c : ℝ

namespace RealQuadForm

variable {n : Type*} [Fintype n]

/-- Evaluate a real quadratic form at `x : n → ℝ`. -/
def eval (q : RealQuadForm n) (x : n → ℝ) : ℝ :=
  dotProduct x (q.Q *ᵥ x) + 2 * dotProduct q.b x + q.c

end RealQuadForm

/-- A finite-dimensional real quadratically constrained quadratic program (QCQP)
consisting of an objective quadratic form and a finite family of constraint forms. -/
structure RealQCQP (n ι : Type*) where
  obj : RealQuadForm n
  con : ι → RealQuadForm n

namespace RealQCQP

section Defs

variable {n ι : Type*} [Fintype ι]

/-- Dual quadratic matrix `A(φ) = ∑ k, φ k • Q_k - Q₀`. -/
def dualA (P : RealQCQP n ι) (φ : ι → ℝ) : Matrix n n ℝ :=
  (∑ k : ι, φ k • (P.con k).Q) - P.obj.Q

/-- Dual linear vector `v(φ) = b₀ - ∑ k, φ k • b_k`. -/
def dualV (P : RealQCQP n ι) (φ : ι → ℝ) : n → ℝ :=
  P.obj.b - ∑ k : ι, φ k • (P.con k).b

/-- Dual constant term `s(φ) = c₀ - ∑ k, φ k * c_k`. -/
def dualS (P : RealQCQP n ι) (φ : ι → ℝ) : ℝ :=
  P.obj.c - ∑ k : ι, φ k * (P.con k).c

/-- The homogeneous `(n ⊕ Unit) × (n ⊕ Unit)` Lagrangian certificate block matrix
```
  [  A(φ)    -v(φ)   ]
  [ -v(φ)ᵀ   t - s(φ) ]
```
-/
def certMatrix (P : RealQCQP n ι) (φ : ι → ℝ) (t : ℝ) :
    Matrix (n ⊕ Unit) (n ⊕ Unit) ℝ :=
  Matrix.fromBlocks
    (P.dualA φ)
    (Matrix.of fun i _ => -(P.dualV φ i))
    (Matrix.of fun _ j => -(P.dualV φ j))
    (Matrix.of fun _ _ => t - P.dualS φ)

lemma dualA_isSymm (P : RealQCQP n ι) (φ : ι → ℝ)
    (h0 : P.obj.Q.IsSymm) (hk : ∀ k, (P.con k).Q.IsSymm) :
    (P.dualA φ).IsSymm := by
  unfold dualA
  rw [Matrix.IsSymm, Matrix.transpose_sub, Matrix.transpose_sum, h0]
  congr 1
  refine Finset.sum_congr rfl fun k _ => ?_
  rw [Matrix.transpose_smul, hk k]

lemma certMatrix_isSymm (P : RealQCQP n ι) (φ : ι → ℝ) (t : ℝ)
    (h0 : P.obj.Q.IsSymm) (hk : ∀ k, (P.con k).Q.IsSymm) :
    (P.certMatrix φ t).IsSymm := by
  unfold certMatrix
  rw [Matrix.IsSymm, Matrix.fromBlocks_transpose, P.dualA_isSymm φ h0 hk]
  rfl

end Defs

section Theorems

variable {n ι : Type*} [Fintype n] [Fintype ι]

/-- Core algebraic identity: evaluating the homogeneous certificate matrix on `(x, 1)`
recovers `t - f(x) + ∑ k, φ k * g_k(x)`. -/
theorem certMatrix_quad_form (P : RealQCQP n ι) (φ : ι → ℝ) (t : ℝ) (x : n → ℝ) :
    let z : n ⊕ Unit → ℝ := Sum.elim x (fun _ => 1)
    dotProduct z (P.certMatrix φ t *ᵥ z) =
      t - P.obj.eval x + ∑ k : ι, φ k * (P.con k).eval x := by
  intro z
  have hmul :
      dotProduct z (P.certMatrix φ t *ᵥ z) =
        dotProduct x (P.dualA φ *ᵥ x) - 2 * dotProduct (P.dualV φ) x + (t - P.dualS φ) := by
    have hcomm : ∑ i : n, x i * P.dualV φ i = ∑ i : n, P.dualV φ i * x i :=
      Finset.sum_congr rfl fun i _ => mul_comm _ _
    simp only [z, certMatrix, dotProduct, mulVec, Fintype.sum_sum_type, Fintype.sum_unique,
      Sum.elim_inl, Sum.elim_inr, Matrix.fromBlocks_apply₁₁, Matrix.fromBlocks_apply₁₂,
      Matrix.fromBlocks_apply₂₁, Matrix.fromBlocks_apply₂₂, Matrix.of_apply, mul_one, one_mul,
      mul_add, Finset.sum_add_distrib, neg_mul, mul_neg, Finset.sum_neg_distrib]
    rw [hcomm]
    ring
  rw [hmul]
  have hQ :
      dotProduct x (P.dualA φ *ᵥ x) =
        (∑ k : ι, φ k * dotProduct x ((P.con k).Q *ᵥ x)) - dotProduct x (P.obj.Q *ᵥ x) := by
    simp only [dualA, Matrix.sub_mulVec, dotProduct_sub, Matrix.sum_mulVec, dotProduct_sum,
      Matrix.smul_mulVec, dotProduct_smul, smul_eq_mul]
  have hV :
      dotProduct (P.dualV φ) x =
        dotProduct P.obj.b x - ∑ k : ι, φ k * dotProduct (P.con k).b x := by
    simp only [dualV, sub_dotProduct, sum_dotProduct, smul_dotProduct, smul_eq_mul]
  rw [hQ, hV]
  unfold RealQuadForm.eval dualS
  simp only [mul_add, Finset.sum_add_distrib]
  have h2 : ∑ k : ι, φ k * (2 * dotProduct (P.con k).b x) =
      2 * ∑ k : ι, φ k * dotProduct (P.con k).b x := by
    rw [Finset.mul_sum]
    refine Finset.sum_congr rfl fun k _ => by ring
  rw [h2]
  ring

/-- **General QCQP weak duality**: if the certificate matrix has nonnegative quadratic form
and every constraint satisfies `φ k * g_k(x) ≤ 0` (covering equalities `g_k(x) = 0` with
unrestricted `φ k`, inequalities `g_k(x) ≤ 0` with `φ k ≥ 0`, and `g_k(x) ≥ 0` with `φ k ≤ 0`),
then `f(x) ≤ t`. -/
theorem weak_duality_general (P : RealQCQP n ι) (φ : ι → ℝ) (t : ℝ)
    (hPSD : ∀ z : n ⊕ Unit → ℝ, 0 ≤ dotProduct z (P.certMatrix φ t *ᵥ z))
    (x : n → ℝ) (hfeas : ∀ k : ι, φ k * (P.con k).eval x ≤ 0) :
    P.obj.eval x ≤ t := by
  have hz := hPSD (Sum.elim x (fun _ => 1))
  rw [P.certMatrix_quad_form φ t x] at hz
  have hsum : ∑ k : ι, φ k * (P.con k).eval x ≤ 0 :=
    Finset.sum_nonpos fun k _ => hfeas k
  linarith

/-- **Equality-constrained QCQP weak duality** using `Matrix.PosSemidef`. -/
theorem weak_duality_eq (P : RealQCQP n ι) (φ : ι → ℝ) (t : ℝ)
    (hPSD : (P.certMatrix φ t).PosSemidef)
    (x : n → ℝ) (hfeas : ∀ k : ι, (P.con k).eval x = 0) :
    P.obj.eval x ≤ t := by
  refine P.weak_duality_general φ t (fun z => ?_) x (fun k => by rw [hfeas k, mul_zero])
  simpa using hPSD.dotProduct_mulVec_nonneg z

/-- **Inequality-constrained QCQP weak duality** (`g_k(x) ≤ 0`, `φ_k ≥ 0`) using `PosSemidef`. -/
theorem weak_duality_le (P : RealQCQP n ι) (φ : ι → ℝ) (t : ℝ)
    (hφ : ∀ k : ι, 0 ≤ φ k)
    (hPSD : (P.certMatrix φ t).PosSemidef)
    (x : n → ℝ) (hfeas : ∀ k : ι, (P.con k).eval x ≤ 0) :
    P.obj.eval x ≤ t := by
  refine P.weak_duality_general φ t (fun z => ?_) x
    (fun k => mul_nonpos_of_nonneg_of_nonpos (hφ k) (hfeas k))
  simpa using hPSD.dotProduct_mulVec_nonneg z

/-- **Schur-complement dual bound**: whenever `A(φ)` is positive definite, every feasible `x`
satisfies `f(x) ≤ s(φ) + v(φ)ᵀ A(φ)⁻¹ v(φ)`. -/
theorem weak_duality_schur [DecidableEq n] (P : RealQCQP n ι) (φ : ι → ℝ)
    (hA : (P.dualA φ).PosDef)
    (x : n → ℝ) (hfeas : ∀ k : ι, φ k * (P.con k).eval x ≤ 0) :
    P.obj.eval x ≤ P.dualS φ + dotProduct (P.dualV φ) ((P.dualA φ)⁻¹ *ᵥ P.dualV φ) := by
  set t := P.dualS φ + dotProduct (P.dualV φ) ((P.dualA φ)⁻¹ *ᵥ P.dualV φ)
  refine P.weak_duality_general φ t (fun z => ?_) x hfeas
  have hM : (P.certMatrix φ t).PosSemidef := by
    have : Invertible (P.dualA φ) := hA.isUnit.invertible
    unfold certMatrix
    have hB : (Matrix.of fun (_ : Unit) j => -(P.dualV φ j)) =
        (Matrix.of fun i (_ : Unit) => -(P.dualV φ i))ᴴ := by
      ext _ j; simp [Matrix.conjTranspose_apply]
    rw [hB, Matrix.PosDef.fromBlocks₁₁ _ _ hA]
    have hschur :
        (Matrix.of fun (_ _ : Unit) => t - P.dualS φ) -
          (Matrix.of fun i (_ : Unit) => -(P.dualV φ i))ᴴ * (P.dualA φ)⁻¹ *
            (Matrix.of fun i (_ : Unit) => -(P.dualV φ i)) = 0 := by
      ext a b
      simp only [Matrix.sub_apply, Matrix.of_apply, Matrix.zero_apply, Matrix.mul_apply,
        Matrix.conjTranspose_apply, star_trivial, neg_mul, mul_neg, Finset.sum_neg_distrib,
        neg_neg, t]
      have hdot :
          dotProduct (P.dualV φ) ((P.dualA φ)⁻¹ *ᵥ P.dualV φ) =
            ∑ x_1 : n, (∑ x_2 : n, P.dualV φ x_2 * (P.dualA φ)⁻¹ x_2 x_1) * P.dualV φ x_1 := by
        simp only [dotProduct, mulVec, Finset.mul_sum, Finset.sum_mul]
        rw [Finset.sum_comm]
        refine Finset.sum_congr rfl fun j _ => Finset.sum_congr rfl fun i _ => by ring
      linarith
    rw [hschur]
    exact Matrix.PosSemidef.zero
  simpa using hM.dotProduct_mulVec_nonneg z

end Theorems

end RealQCQP

/-! ## `Fin (n + 1)` indexing for concrete exported certificates -/

/-- Canonical equivalence `Fin n ⊕ Unit ≃ Fin (n + 1)` sending `inl i ↦ castSucc i`
and `inr () ↦ last n`. -/
def finSumUnitEquiv (n : ℕ) : Fin n ⊕ Unit ≃ Fin (n + 1) where
  toFun
    | Sum.inl i => i.castSucc
    | Sum.inr () => Fin.last n
  invFun := Fin.lastCases (Sum.inr ()) Sum.inl
  left_inv x := by
    cases x with
    | inl i => simp
    | inr u => cases u; simp
  right_inv i := by
    refine Fin.lastCases ?_ ?_ i <;> simp

/-- The homogeneous `(n + 1) × (n + 1)` certificate matrix indexed by `Fin (n + 1)`. -/
def RealQCQP.certMatrixFin {n : ℕ} {ι : Type*} [Fintype ι]
    (P : RealQCQP (Fin n) ι) (φ : ι → ℝ) (t : ℝ) : Matrix (Fin (n + 1)) (Fin (n + 1)) ℝ :=
  (P.certMatrix φ t).submatrix (finSumUnitEquiv n).symm (finSumUnitEquiv n).symm

/-- Entrywise characterization of `certMatrixFin`. -/
lemma RealQCQP.certMatrixFin_apply_castSucc_castSucc {n : ℕ} {ι : Type*} [Fintype ι]
    (P : RealQCQP (Fin n) ι) (φ : ι → ℝ) (t : ℝ) (i j : Fin n) :
    P.certMatrixFin φ t i.castSucc j.castSucc = P.dualA φ i j := by
  simp [certMatrixFin, certMatrix, finSumUnitEquiv]

lemma RealQCQP.certMatrixFin_apply_castSucc_last {n : ℕ} {ι : Type*} [Fintype ι]
    (P : RealQCQP (Fin n) ι) (φ : ι → ℝ) (t : ℝ) (i : Fin n) :
    P.certMatrixFin φ t i.castSucc (Fin.last n) = -(P.dualV φ i) := by
  simp [certMatrixFin, certMatrix, finSumUnitEquiv]

lemma RealQCQP.certMatrixFin_apply_last_castSucc {n : ℕ} {ι : Type*} [Fintype ι]
    (P : RealQCQP (Fin n) ι) (φ : ι → ℝ) (t : ℝ) (j : Fin n) :
    P.certMatrixFin φ t (Fin.last n) j.castSucc = -(P.dualV φ j) := by
  simp [certMatrixFin, certMatrix, finSumUnitEquiv]

lemma RealQCQP.certMatrixFin_apply_last_last {n : ℕ} {ι : Type*} [Fintype ι]
    (P : RealQCQP (Fin n) ι) (φ : ι → ℝ) (t : ℝ) :
    P.certMatrixFin φ t (Fin.last n) (Fin.last n) = t - P.dualS φ := by
  simp [certMatrixFin, certMatrix, finSumUnitEquiv]

/-- **Concrete `Fin (n + 1)` weak duality**: if the `(n+1)×(n+1)` certificate matrix
`certMatrixFin` is positive semidefinite (e.g., certified by `LDLCert` or `GershgorinCert`),
then every feasible `x : Fin n → ℝ` satisfies `f(x) ≤ t`. -/
theorem RealQCQP.weak_duality_fin {n : ℕ} {ι : Type*} [Fintype ι]
    (P : RealQCQP (Fin n) ι) (φ : ι → ℝ) (t : ℝ)
    (hPSD : ∀ w : Fin (n + 1) → ℝ, 0 ≤ dotProduct w (P.certMatrixFin φ t *ᵥ w))
    (x : Fin n → ℝ) (hfeas : ∀ k : ι, φ k * (P.con k).eval x ≤ 0) :
    P.obj.eval x ≤ t := by
  refine P.weak_duality_general φ t (fun z => ?_) x hfeas
  let e := finSumUnitEquiv n
  let w : Fin (n + 1) → ℝ := z ∘ e.symm
  have hw : dotProduct w (P.certMatrixFin φ t *ᵥ w) = dotProduct z (P.certMatrix φ t *ᵥ z) := by
    simp only [dotProduct, mulVec, RealQCQP.certMatrixFin, Matrix.submatrix_apply, w,
      Function.comp_apply]
    rw [← e.symm.sum_comp]
    refine Finset.sum_congr rfl fun i _ => ?_
    congr 1
    rw [← e.symm.sum_comp]
  rw [← hw]
  exact hPSD w

/-! ## Lossless Complex-to-Real Embedding (`ℂ^N ≃ₗ[ℝ] ℝ^(N ⊕ N)`) -/

section ComplexEmbedding

private lemma complex_re_sum {α : Type*} (s : Finset α) (f : α → ℂ) :
    (∑ i ∈ s, f i).re = ∑ i ∈ s, (f i).re :=
  map_sum Complex.reAddGroupHom f s

private lemma complex_im_sum {α : Type*} (s : Finset α) (f : α → ℂ) :
    (∑ i ∈ s, f i).im = ∑ i ∈ s, (f i).im :=
  map_sum Complex.imAddGroupHom f s

/-- Realification of a complex vector `x : n → ℂ` as `(Re x, Im x) : n ⊕ n → ℝ`. -/
def realifyVec {n : Type*} (x : n → ℂ) : n ⊕ n → ℝ :=
  Sum.elim (fun i => (x i).re) (fun i => (x i).im)

/-- Inverse of `realifyVec`: reassemble `(u, v) : n ⊕ n → ℝ` into `u + i v : n → ℂ`. -/
def complexifyVec {n : Type*} (y : n ⊕ n → ℝ) : n → ℂ :=
  fun i => ⟨y (Sum.inl i), y (Sum.inr i)⟩

/-- `realifyVec` is an `ℝ`-linear equivalence between `n → ℂ` and `n ⊕ n → ℝ`
(zero information loss). -/
def realifyVecEquiv (n : Type*) : (n → ℂ) ≃ₗ[ℝ] (n ⊕ n → ℝ) where
  toFun := realifyVec
  invFun := complexifyVec
  map_add' x y := by
    ext s; cases s <;> simp [realifyVec]
  map_smul' r x := by
    ext s; cases s <;> simp [realifyVec]
  left_inv x := by
    ext i; rfl
  right_inv y := by
    ext s; cases s <;> rfl

/-- Realification of a complex matrix `H = R + i I` as the `2N × 2N` block matrix
```
  [ R  -I ]
  [ I   R ]
```
-/
def realifyMat {n : Type*} (H : Matrix n n ℂ) : Matrix (n ⊕ n) (n ⊕ n) ℝ :=
  Matrix.fromBlocks
    (H.map Complex.re)
    (-(H.map Complex.im))
    (H.map Complex.im)
    (H.map Complex.re)

/-- If `H` is Hermitian (`Hᴴ = H`), then `realifyMat H` is real symmetric. -/
theorem realifyMat_isSymm_of_isHermitian {n : Type*} {H : Matrix n n ℂ} (hH : H.IsHermitian) :
    (realifyMat H).IsSymm := by
  have hre : ∀ i j, (H j i).re = (H i j).re := fun i j => by
    have hij := congr_fun (congr_fun hH i) j
    simpa [Matrix.conjTranspose_apply] using congr_arg Complex.re hij
  have him : ∀ i j, (H j i).im = -(H i j).im := fun i j => by
    have hij := congr_fun (congr_fun hH i) j
    have h1 : -(H j i).im = (H i j).im := by
      simpa [Matrix.conjTranspose_apply] using congr_arg Complex.im hij
    linarith
  unfold realifyMat
  rw [Matrix.IsSymm, Matrix.fromBlocks_transpose]
  congr 1
  · ext i j; exact hre i j
  · ext i j
    simp only [Matrix.transpose_apply, Matrix.neg_apply, Matrix.map_apply]
    exact him i j
  · ext i j
    simp only [Matrix.transpose_apply, Matrix.neg_apply, Matrix.map_apply]
    rw [him i j, neg_neg]
  · ext i j; exact hre i j

variable {n : Type*} [Fintype n]

/-- Exact realification of the Hermitian linear term `Re(bᴴ x)`. -/
theorem re_dotProduct_conj_eq (b x : n → ℂ) :
    (dotProduct (star b) x).re = dotProduct (realifyVec b) (realifyVec x) := by
  unfold dotProduct
  rw [complex_re_sum, Fintype.sum_sum_type, ← Finset.sum_add_distrib]
  refine Finset.sum_congr rfl fun i _ => ?_
  simp only [Pi.star_apply, Complex.star_def, Complex.mul_re, Complex.conj_re, Complex.conj_im,
    realifyVec, Sum.elim_inl, Sum.elim_inr]
  ring

/-- Exact realification of the imaginary linear term `Im(bᴴ x) = Re((i b)ᴴ x)`. -/
theorem im_dotProduct_conj_eq (b x : n → ℂ) :
    (dotProduct (star b) x).im = dotProduct (realifyVec (Complex.I • b)) (realifyVec x) := by
  rw [← re_dotProduct_conj_eq]
  unfold dotProduct
  rw [complex_im_sum, complex_re_sum]
  refine Finset.sum_congr rfl fun i _ => ?_
  simp only [Pi.star_apply, Pi.smul_apply, smul_eq_mul, Complex.star_def, map_mul,
    Complex.conj_I, Complex.mul_re, Complex.mul_im, Complex.neg_re, Complex.neg_im,
    Complex.I_re, Complex.I_im, Complex.conj_re, Complex.conj_im]
  ring

/-- **Complex-to-real quadratic form lemma**: for ANY complex matrix `H` and vector `x`,
`Re(xᴴ H x) = realifyVec(x)ᵀ (realifyMat H) realifyVec(x)` with zero information loss. -/
theorem re_quadForm_eq (H : Matrix n n ℂ) (x : n → ℂ) :
    (dotProduct (star x) (H *ᵥ x)).re =
      dotProduct (realifyVec x) (realifyMat H *ᵥ realifyVec x) := by
  have hlhs :
      (dotProduct (star x) (H *ᵥ x)).re =
        ∑ i : n, ∑ j : n,
          ((x i).re * (H i j).re * (x j).re - (x i).re * (H i j).im * (x j).im +
           (x i).im * (H i j).im * (x j).re + (x i).im * (H i j).re * (x j).im) := by
    simp only [dotProduct, mulVec]
    rw [complex_re_sum]
    refine Finset.sum_congr rfl fun i _ => ?_
    rw [Finset.mul_sum, complex_re_sum]
    refine Finset.sum_congr rfl fun j _ => ?_
    simp only [Pi.star_apply, Complex.star_def, Complex.mul_re, Complex.mul_im,
      Complex.conj_re, Complex.conj_im]
    ring
  have hrhs :
      dotProduct (realifyVec x) (realifyMat H *ᵥ realifyVec x) =
        ∑ i : n, ∑ j : n,
          ((x i).re * (H i j).re * (x j).re - (x i).re * (H i j).im * (x j).im +
           (x i).im * (H i j).im * (x j).re + (x i).im * (H i j).re * (x j).im) := by
    simp only [dotProduct, mulVec, Fintype.sum_sum_type, realifyVec, realifyMat,
      Sum.elim_inl, Sum.elim_inr, Matrix.fromBlocks_apply₁₁, Matrix.fromBlocks_apply₁₂,
      Matrix.fromBlocks_apply₂₁, Matrix.fromBlocks_apply₂₂, Matrix.map_apply, Matrix.neg_apply,
      mul_add, Finset.mul_sum, ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ => by ring
  rw [hlhs, hrhs]

/-- Imaginary quadratic form identity: `Im(xᴴ H x) = Re(xᴴ (-i H) x)`. -/
theorem im_quadForm_eq (H : Matrix n n ℂ) (x : n → ℂ) :
    (dotProduct (star x) (H *ᵥ x)).im =
      dotProduct (realifyVec x) (realifyMat ((-Complex.I) • H) *ᵥ realifyVec x) := by
  have h : (dotProduct (star x) (H *ᵥ x)).im =
      (dotProduct (star x) (((-Complex.I) • H) *ᵥ x)).re := by
    rw [Matrix.smul_mulVec, dotProduct_smul, smul_eq_mul]
    simp [Complex.mul_re]
  rw [h, re_quadForm_eq]

/-- A complex quadratic form `f(p) = Re(pᴴ Q p) + 2 Re(bᴴ p) + c` on `n → ℂ`. -/
structure ComplexQuadForm (n : Type*) where
  Q : Matrix n n ℂ
  b : n → ℂ
  c : ℝ

/-- Evaluate a complex quadratic form at `p : n → ℂ`. -/
def ComplexQuadForm.eval (q : ComplexQuadForm n) (p : n → ℂ) : ℝ :=
  (dotProduct (star p) (q.Q *ᵥ p)).re + 2 * (dotProduct (star q.b) p).re + q.c

/-- Realify a complex quadratic form onto `n ⊕ n → ℝ`. -/
def ComplexQuadForm.toReal (q : ComplexQuadForm n) : RealQuadForm (n ⊕ n) where
  Q := realifyMat q.Q
  b := realifyVec q.b
  c := q.c

/-- Realification preserves quadratic-form evaluation identically. -/
theorem ComplexQuadForm.toReal_eval (q : ComplexQuadForm n) (p : n → ℂ) :
    q.toReal.eval (realifyVec p) = q.eval p := by
  unfold RealQuadForm.eval ComplexQuadForm.eval ComplexQuadForm.toReal
  rw [← re_quadForm_eq, ← re_dotProduct_conj_eq]

/-- A complex electromagnetic conservation-law QCQP on `p : n → ℂ`. -/
structure ComplexQCQP (n ι : Type*) where
  obj : ComplexQuadForm n
  con : ι → ComplexQuadForm n

/-- Realification of a complex QCQP onto `n ⊕ n → ℝ`. -/
def ComplexQCQP.toReal (P : ComplexQCQP n ι) : RealQCQP (n ⊕ n) ι where
  obj := P.obj.toReal
  con k := (P.con k).toReal

/-- **Complex EM QCQP weak duality**: a real PSD certificate for `P.toReal` certifies
`P.obj.eval p ≤ t` for every feasible complex polarization/field vector `p : n → ℂ`. -/
theorem ComplexQCQP.weak_duality_eq {ι : Type*} [Fintype ι]
    (P : ComplexQCQP n ι) (φ : ι → ℝ) (t : ℝ)
    (hPSD : (P.toReal.certMatrix φ t).PosSemidef)
    (p : n → ℂ) (hfeas : ∀ k : ι, (P.con k).eval p = 0) :
    P.obj.eval p ≤ t := by
  have hobj : P.toReal.obj.eval (realifyVec p) = P.obj.eval p :=
    P.obj.toReal_eval p
  rw [← hobj]
  refine P.toReal.weak_duality_eq φ t hPSD (realifyVec p) fun k => ?_
  change (P.con k).toReal.eval (realifyVec p) = 0
  rw [ComplexQuadForm.toReal_eval]
  exact hfeas k

end ComplexEmbedding

end EMBounds
