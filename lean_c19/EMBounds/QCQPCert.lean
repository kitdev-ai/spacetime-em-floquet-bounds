import EMBounds.WeakDuality
import EMBounds.LDLCert
import EMBounds.GershgorinCert

/-!
# End-to-End Rational QCQP Certificate Assembly Bridge

This module bridges exact integer-scaled rational QCQPs (`IntQCQP`) directly to
`RealQCQP.weak_duality_fin`, `checkLDLInt`, and `checkCongruenceGershgorinInt`, as well
as complex `Fin N → ℂ` photonic QCQPs via `finSumFinEquiv`:

- `assembleCertMatrixInt`: Computes the exact integer-scaled `(n+1)×(n+1)` homogeneous
  Lagrangian certificate matrix `(denP * denPhi * tDen) • certMatrixFin φ t` directly
  from the QCQP data and rational dual witness `(φNum / denPhi, tNum / tDen)`.
- `IntQCQP.bound_of_checkLDLInt`: One-shot theorem turning a `decide`-verified
  `checkLDLInt` check into `∀ x, (∀ k, g_k(x) = 0) → f(x) ≤ tNum / tDen`.
- `IntQCQP.bound_of_checkCongruenceGershgorinInt`: Same one-shot theorem using the
  Rump / `ValidSDP` preconditioned congruence + Gershgorin checker.
- `realifyVecFin` & `ComplexQCQP.bound_of_intRealification`: Connects complex
  electromagnetic QCQPs on `p : Fin N → ℂ` to `IntQCQP` certificates on `Fin (N + N)`.
-/

namespace EMBounds

open Matrix BigOperators

/-- Integer-scaled representation of a real quadratic form `((1/den) • Q, (1/den) • b, c/den)`. -/
structure IntQuadForm where
  Q : List (List ℤ)
  b : List ℤ
  c : ℤ

/-- Real quadratic form obtained by dividing `IntQuadForm` by a positive integer `den`. -/
noncomputable def IntQuadForm.toReal (q : IntQuadForm) (n : ℕ) (den : ℤ) :
    RealQuadForm (Fin n) where
  Q := ((den : ℝ)⁻¹) • (matOfLists n q.Q).map (Int.cast : ℤ → ℝ)
  b := ((den : ℝ)⁻¹) • fun i => ((vecOfList n q.b i : ℤ) : ℝ)
  c := (q.c : ℝ) / (den : ℝ)

/-- Integer-scaled representation of a rational QCQP on `Fin n` with common positive
denominator `denP`. -/
structure IntQCQP where
  n : ℕ
  denP : ℤ
  obj : IntQuadForm
  cons : List IntQuadForm

/-- Real QCQP on `Fin P.n` with `Fin P.cons.length` constraints induced by `P : IntQCQP`. -/
noncomputable def IntQCQP.toReal (P : IntQCQP) : RealQCQP (Fin P.n) (Fin P.cons.length) where
  obj := P.obj.toReal P.n P.denP
  con k := (P.cons.getD k.val ⟨[], [], 0⟩).toReal P.n P.denP

/-- Compute `∑ k, φ_k * f(con_k)` over aligned lists `φNum` and `cons`. -/
def sumWeightedInt {α : Type*} (f : α → ℤ) : List ℤ → List α → ℤ
  | w :: ws, c :: cs => w * f c + sumWeightedInt f ws cs
  | _, _ => 0

lemma sumWeightedInt_eq_fin_sum {α : Type*} (d0 : α) (f : α → ℤ) :
    ∀ (ws : List ℤ) (cs : List α),
      ws.length = cs.length →
      sumWeightedInt f ws cs =
        ∑ k : Fin cs.length, ws.getD k.val 0 * f (cs.getD k.val d0)
  | [], [], _ => by simp [sumWeightedInt]
  | [], _ :: _, h => by simp at h
  | _ :: _, [], h => by simp at h
  | w :: ws, c :: cs, h => by
      simp only [List.length_cons, Nat.succ.injEq] at h
      simp only [List.length_cons]
      rw [Fin.sum_univ_succ]
      simp only [sumWeightedInt, List.getD_cons_zero, Fin.val_zero, Fin.val_succ,
        List.getD_cons_succ]
      congr 1
      exact sumWeightedInt_eq_fin_sum d0 f ws cs h

/-- Assemble the exact integer-scaled `(n+1)×(n+1)` homogeneous Lagrangian certificate matrix
representing `(denP * denPhi * tDen) • P.toReal.certMatrixFin (φNum / denPhi) (tNum / tDen)`. -/
def assembleCertMatrixInt (P : IntQCQP) (denPhi tNum tDen : ℤ) (φNum : List ℤ) :
    List (List ℤ) :=
  let n := P.n
  let topRows := (List.range n).map fun i =>
    let aRow := (List.range n).map fun j =>
      let sumQ := sumWeightedInt (fun q => (q.Q.getD i []).getD j 0) φNum P.cons
      let q0 := (P.obj.Q.getD i []).getD j 0
      tDen * (sumQ - denPhi * q0)
    let sumB := sumWeightedInt (fun q => q.b.getD i 0) φNum P.cons
    let b0 := P.obj.b.getD i 0
    let negV := tDen * (sumB - denPhi * b0)
    aRow ++ [negV]
  let lastRowLeft := (List.range n).map fun j =>
    let sumB := sumWeightedInt (fun q => q.b.getD j 0) φNum P.cons
    let b0 := P.obj.b.getD j 0
    tDen * (sumB - denPhi * b0)
  let sumC := sumWeightedInt (fun q => q.c) φNum P.cons
  let corner := P.denP * denPhi * tNum - tDen * (denPhi * P.obj.c - sumC)
  topRows ++ [lastRowLeft ++ [corner]]

private lemma list_getD_append_left {α : Type*} (l₁ l₂ : List α) (i : ℕ) (hi : i < l₁.length)
    (d : α) : (l₁ ++ l₂).getD i d = l₁.getD i d := by
  rw [list_getD_eq_getElem (l₁ ++ l₂) i (by simp; omega) d,
    list_getD_eq_getElem l₁ i hi d, List.getElem_append_left hi]

private lemma list_getD_append_right {α : Type*} (l₁ l₂ : List α) (i : ℕ) (hi : l₁.length ≤ i)
    (h2 : i - l₁.length < l₂.length) (d : α) :
    (l₁ ++ l₂).getD i d = l₂.getD (i - l₁.length) d := by
  rw [list_getD_eq_getElem (l₁ ++ l₂) i (by simp; omega) d,
    list_getD_eq_getElem l₂ (i - l₁.length) h2 d, List.getElem_append_right hi]

private lemma list_getD_map_range {α : Type*} (n i : ℕ) (hi : i < n) (f : ℕ → α) (d : α) :
    ((List.range n).map f).getD i d = f i := by
  rw [list_getD_eq_getElem _ i (by simp [hi]) d, List.getElem_map, List.getElem_range]

/-- Exact algebraic equivalence between `assembleCertMatrixInt` and the real scaled
certificate matrix `(denP * denPhi * tDen) • P.toReal.certMatrixFin φ t`. -/
theorem IntQCQP.certMatrixFin_eq_assemble (P : IntQCQP)
    (hdenP : 0 < P.denP) (denPhi tNum tDen : ℤ)
    (hdenPhi : 0 < denPhi) (htDen : 0 < tDen)
    (φNum : List ℤ) (hφlen : φNum.length = P.cons.length) :
    let φ : Fin P.cons.length → ℝ := fun k => (φNum.getD k.val 0 : ℝ) / (denPhi : ℝ)
    let t : ℝ := (tNum : ℝ) / (tDen : ℝ)
    ((P.denP * denPhi * tDen : ℤ) : ℝ) • P.toReal.certMatrixFin φ t =
      (matOfLists (P.n + 1) (assembleCertMatrixInt P denPhi tNum tDen φNum)).map
        (Int.cast : ℤ → ℝ) := by
  intro φ t
  have hPne : (P.denP : ℝ) ≠ 0 := by exact_mod_cast ne_of_gt hdenP
  have hPhine : (denPhi : ℝ) ≠ 0 := by exact_mod_cast ne_of_gt hdenPhi
  have hTne : (tDen : ℝ) ≠ 0 := by exact_mod_cast ne_of_gt htDen
  have hpull_inv : ∀ g : Fin P.cons.length → ℝ,
      (∑ k : Fin P.cons.length, (φNum.getD k.val 0 : ℝ) / (denPhi : ℝ) * ((P.denP : ℝ)⁻¹ * g k)) =
        (∑ k : Fin P.cons.length, (φNum.getD k.val 0 : ℝ) * g k) *
          ((denPhi : ℝ)⁻¹ * (P.denP : ℝ)⁻¹) := by
    intro g
    rw [Finset.sum_mul]
    refine Finset.sum_congr rfl fun k _ => by ring
  have hpull_div : ∀ g : Fin P.cons.length → ℝ,
      (∑ k : Fin P.cons.length, (φNum.getD k.val 0 : ℝ) / (denPhi : ℝ) * (g k / (P.denP : ℝ))) =
        (∑ k : Fin P.cons.length, (φNum.getD k.val 0 : ℝ) * g k) /
          ((denPhi : ℝ) * (P.denP : ℝ)) := by
    intro g
    rw [div_eq_mul_inv, Finset.sum_mul]
    refine Finset.sum_congr rfl fun k _ => by
      rw [div_eq_mul_inv, div_eq_mul_inv, mul_inv]
      ring
  ext i j
  refine Fin.lastCases ?_ (fun i' => ?_) i <;> refine Fin.lastCases ?_ (fun j' => ?_) j
  · -- (last, last) entry: `(denP * denPhi * tDen) * (t - dualS φ)`
    simp only [Matrix.smul_apply, smul_eq_mul, RealQCQP.certMatrixFin_apply_last_last,
      RealQCQP.dualS, IntQCQP.toReal, IntQuadForm.toReal, Matrix.map_apply, matOfLists,
      assembleCertMatrixInt, Fin.val_last]
    rw [list_getD_append_right _ _ P.n (by simp) (by simp) []]
    simp only [List.length_map, List.length_range, Nat.sub_self, List.getD_cons_zero]
    rw [list_getD_append_right _ _ P.n (by simp) (by simp) 0]
    simp only [List.length_map, List.length_range, Nat.sub_self, List.getD_cons_zero]
    rw [sumWeightedInt_eq_fin_sum ⟨[], [], 0⟩ (fun q => q.c) φNum P.cons hφlen]
    push_cast
    simp only [φ, t]
    rw [hpull_div]
    field_simp [hPne, hPhine, hTne]
  · -- (last, castSucc j') entry: `(denP * denPhi * tDen) * (- dualV φ j')`
    simp only [Matrix.smul_apply, smul_eq_mul, RealQCQP.certMatrixFin_apply_last_castSucc,
      RealQCQP.dualV, IntQCQP.toReal, IntQuadForm.toReal, Matrix.map_apply, matOfLists,
      assembleCertMatrixInt, Fin.val_last, Fin.val_castSucc, Pi.sub_apply, Finset.sum_apply,
      Pi.smul_apply, vecOfList]
    rw [list_getD_append_right _ _ P.n (by simp) (by simp) []]
    simp only [List.length_map, List.length_range, Nat.sub_self, List.getD_cons_zero]
    rw [list_getD_append_left _ _ j'.val (by simp [j'.isLt]) 0,
      list_getD_map_range P.n j'.val j'.isLt _ 0]
    rw [sumWeightedInt_eq_fin_sum ⟨[], [], 0⟩ (fun q => q.b.getD j'.val 0) φNum P.cons hφlen]
    push_cast
    simp only [φ]
    rw [hpull_inv]
    field_simp [hPne, hPhine, hTne]
    ring
  · -- (castSucc i', last) entry: `(denP * denPhi * tDen) * (- dualV φ i')`
    simp only [Matrix.smul_apply, smul_eq_mul, RealQCQP.certMatrixFin_apply_castSucc_last,
      RealQCQP.dualV, IntQCQP.toReal, IntQuadForm.toReal, Matrix.map_apply, matOfLists,
      assembleCertMatrixInt, Fin.val_last, Fin.val_castSucc, Pi.sub_apply, Finset.sum_apply,
      Pi.smul_apply, vecOfList]
    rw [list_getD_append_left _ _ i'.val (by simp [i'.isLt]) [],
      list_getD_map_range P.n i'.val i'.isLt _ []]
    rw [list_getD_append_right _ _ P.n (by simp) (by simp) 0]
    simp only [List.length_map, List.length_range, Nat.sub_self, List.getD_cons_zero]
    rw [sumWeightedInt_eq_fin_sum ⟨[], [], 0⟩ (fun q => q.b.getD i'.val 0) φNum P.cons hφlen]
    push_cast
    simp only [φ]
    rw [hpull_inv]
    field_simp [hPne, hPhine, hTne]
    ring
  · -- (castSucc i', castSucc j') entry: `(denP * denPhi * tDen) * (dualA φ i' j')`
    simp only [Matrix.smul_apply, smul_eq_mul, RealQCQP.certMatrixFin_apply_castSucc_castSucc,
      RealQCQP.dualA, IntQCQP.toReal, IntQuadForm.toReal, Matrix.map_apply, Matrix.sub_apply,
      Matrix.sum_apply, matOfLists, assembleCertMatrixInt, Fin.val_castSucc]
    rw [list_getD_append_left _ _ i'.val (by simp [i'.isLt]) [],
      list_getD_map_range P.n i'.val i'.isLt _ []]
    rw [list_getD_append_left _ _ j'.val (by simp [j'.isLt]) 0,
      list_getD_map_range P.n j'.val j'.isLt _ 0]
    rw [sumWeightedInt_eq_fin_sum ⟨[], [], 0⟩ (fun q => (q.Q.getD i'.val []).getD j'.val 0)
      φNum P.cons hφlen]
    push_cast
    simp only [φ]
    rw [hpull_inv]
    field_simp [hPne, hPhine, hTne]

/-- **One-shot end-to-end `LDLᵀ`-certified QCQP upper bound theorem**:
If `checkLDLInt` accepts `(assembleCertMatrixInt P denPhi tNum tDen φNum, L, d)` (proved
by `decide`, zero `native_decide`), then every feasible `x : Fin P.n → ℝ` satisfies
`P.toReal.obj.eval x ≤ tNum / tDen`. -/
theorem IntQCQP.bound_of_checkLDLInt (P : IntQCQP)
    (denPhi tNum tDen cM cLDL : ℤ)
    (φNum : List ℤ) (L : List (List ℤ)) (d : List ℤ)
    (hdenP : 0 < P.denP) (hdenPhi : 0 < denPhi) (htDen : 0 < tDen)
    (hφlen : φNum.length = P.cons.length)
    (hcheck : checkLDLInt (P.n + 1) cM cLDL
      (assembleCertMatrixInt P denPhi tNum tDen φNum) L d = true)
    (x : Fin P.n → ℝ) (hfeas : ∀ k : Fin P.cons.length, (P.toReal.con k).eval x = 0) :
    P.toReal.obj.eval x ≤ (tNum : ℝ) / (tDen : ℝ) := by
  let φ : Fin P.cons.length → ℝ := fun k => (φNum.getD k.val 0 : ℝ) / (denPhi : ℝ)
  let t : ℝ := (tNum : ℝ) / (tDen : ℝ)
  have hscale_pos : (0 : ℝ) < ((P.denP * denPhi * tDen : ℤ) : ℝ) := by
    have h1 : (0 : ℤ) < P.denP * denPhi * tDen := mul_pos (mul_pos hdenP hdenPhi) htDen
    exact_mod_cast h1
  have hPSD_scaled :
      (((P.denP * denPhi * tDen : ℤ) : ℝ) • P.toReal.certMatrixFin φ t).PosSemidef := by
    rw [P.certMatrixFin_eq_assemble hdenP denPhi tNum tDen hdenPhi htDen φNum hφlen]
    exact posSemidef_of_checkLDLInt hcheck
  refine P.toReal.weak_duality_fin φ t (fun w => ?_) x
    (fun k => by rw [hfeas k, mul_zero])
  have hnonneg : 0 ≤ dotProduct w ((((P.denP * denPhi * tDen : ℤ) : ℝ) •
      P.toReal.certMatrixFin φ t) *ᵥ w) := by
    simpa using hPSD_scaled.dotProduct_mulVec_nonneg w
  rw [Matrix.smul_mulVec, dotProduct_smul, smul_eq_mul] at hnonneg
  exact nonneg_of_mul_nonneg_right hnonneg hscale_pos

/-- **One-shot end-to-end Rump-Congruence + Gershgorin QCQP upper bound theorem**:
If `checkCongruenceGershgorinInt` accepts `(assembleCertMatrixInt ..., RT)` (proved by
`decide`), then every feasible `x : Fin P.n → ℝ` satisfies `P.toReal.obj.eval x ≤ tNum / tDen`. -/
theorem IntQCQP.bound_of_checkCongruenceGershgorinInt (P : IntQCQP)
    (denPhi tNum tDen : ℤ)
    (φNum : List ℤ) (RT : List (List ℤ))
    (hdenP : 0 < P.denP) (hdenPhi : 0 < denPhi) (htDen : 0 < tDen)
    (hφlen : φNum.length = P.cons.length)
    (hcheck : checkCongruenceGershgorinInt (P.n + 1)
      (assembleCertMatrixInt P denPhi tNum tDen φNum) RT = true)
    (x : Fin P.n → ℝ) (hfeas : ∀ k : Fin P.cons.length, (P.toReal.con k).eval x = 0) :
    P.toReal.obj.eval x ≤ (tNum : ℝ) / (tDen : ℝ) := by
  let φ : Fin P.cons.length → ℝ := fun k => (φNum.getD k.val 0 : ℝ) / (denPhi : ℝ)
  let t : ℝ := (tNum : ℝ) / (tDen : ℝ)
  have hscale_pos : (0 : ℝ) < ((P.denP * denPhi * tDen : ℤ) : ℝ) := by
    have h1 : (0 : ℤ) < P.denP * denPhi * tDen := mul_pos (mul_pos hdenP hdenPhi) htDen
    exact_mod_cast h1
  have hPSD_scaled :
      (((P.denP * denPhi * tDen : ℤ) : ℝ) • P.toReal.certMatrixFin φ t).PosSemidef := by
    rw [P.certMatrixFin_eq_assemble hdenP denPhi tNum tDen hdenPhi htDen φNum hφlen]
    exact (posDef_of_checkCongruenceGershgorinInt hcheck).posSemidef
  refine P.toReal.weak_duality_fin φ t (fun w => ?_) x
    (fun k => by rw [hfeas k, mul_zero])
  have hnonneg : 0 ≤ dotProduct w ((((P.denP * denPhi * tDen : ℤ) : ℝ) •
      P.toReal.certMatrixFin φ t) *ᵥ w) := by
    simpa using hPSD_scaled.dotProduct_mulVec_nonneg w
  rw [Matrix.smul_mulVec, dotProduct_smul, smul_eq_mul] at hnonneg
  exact nonneg_of_mul_nonneg_right hnonneg hscale_pos

/-! ## `Fin (N + N)` realification helper for complex photonic QCQPs -/

/-- Flatten `realifyVec p : Fin N ⊕ Fin N → ℝ` onto `Fin (N + N) → ℝ` using `finSumFinEquiv`
(first `N` coordinates = `Re p`, last `N` coordinates = `Im p`). -/
def realifyVecFin {N : ℕ} (p : Fin N → ℂ) : Fin (N + N) → ℝ :=
  realifyVec p ∘ finSumFinEquiv.symm

/-- Realify a complex quadratic form on `Fin N → ℂ` directly onto `Fin (N + N)`. -/
def ComplexQuadForm.toRealFin {N : ℕ} (q : ComplexQuadForm (Fin N)) :
    RealQuadForm (Fin (N + N)) where
  Q := q.toReal.Q.submatrix finSumFinEquiv.symm finSumFinEquiv.symm
  b := q.toReal.b ∘ finSumFinEquiv.symm
  c := q.c

theorem ComplexQuadForm.toRealFin_eval {N : ℕ} (q : ComplexQuadForm (Fin N)) (p : Fin N → ℂ) :
    q.toRealFin.eval (realifyVecFin p) = q.eval p := by
  rw [← q.toReal_eval p]
  simp only [RealQuadForm.eval, ComplexQuadForm.toRealFin, ComplexQuadForm.toReal,
    realifyVecFin, dotProduct, mulVec, Matrix.submatrix_apply, Function.comp_apply]
  have h1 :
      ∑ i : Fin (N + N),
        realifyVec p (finSumFinEquiv.symm i) *
          ∑ j : Fin (N + N),
            realifyMat q.Q (finSumFinEquiv.symm i) (finSumFinEquiv.symm j) *
              realifyVec p (finSumFinEquiv.symm j) =
      ∑ i : Fin N ⊕ Fin N,
        realifyVec p i * ∑ j : Fin N ⊕ Fin N, realifyMat q.Q i j * realifyVec p j := by
    rw [← finSumFinEquiv.symm.sum_comp]
    refine Finset.sum_congr rfl fun i _ => ?_
    congr 1
    rw [← finSumFinEquiv.symm.sum_comp]
  have h2 :
      ∑ i : Fin (N + N),
        realifyVec q.b (finSumFinEquiv.symm i) * realifyVec p (finSumFinEquiv.symm i) =
      ∑ i : Fin N ⊕ Fin N, realifyVec q.b i * realifyVec p i :=
    finSumFinEquiv.symm.sum_comp (fun s => realifyVec q.b s * realifyVec p s)
  rw [h1, h2]

end EMBounds
