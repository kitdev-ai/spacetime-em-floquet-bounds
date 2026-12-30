import EMFloquetCert

/-!
# Campaign 19 Axiom Audit Script
Prints all axioms used by every core theorem and every concrete machine-checked certificate.
Every single theorem MUST depend exclusively on `[propext, Classical.choice, Quot.sound]`
(zero `sorryAx`, zero `Lean.ofReduceBool` / `native_decide`, zero custom axioms).
-/

-- 1. Shlivinski–Hadad 3-Metric & Discrete D-B Yee Energy Conservation Theorems
#print axioms EMFloquetCert.rozanov_const_bounds
#print axioms EMFloquetCert.rozanov_eq_parallel_RL_bode_fano
#print axioms EMFloquetCert.static_rozanov_beats_iff
#print axioms EMFloquetCert.harmonic_mean_le_arith_mean
#print axioms EMFloquetCert.carrier_log_refl_ge_total_log_refl
#print axioms EMFloquetCert.discrete_db_yee_exact_energy_balance
#print axioms EMFloquetCert.discrete_db_yee_sum_energy_balance

-- 1b. Cauchy–Floquet Non-Magnetic CW No-Go Theorem & Bode–Fano Separation
#print axioms EMFloquetCert.harmonicMean_const_one
#print axioms EMFloquetCert.harmonicMean_lt_arithMean_of_nonconst
#print axioms EMFloquetCert.dc_faraday_pec_forces_zero_E
#print axioms EMFloquetCert.floquet_stability_decouples_harmonics
#print axioms EMFloquetCert.dc_magnetic_flux_const_and_mu_eff
#print axioms EMFloquetCert.low_freq_faraday_pec_S00_deriv
#print axioms EMFloquetCert.harmonicMean_unit_permeability
#print axioms EMFloquetCert.harmonicMean_le_and_lt_arithMean
#print axioms EMFloquetCert.blaschke_norm_eq_one_on_real
#print axioms EMFloquetCert.blaschke_norm_lt_one_uhp
#print axioms EMFloquetCert.blaschke_log_deriv_im_pos
#print axioms EMFloquetCert.blaschke_wavelength_penalty_eq
#print axioms EMFloquetCert.cauchy_blaschke_upper_bound
#print axioms EMFloquetCert.cauchy_blaschke_eq_iff_min_phase
#print axioms EMFloquetCert.carrier_norm_le_total_refl
#print axioms EMFloquetCert.cw_finite_band_hierarchy
#print axioms EMFloquetCert.cauchy_floquet_nonmagnetic_cw_nogo
#print axioms EMFloquetCert.cauchy_floquet_modulated_mu_nogo
#print axioms EMFloquetCert.bode_fano_reactance_enlarges_ceiling
#print axioms EMFloquetCert.bode_fano_unconditional_floquet_stability
#print axioms EMFloquetCert.shlivinski_hadad_sinusoid_gt_one
#print axioms EMFloquetCert.rozanov_vs_bode_fano_separation

-- 2. Sparse Coupled-Harmonic Floquet-QCQP & Chordal Sum-of-Cliques Theorems
#print axioms EMFloquetCert.IntMixedQCQP.bound_of_certMatrix_psd
#print axioms EMFloquetCert.IntMixedQCQP.bound_of_checkCongruenceGershgorinInt
#print axioms EMFloquetCert.posSemidef_of_checkChordalCertInt
#print axioms EMFloquetCert.IntMixedQCQP.bound_of_checkChordalCongruenceInt

-- 3. Discrete Lyapunov–Floquet Stability & Perturbation Margin Theorems
#print axioms EMFloquetCert.lyapunov_one_step_contraction
#print axioms EMFloquetCert.lyapunov_contraction_of_psd
#print axioms EMFloquetCert.lyapunov_tendsto_zero
#print axioms EMFloquetCert.lyapunov_real_eig_le_rho
#print axioms EMFloquetCert.lyapunov_perturbation_sound
#print axioms EMFloquetCert.lyapunov_perturbation_of_checkInt

-- 4. Concrete Machine-Checked Certificates
#print axioms EMFloquetCert.Certificates.StaticLTIBoundCert.staticLTI_cert_bound
#print axioms EMFloquetCert.Certificates.FloquetQCQPBoundCert.floquetCool_cert_bound
#print axioms EMFloquetCert.Certificates.ChordalCliqueBoundCert.chordal_cert_bound
#print axioms EMFloquetCert.Certificates.LyapunovChampionCert.champion_lyapunov_perturbation_contraction
