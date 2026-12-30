import EMBounds.QCQPCert
import EMBounds.SparsePSD

/-!
# Mixed Equality/Inequality Sparse Floquet-QCQP Dual Certification Engine

Extends `EMBounds.IntQCQP` to mixed equality (`g_k(x) = 0`, free multipliers `ν_k ∈ ℚ`)
and inequality (`h_j(x) ≤ 0`, nonnegative multipliers `λ_j ≥ 0`) constraints for
multi-harmonic Floquet-QCQP dual bounds (Blueprint 03 Section 6.2):

1. `IntMixedQCQP`: Stores `eqCons : List IntQuadForm` (real-permittivity & cross-frequency
   shared-medium equalities) and `leCons : List IntQuadForm` (local modulation-box &
   pump-work budget inequalities).
2. `IntMixedQCQP.bound_of_checkCongruenceGershgorinInt`: One-shot Rump–Gershgorin theorem
   certifying `∀ x, (∀ k, eq_k(x) = 0) → (∀ j, le_j(x) ≤ 0) → obj(x) ≤ tNum / tDen`
   purely via kernel `decide` (zero `sorry`, zero `axiom`, zero `native_decide`).
3. `ChordalCliqueCert` & `checkChordalCertInt`: Pure integer chordal sum-of-cliques
   verification (`∑_c P_{σ_c}ᵀ C_c P_{σ_c} = M_cert` + per-clique Rump–Gershgorin
   strict diagonal dominance), proved sound via `EMBounds.posSemidef_of_clique_decomposition`.
-/

namespace EMFloquetCert

open Matrix BigOperators EMBounds

/-- Integer-scaled mixed equality + inequality QCQP on `Fin n` with positive denominator `denP`. -/
structure IntMixedQCQP where
  n : ℕ
  denP : ℤ
  obj : IntQuadForm
  eqCons : List IntQuadForm
  leCons : List IntQuadForm

/-- Combined constraint list `eqCons ++ leCons` as an `IntQCQP`. -/
def IntMixedQCQP.toCombined (P : IntMixedQCQP) : IntQCQP where
  n := P.n
  denP := P.denP
  obj := P.obj
  cons := P.eqCons ++ P.leCons

/-- Real equality constraint `k` of `P : IntMixedQCQP`. -/
noncomputable def IntMixedQCQP.toRealEq (P : IntMixedQCQP) (k : Fin P.eqCons.length) :
    RealQuadForm (Fin P.n) :=
  (P.eqCons.getD k.val ⟨[], [], 0⟩).toReal P.n P.denP

/-- Real inequality constraint `j` of `P : IntMixedQCQP`. -/
noncomputable def IntMixedQCQP.toRealLe (P : IntMixedQCQP) (j : Fin P.leCons.length) :
    RealQuadForm (Fin P.n) :=
  (P.leCons.getD j.val ⟨[], [], 0⟩).toReal P.n P.denP

/-- Real objective of `P : IntMixedQCQP`. -/
noncomputable def IntMixedQCQP.toRealObj (P : IntMixedQCQP) : RealQuadForm (Fin P.n) :=
  P.obj.toReal P.n P.denP

/-- Assemble the exact integer-scaled `(n+1)×(n+1)` homogeneous mixed-QCQP certificate matrix. -/
def assembleMixedCertMatrixInt (P : IntMixedQCQP) (denPhi tNum tDen : ℤ)
    (φEqNum φLeNum : List ℤ) : List (List ℤ) :=
  assembleCertMatrixInt P.toCombined denPhi tNum tDen (φEqNum ++ φLeNum)

/-- Helper: checking `l.all (fun w => decide (0 ≤ w)) = true` implies `∀ w ∈ l, 0 ≤ w`. -/
lemma all_nonneg_of_check {l : List ℤ} (h : l.all (fun w => decide (0 ≤ w)) = true) :
    ∀ w ∈ l, (0 : ℤ) ≤ w := by
  intro w hw
  have h1 := List.all_eq_true.mp h w hw
  exact of_decide_eq_true h1

private lemma getD_append_left' {α : Type*} (l₁ l₂ : List α) (i : ℕ) (hi : i < l₁.length)
    (d : α) : (l₁ ++ l₂).getD i d = l₁.getD i d := by
  rw [list_getD_eq_getElem (l₁ ++ l₂) i (by simp; omega) d,
    list_getD_eq_getElem l₁ i hi d, List.getElem_append_left hi]

private lemma getD_append_right' {α : Type*} (l₁ l₂ : List α) (i : ℕ) (hi : l₁.length ≤ i)
    (h2 : i - l₁.length < l₂.length) (d : α) :
    (l₁ ++ l₂).getD i d = l₂.getD (i - l₁.length) d := by
  rw [list_getD_eq_getElem (l₁ ++ l₂) i (by simp; omega) d,
    list_getD_eq_getElem l₂ (i - l₁.length) h2 d, List.getElem_append_right hi]

/-- Core bridge: PSD of the assembled integer mixed certificate matrix implies `obj(x) ≤ tNum / tDen`
for every `x` satisfying all equalities `eq_k(x) = 0` and inequalities `le_j(x) ≤ 0`. -/
theorem IntMixedQCQP.bound_of_certMatrix_psd (P : IntMixedQCQP)
    (denPhi tNum tDen : ℤ) (φEqNum φLeNum : List ℤ)
    (hdenP : 0 < P.denP) (hdenPhi : 0 < denPhi) (htDen : 0 < tDen)
    (hEqLen : φEqNum.length = P.eqCons.length)
    (hLeLen : φLeNum.length = P.leCons.length)
    (hle_nonneg : ∀ w ∈ φLeNum, (0 : ℤ) ≤ w)
    (hPSD : ((matOfLists (P.n + 1)
      (assembleMixedCertMatrixInt P denPhi tNum tDen φEqNum φLeNum)).map
        (Int.cast : ℤ → ℝ)).PosSemidef)
    (x : Fin P.n → ℝ)
    (hEq : ∀ k : Fin P.eqCons.length, (P.toRealEq k).eval x = 0)
    (hLe : ∀ j : Fin P.leCons.length, (P.toRealLe j).eval x ≤ 0) :
    P.toRealObj.eval x ≤ (tNum : ℝ) / (tDen : ℝ) := by
  let φAll := φEqNum ++ φLeNum
  have hφlen : φAll.length = P.toCombined.cons.length := by
    simp [φAll, IntMixedQCQP.toCombined, List.length_append, hEqLen, hLeLen]
  let φ : Fin P.toCombined.cons.length → ℝ :=
    fun k => (φAll.getD k.val 0 : ℝ) / (denPhi : ℝ)
  let t : ℝ := (tNum : ℝ) / (tDen : ℝ)
  have hscale_pos : (0 : ℝ) < ((P.toCombined.denP * denPhi * tDen : ℤ) : ℝ) := by
    have h1 : (0 : ℤ) < P.denP * denPhi * tDen := mul_pos (mul_pos hdenP hdenPhi) htDen
    exact_mod_cast h1
  have hPSD_scaled :
      (((P.toCombined.denP * denPhi * tDen : ℤ) : ℝ) • P.toCombined.toReal.certMatrixFin φ t).PosSemidef := by
    have hdenP' : 0 < P.toCombined.denP := hdenP
    rw [P.toCombined.certMatrixFin_eq_assemble hdenP' denPhi tNum tDen hdenPhi htDen φAll hφlen]
    exact hPSD
  have hfeas : ∀ k : Fin P.toCombined.cons.length,
      φ k * (P.toCombined.toReal.con k).eval x ≤ 0 := by
    intro k
    have hk_lt : k.val < P.eqCons.length + P.leCons.length := by
      simpa [IntMixedQCQP.toCombined, List.length_append] using k.isLt
    by_cases hlt : k.val < P.eqCons.length
    · -- Equality constraint: eval = 0 => φ k * 0 = 0 ≤ 0
      have hcon : (P.toCombined.toReal.con k).eval x = (P.toRealEq ⟨k.val, hlt⟩).eval x := by
        dsimp only [IntQCQP.toReal, IntMixedQCQP.toCombined, IntMixedQCQP.toRealEq]
        rw [getD_append_left' P.eqCons P.leCons k.val hlt ⟨[], [], 0⟩]
        rfl
      rw [hcon, hEq ⟨k.val, hlt⟩, mul_zero]
    · -- Inequality constraint: φ k ≥ 0 and eval ≤ 0 => φ k * eval ≤ 0
      have hge : P.eqCons.length ≤ k.val := Nat.le_of_not_lt hlt
      have hsub : k.val - P.eqCons.length < P.leCons.length := by omega
      have hcon : (P.toCombined.toReal.con k).eval x =
          (P.toRealLe ⟨k.val - P.eqCons.length, hsub⟩).eval x := by
        dsimp only [IntQCQP.toReal, IntMixedQCQP.toCombined, IntMixedQCQP.toRealLe]
        rw [getD_append_right' P.eqCons P.leCons k.val hge hsub ⟨[], [], 0⟩]
        rfl
      have hφ_nonneg : 0 ≤ φ k := by
        simp only [φ, φAll]
        have hge' : φEqNum.length ≤ k.val := hEqLen.symm ▸ hge
        have hsub' : k.val - φEqNum.length < φLeNum.length := by omega
        rw [getD_append_right' φEqNum φLeNum k.val hge' hsub' 0]
        have hmem : φLeNum.getD (k.val - φEqNum.length) 0 ∈ φLeNum :=
          getD_mem_of_lt φLeNum (k.val - φEqNum.length) hsub' 0
        have hw : (0 : ℝ) ≤ (φLeNum.getD (k.val - φEqNum.length) 0 : ℝ) := by
          exact_mod_cast hle_nonneg _ hmem
        have hd : (0 : ℝ) < (denPhi : ℝ) := by exact_mod_cast hdenPhi
        exact div_nonneg hw (le_of_lt hd)
      rw [hcon]
      exact mul_nonpos_of_nonneg_of_nonpos hφ_nonneg (hLe ⟨k.val - P.eqCons.length, hsub⟩)
  refine P.toCombined.toReal.weak_duality_fin φ t (fun w => ?_) x hfeas
  have hnonneg : 0 ≤ dotProduct w ((((P.toCombined.denP * denPhi * tDen : ℤ) : ℝ) •
      P.toCombined.toReal.certMatrixFin φ t) *ᵥ w) := by
    simpa using hPSD_scaled.dotProduct_mulVec_nonneg w
  rw [Matrix.smul_mulVec, dotProduct_smul, smul_eq_mul] at hnonneg
  exact nonneg_of_mul_nonneg_right hnonneg hscale_pos

/-- **One-shot Rump–Gershgorin Mixed Floquet-QCQP Upper Bound Theorem**:
    If `checkCongruenceGershgorinInt (P.n + 1) M RT = true` (proved by `decide`) and
    `φLeNum.all (fun w => decide (0 ≤ w)) = true` (proved by `decide`), then every feasible `x`
    satisfies `P.toRealObj.eval x ≤ tNum / tDen`. -/
theorem IntMixedQCQP.bound_of_checkCongruenceGershgorinInt (P : IntMixedQCQP)
    (denPhi tNum tDen : ℤ) (φEqNum φLeNum : List ℤ) (RT : List (List ℤ))
    (hdenP : 0 < P.denP) (hdenPhi : 0 < denPhi) (htDen : 0 < tDen)
    (hEqLen : φEqNum.length = P.eqCons.length)
    (hLeLen : φLeNum.length = P.leCons.length)
    (hle_check : φLeNum.all (fun w => decide (0 ≤ w)) = true)
    (hcheck : checkCongruenceGershgorinInt (P.n + 1)
      (assembleMixedCertMatrixInt P denPhi tNum tDen φEqNum φLeNum) RT = true)
    (x : Fin P.n → ℝ)
    (hEq : ∀ k : Fin P.eqCons.length, (P.toRealEq k).eval x = 0)
    (hLe : ∀ j : Fin P.leCons.length, (P.toRealLe j).eval x ≤ 0) :
    P.toRealObj.eval x ≤ (tNum : ℝ) / (tDen : ℝ) :=
  P.bound_of_certMatrix_psd denPhi tNum tDen φEqNum φLeNum hdenP hdenPhi htDen
    hEqLen hLeLen (all_nonneg_of_check hle_check)
    (posDef_of_checkCongruenceGershgorinInt hcheck).posSemidef x hEq hLe

/-! ## Chordal Sum-of-Cliques Rump–Gershgorin Certificate Checker (`SparsePSD`) -/

/-- A single integer chordal clique certificate: local indices `indices` into `Fin m`,
    symmetric clique matrix `C_int`, and Rump congruence preconditioner `RT_int`. -/
structure ChordalCliqueCert where
  indices : List ℕ
  C_int : List (List ℤ)
  RT_int : List (List ℤ)

/-- Evaluate the scattered `(a, b)` entry contributed by one clique `c`. -/
def cliqueScatterEntryInt (c : ChordalCliqueCert) (a b : ℕ) : ℤ :=
  let k := c.indices.length
  ((List.range k).map fun u =>
    if c.indices.getD u 0 == a then
      ((List.range k).map fun v =>
        if c.indices.getD v 0 == b then (c.C_int.getD u []).getD v 0 else 0).sum
    else 0).sum

/-- Evaluate the total scattered `(a, b)` entry across a list of chordal cliques. -/
def sumCliquesEntryInt (cliques : List ChordalCliqueCert) (a b : ℕ) : ℤ :=
  (cliques.map fun c => cliqueScatterEntryInt c a b).sum

/-- Pure integer chordal certificate checker (`decide`-friendly):
    1. Every clique has all indices `< m` and passes `checkCongruenceGershgorinInt`.
    2. Entrywise scattered sum equals `M` on every `(a, b) ∈ Fin m × Fin m`. -/
def checkChordalCertInt (m : ℕ) (M : List (List ℤ)) (cliques : List ChordalCliqueCert) : Bool :=
  cliques.all (fun c =>
    c.indices.all (fun idx => decide (idx < m)) &&
    checkCongruenceGershgorinInt c.indices.length c.C_int c.RT_int) &&
  (List.range m).all fun a =>
    (List.range m).all fun b =>
      (M.getD a []).getD b 0 == sumCliquesEntryInt cliques a b

private lemma list_sum_map_range {α : Type*} [AddCommMonoid α] (n : ℕ) (f : ℕ → α) :
    ((List.range n).map f).sum = ∑ i : Fin n, f i.val := by
  induction n with
  | zero => rfl
  | succ k ih =>
      rw [List.range_succ, List.map_append, List.sum_append, List.map_singleton,
        List.sum_singleton, ih, Fin.sum_univ_castSucc]
      rfl

/-- Soundness of `checkChordalCertInt` via `EMBounds.posSemidef_of_clique_decomposition`. -/
theorem posSemidef_of_checkChordalCertInt {m : ℕ} {M : List (List ℤ)}
    {cliques : List ChordalCliqueCert}
    (h : checkChordalCertInt m M cliques = true) :
    ((matOfLists m M).map (Int.cast : ℤ → ℝ)).PosSemidef := by
  unfold checkChordalCertInt at h
  simp only [Bool.and_eq_true, List.all_eq_true, beq_iff_eq] at h
  obtain ⟨hCliques, hScatter⟩ := h
  have hcl_ok : ∀ j : Fin cliques.length,
      (∀ idx ∈ cliques[j].indices, idx < m) ∧
      checkCongruenceGershgorinInt cliques[j].indices.length cliques[j].C_int cliques[j].RT_int = true := by
    intro j
    have hj := hCliques cliques[j] (List.getElem_mem j.isLt)
    exact ⟨fun idx hidx => of_decide_eq_true (hj.1 idx hidx), hj.2⟩
  let σ : ∀ j : Fin cliques.length, Fin cliques[j].indices.length → Fin m := fun j u =>
    ⟨cliques[j].indices.getD u.val 0,
      (hcl_ok j).1 _ (getD_mem_of_lt cliques[j].indices u.val u.isLt 0)⟩
  let C : ∀ j : Fin cliques.length, Matrix (Fin cliques[j].indices.length) (Fin cliques[j].indices.length) ℝ :=
    fun j => (matOfLists cliques[j].indices.length cliques[j].C_int).map (Int.cast : ℤ → ℝ)
  refine posSemidef_of_clique_decomposition Finset.univ σ C
    ((matOfLists m M).map (Int.cast : ℤ → ℝ)) (fun a b => ?_) (fun j _ => ?_)
  · -- Entrywise scattered sum identity
    have hab : (M.getD a.val []).getD b.val 0 = sumCliquesEntryInt cliques a.val b.val :=
      hScatter a.val (List.mem_range.mpr a.isLt) b.val (List.mem_range.mpr b.isLt)
    simp only [Matrix.map_apply, matOfLists, hab, sumCliquesEntryInt]
    have hsum_list : ∀ (l : List ChordalCliqueCert) (f : ChordalCliqueCert → ℤ),
        ((l.map f).sum : ℝ) = ∑ j : Fin l.length, (f l[j] : ℝ) := by
      intro l f
      induction l with
      | nil => simp
      | cons x xs ih =>
          simp only [List.map_cons, List.sum_cons, Int.cast_add, List.length_cons]
          rw [Fin.sum_univ_succ]
          simpa using congrArg ((f x : ℝ) + ·) ih
    rw [hsum_list]
    refine Finset.sum_congr rfl fun j _ => ?_
    simp only [cliqueScatterEntryInt, C, Matrix.map_apply, matOfLists]
    rw [list_sum_map_range, Int.cast_sum]
    refine Finset.sum_congr rfl fun u _ => ?_
    by_cases hu : cliques[j].indices.getD u.val 0 = a.val
    · have hσu : σ j u = a := Fin.ext hu
      have hbeq_u : (cliques[j].indices.getD u.val 0 == a.val) = true := beq_iff_eq.mpr hu
      rw [if_pos hbeq_u, list_sum_map_range, Int.cast_sum]
      refine Finset.sum_congr rfl fun v _ => ?_
      by_cases hv : cliques[j].indices.getD v.val 0 = b.val
      · have hσv : σ j v = b := Fin.ext hv
        have hbeq_v : (cliques[j].indices.getD v.val 0 == b.val) = true := beq_iff_eq.mpr hv
        rw [if_pos hbeq_v, if_pos ⟨hσu, hσv⟩]
      · have hσv : σ j v ≠ b := fun heq => hv (congr_arg Fin.val heq)
        have hbeq_v : (cliques[j].indices.getD v.val 0 == b.val) = false := beq_false_of_ne hv
        rw [if_neg (by rw [hbeq_v]; decide), if_neg (fun h => hσv h.2), Int.cast_zero]
    · have hσu : σ j u ≠ a := fun heq => hu (congr_arg Fin.val heq)
      have hbeq_u : (cliques[j].indices.getD u.val 0 == a.val) = false := beq_false_of_ne hu
      rw [if_neg (by rw [hbeq_u]; decide), Int.cast_zero]
      symm
      exact Finset.sum_eq_zero fun v _ => if_neg (fun h => hσu h.1)
  · -- Per-clique Rump–Gershgorin positivity
    exact (posDef_of_checkCongruenceGershgorinInt (hcl_ok j).2).posSemidef

/-- **One-shot Chordal Sum-of-Cliques Mixed Floquet-QCQP Upper Bound Theorem**:
    Combines `IntMixedQCQP.bound_of_certMatrix_psd` with `posSemidef_of_checkChordalCertInt`. -/
theorem IntMixedQCQP.bound_of_checkChordalCongruenceInt (P : IntMixedQCQP)
    (denPhi tNum tDen : ℤ) (φEqNum φLeNum : List ℤ) (cliques : List ChordalCliqueCert)
    (hdenP : 0 < P.denP) (hdenPhi : 0 < denPhi) (htDen : 0 < tDen)
    (hEqLen : φEqNum.length = P.eqCons.length)
    (hLeLen : φLeNum.length = P.leCons.length)
    (hle_check : φLeNum.all (fun w => decide (0 ≤ w)) = true)
    (hcheck : checkChordalCertInt (P.n + 1)
      (assembleMixedCertMatrixInt P denPhi tNum tDen φEqNum φLeNum) cliques = true)
    (x : Fin P.n → ℝ)
    (hEq : ∀ k : Fin P.eqCons.length, (P.toRealEq k).eval x = 0)
    (hLe : ∀ j : Fin P.leCons.length, (P.toRealLe j).eval x ≤ 0) :
    P.toRealObj.eval x ≤ (tNum : ℝ) / (tDen : ℝ) :=
  P.bound_of_certMatrix_psd denPhi tNum tDen φEqNum φLeNum hdenP hdenPhi htDen
    hEqLen hLeLen (all_nonneg_of_check hle_check)
    (posSemidef_of_checkChordalCertInt hcheck) x hEq hLe

end EMFloquetCert
