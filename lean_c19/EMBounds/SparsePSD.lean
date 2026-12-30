import Mathlib.LinearAlgebra.Matrix.PosDef
import Mathlib.Algebra.Order.Star.Real

/-!
# Chordal / Sparse Sum-of-Cliques PSD Theorem

This module proves the sparse sum-of-cliques positive-semidefiniteness theorem
enabling large-scale FDFD dual bounds (Gertler et al. 2025) without dense
factorization:

1. `posSemidef_sum_congruence`: If `M = ∑ j ∈ s, (P j)ᵀ * (C j) * (P j)` where each
   clique matrix `C j` is `PosSemidef`, then `M` is `PosSemidef`.
2. `posSemidef_of_clique_decomposition` & `quadForm_nonneg_of_clique_decomposition`:
   Entrywise / index-embedded clique form using clique maps `σ j : κ j → m`, showing
   that if `M` equals the scattered sum of smaller PSD clique matrices `C j`, then
   `M.PosSemidef` and `∀ z, 0 ≤ zᵀ M z`.
-/

namespace EMBounds

open Matrix BigOperators

/-- **Sum-of-congruences PSD theorem**: if `M` decomposes as a finite sum of
congruences `∑ j ∈ s, (P j)ᵀ * C j * (P j)` of positive-semidefinite matrices
`C j`, then `M` is positive semidefinite. -/
theorem posSemidef_sum_congruence {m ι : Type*} {κ : ι → Type*}
    [∀ j, Fintype (κ j)]
    (s : Finset ι)
    (P : ∀ j, Matrix (κ j) m ℝ)
    (C : ∀ j, Matrix (κ j) (κ j) ℝ)
    (M : Matrix m m ℝ)
    (hM : M = ∑ j ∈ s, (P j)ᵀ * C j * P j)
    (hC : ∀ j ∈ s, (C j).PosSemidef) :
    M.PosSemidef := by
  rw [hM]
  refine Matrix.posSemidef_sum s fun j hj => ?_
  have h1 : ((P j)ᴴ * C j * P j).PosSemidef := (hC j hj).conjTranspose_mul_mul_same (P j)
  simpa [Matrix.conjTranspose_eq_transpose_of_trivial] using h1

/-- Quadratic-form version of the sum-of-congruences theorem (does not require
explicit symmetry hypotheses when only `zᵀ M z ≥ 0` is needed). -/
theorem quadForm_nonneg_of_sum_congruence {m ι : Type*} {κ : ι → Type*}
    [Fintype m] [∀ j, Fintype (κ j)]
    (s : Finset ι)
    (P : ∀ j, Matrix (κ j) m ℝ)
    (C : ∀ j, Matrix (κ j) (κ j) ℝ)
    (M : Matrix m m ℝ)
    (hM : M = ∑ j ∈ s, (P j)ᵀ * C j * P j)
    (hC : ∀ j ∈ s, ∀ y : κ j → ℝ, 0 ≤ dotProduct y (C j *ᵥ y)) :
    ∀ z : m → ℝ, 0 ≤ dotProduct z (M *ᵥ z) := by
  intro z
  rw [hM, Matrix.sum_mulVec, dotProduct_sum]
  refine Finset.sum_nonneg fun j hj => ?_
  have hrew : dotProduct z (((P j)ᵀ * C j * P j) *ᵥ z) =
      dotProduct (P j *ᵥ z) (C j *ᵥ (P j *ᵥ z)) := by
    rw [Matrix.mul_assoc, ← Matrix.mulVec_mulVec, ← Matrix.mulVec_mulVec,
      Matrix.dotProduct_mulVec, Matrix.vecMul_transpose]
  rw [hrew]
  exact hC j hj (P j *ᵥ z)

/-- The restriction / selector matrix `P_σ : Matrix κ m ℝ` associated with a clique
index map `σ : κ → m`, satisfying `(P_σ *ᵥ z) u = z (σ u)`. -/
def cliqueSelector {κ m : Type*} [DecidableEq m] (σ : κ → m) : Matrix κ m ℝ :=
  Matrix.of fun u a => if σ u = a then 1 else 0

@[simp]
lemma cliqueSelector_mulVec {κ m : Type*} [Fintype m] [DecidableEq m]
    (σ : κ → m) (z : m → ℝ) (u : κ) :
    (cliqueSelector σ *ᵥ z) u = z (σ u) := by
  simp [cliqueSelector, mulVec, dotProduct]

/-- Entrywise formula for scattering a clique matrix `C` into `Matrix m m ℝ` via `σ : κ → m`. -/
lemma clique_scatter_apply {κ m : Type*} [Fintype κ] [DecidableEq m]
    (σ : κ → m) (C : Matrix κ κ ℝ) (a b : m) :
    ((cliqueSelector σ)ᵀ * C * cliqueSelector σ) a b =
      ∑ u : κ, ∑ v : κ, if σ u = a ∧ σ v = b then C u v else 0 := by
  simp only [Matrix.mul_apply, Matrix.transpose_apply, cliqueSelector, Matrix.of_apply,
    Finset.sum_mul]
  rw [Finset.sum_comm]
  refine Finset.sum_congr rfl fun u _ => Finset.sum_congr rfl fun v _ => ?_
  by_cases hu : σ u = a <;> by_cases hv : σ v = b <;> simp [hu, hv]

/-- **Chordal / sparse sum-of-cliques PSD theorem**: if `M` equals the sum of
scattered smaller clique matrices `C j` over clique maps `σ j : κ j → m`, and each
clique matrix `C j` is `PosSemidef`, then `M` is `PosSemidef`. -/
theorem posSemidef_of_clique_decomposition {m ι : Type*} {κ : ι → Type*}
    [DecidableEq m] [∀ j, Fintype (κ j)]
    (s : Finset ι)
    (σ : ∀ j, κ j → m)
    (C : ∀ j, Matrix (κ j) (κ j) ℝ)
    (M : Matrix m m ℝ)
    (hM : ∀ a b : m, M a b =
      ∑ j ∈ s, ∑ u : κ j, ∑ v : κ j, if σ j u = a ∧ σ j v = b then C j u v else 0)
    (hC : ∀ j ∈ s, (C j).PosSemidef) :
    M.PosSemidef := by
  refine posSemidef_sum_congruence s (fun j => cliqueSelector (σ j)) C M ?_ hC
  ext a b
  rw [hM a b, Matrix.sum_apply]
  refine Finset.sum_congr rfl fun j _ => ?_
  exact (clique_scatter_apply (σ j) (C j) a b).symm

/-- Quadratic-form version of the chordal sum-of-cliques PSD theorem. -/
theorem quadForm_nonneg_of_clique_decomposition {m ι : Type*} {κ : ι → Type*}
    [Fintype m] [DecidableEq m] [∀ j, Fintype (κ j)]
    (s : Finset ι)
    (σ : ∀ j, κ j → m)
    (C : ∀ j, Matrix (κ j) (κ j) ℝ)
    (M : Matrix m m ℝ)
    (hM : ∀ a b : m, M a b =
      ∑ j ∈ s, ∑ u : κ j, ∑ v : κ j, if σ j u = a ∧ σ j v = b then C j u v else 0)
    (hC : ∀ j ∈ s, ∀ y : κ j → ℝ, 0 ≤ dotProduct y (C j *ᵥ y)) :
    ∀ z : m → ℝ, 0 ≤ dotProduct z (M *ᵥ z) := by
  refine quadForm_nonneg_of_sum_congruence s (fun j => cliqueSelector (σ j)) C M ?_ hC
  ext a b
  rw [hM a b, Matrix.sum_apply]
  refine Finset.sum_congr rfl fun j _ => ?_
  exact (clique_scatter_apply (σ j) (C j) a b).symm

end EMBounds
