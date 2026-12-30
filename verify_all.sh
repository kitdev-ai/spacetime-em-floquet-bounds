#!/usr/bin/env bash
# End-to-end CPU-only verification script for spacetime-em-floquet-bounds (v1.0.1).
# Works both at the root of the standalone public repository and inside
# campaigns/c19_spacetime_rozanov/release/ in the development monorepo.
#
# Prerequisites:
#   - Python 3.12+ with numpy, scipy, matplotlib (`pip install -r requirements.txt`)
#   - Lean 4 toolchain manager `elan` (https://github.com/leanprover/elan) for Lean 4.36.0
# Runtime: ~30 s after first-time Mathlib cache setup (`lake exe cache get` runs
# automatically if `.lake/packages/mathlib/.lake/build` is missing).
set -euo pipefail

export CUDA_VISIBLE_DEVICES=""
export OPENBLAS_NUM_THREADS=1
export OMP_NUM_THREADS=1

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Locate campaign directory and Lean directory cleanly (standalone root or monorepo layout)
if [ -f "$SCRIPT_DIR/campaigns/c19_spacetime_rozanov/run_referee_p0_audits.py" ]; then
  REPO_ROOT="$SCRIPT_DIR"
  CAMPAIGN_DIR="$REPO_ROOT/campaigns/c19_spacetime_rozanov"
elif [ -f "$SCRIPT_DIR/../run_referee_p0_audits.py" ]; then
  CAMPAIGN_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
  REPO_ROOT="$(cd "$CAMPAIGN_DIR/../.." && pwd)"
else
  REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
  CAMPAIGN_DIR="$REPO_ROOT/campaigns/c19_spacetime_rozanov"
fi

if [ -d "$REPO_ROOT/lean_c19" ]; then
  LEAN_DIR="$REPO_ROOT/lean_c19"
elif [ -d "$CAMPAIGN_DIR/lean_c19" ]; then
  LEAN_DIR="$CAMPAIGN_DIR/lean_c19"
else
  echo "ERROR: Could not locate lean_c19/ directory." >&2
  exit 1
fi

# Resolve Python with numpy & scipy (prefer PYTHON_BIN env override, then python3 on PATH)
PYTHON_BIN="${PYTHON_BIN:-}"
if [ -z "$PYTHON_BIN" ]; then
  if command -v python3 >/dev/null 2>&1 && python3 -c "import numpy, scipy" >/dev/null 2>&1; then
    PYTHON_BIN="$(command -v python3)"
  elif [ -x "$REPO_ROOT/.envs/lab/bin/python" ]; then
    PYTHON_BIN="$REPO_ROOT/.envs/lab/bin/python"
  else
    echo "ERROR: python3 with numpy and scipy not found. Run: pip install -r requirements.txt" >&2
    exit 1
  fi
fi

# Resolve lake on PATH (requires `elan`; supports optional ELAN_HOME override)
if ! command -v lake >/dev/null 2>&1; then
  if [ -n "${ELAN_HOME:-}" ] && [ -x "$ELAN_HOME/bin/lake" ]; then
    export PATH="$ELAN_HOME/bin:$PATH"
  elif [ -x "$HOME/.elan/bin/lake" ]; then
    export PATH="$HOME/.elan/bin:$PATH"
  fi
fi

echo "=================================================================="
echo "  spacetime-em-floquet-bounds v1.0.1 — End-to-End CPU Verification"
echo "  Python:   $PYTHON_BIN"
echo "  Campaign: $CAMPAIGN_DIR"
echo "  Lean dir: $LEAN_DIR"
echo "=================================================================="

echo ""
echo "[1/4] Running Physics, Sub-Threshold Gain & 16-Phase Pulse Audit (~17s)..."
"$PYTHON_BIN" "$CAMPAIGN_DIR/run_referee_p0_audits.py"

echo ""
echo "[2/4] Auditing JSON Monotonicity, Gate 4, n_t=4 DFT Residual & Relative Paths..."
"$PYTHON_BIN" - "$CAMPAIGN_DIR" <<'PY'
import json, sys
from pathlib import Path

cdir = Path(sys.argv[1])
rdir = cdir / "results"

g0 = json.loads((rdir / "gate0_verification.json").read_text())
p0 = json.loads((rdir / "referee_p0_audits.json").read_text())
w2 = json.loads((rdir / "wave2_qcqp_atlas.json").read_text())
m2 = json.loads((rdir / "metagrating_2d_floquet_results.json").read_text())
w3 = json.loads((rdir / "wave3_lean_export_meta.json").read_text())

assert g0["all_passed"] is True, "Gate 0 failed"
assert p0["p0_2_subthreshold_gain"]["proves_gain_while_stable"] is True
assert p0["p0_2_subthreshold_gain"]["max_abs_S00"] > 1.10
assert p0["p0_2_subthreshold_gain"]["rho_M_k640"] < 0.95
assert p0["p0_6_regime2_phase_wings"]["I_pulse_peak"] > 21.9
assert p0["p0_6_regime2_phase_wings"]["eta_pulse_phase_avg"] < 1.0

# 1D QCQP strict monotonicity check
assert w2["strict_monotonicity_passed"] is True
atlas1 = w2["bound_atlas"]
by1 = {(r["mod_frac"], r["p_pump_max"]): r for r in atlas1}
mods = sorted(set(r["mod_frac"] for r in atlas1))
pvals = sorted(set(r["p_pump_max"] for r in atlas1))
for i in range(len(mods) - 1):
    assert by1[(mods[i], 0.0)]["B_LTI"] <= by1[(mods[i+1], 0.0)]["B_LTI"] + 1e-12
    for p in pvals:
        assert by1[(mods[i], p)]["B_Floquet"] <= by1[(mods[i+1], p)]["B_Floquet"] + 1e-12
for m in mods:
    assert by1[(m, 0.0)]["B_LTI"] <= by1[(m, 0.0)]["B_Floquet"] + 1e-12
    for j in range(len(pvals) - 1):
        assert by1[(m, pvals[j])]["B_Floquet"] <= by1[(m, pvals[j+1])]["B_Floquet"] + 1e-12
    assert by1[(m, 0.0)]["refined_max_w_pump"] <= 1e-12
for r in atlas1:
    assert r["gate4_consistent"] is True
    assert r["A_verlan_refined"] <= r["B_Floquet"] + 1e-9

# 2D metagrating + 2D QCQP strict monotonicity check
assert m2["all_gates_passed"] is True
assert m2["qcqp_2d_dual_sdp"]["strict_monotonicity_passed"] is True
assert m2["qcqp_2d_dual_sdp"]["all_gate4_passed"] is True
flag = [r for r in m2["realistic_varactor_sweep"] if r["ratio_target"] == 10.0 and "3-harmonic" in r["waveform"]][0]
assert abs(flag["G_eff"] - 1.0) < 1e-12
assert flag["eta_bf_0_vs_port_pi"] > 1.68 and flag["eta_bf_tot_vs_port_pi"] > 1.18
assert flag["eta_roz_0_cw"] <= 1.0

# Lean 4 export n_t=4 DFT residual (< 1e-13) + relative paths check
fq = w3["floquet_qcqp_cert"]
assert fq["n_t"] == 4 and fq["max_coeff_quant_err"] < 1e-12 and fq["max_eq_bg_err"] < 1e-13
for k in ("static_lti_cert", "floquet_qcqp_cert", "chordal_clique_cert", "lyapunov_champion_cert"):
    assert not w3[k]["path"].startswith("/"), f"Absolute path found in {k}: {w3[k]['path']}"
ly = w3["lyapunov_champion_cert"]
assert ly["k_steps"] == 640 and ly["delta_exact"] < ly["delta_cert"] and ly["rho_rig_cert_bound"] < 1.0

print("  PASS: Gate 0, physics audits, 1D/2D QCQP strict monotonicity (0% violations),")
print("        2D 10x 3-harmonic metagrating, n_t=4 DFT residual (<1e-13) & relative paths.")
PY

echo ""
echo "[3/4] Static Lean 4 Hygiene Check (0 sorry, 0 native_decide, 0 custom axioms in code)..."
"$PYTHON_BIN" - "$LEAN_DIR" <<'PY'
import re, sys
from pathlib import Path

lean_dir = Path(sys.argv[1])
forbidden = re.compile(r"\b(sorry|admit|native_decide|implemented_by|unsafe)\b|^\s*axiom\b", re.MULTILINE)

def strip_lean_comments(src: str) -> str:
    out, i, depth, n = [], 0, 0, len(src)
    while i < n:
        if depth == 0 and src[i:i+2] == "--":
            while i < n and src[i] != "\n":
                i += 1
        elif src[i:i+2] == "/-":
            depth += 1
            i += 2
        elif depth > 0 and src[i:i+2] == "-/":
            depth -= 1
            i += 2
        else:
            if depth == 0:
                out.append(src[i])
            i += 1
    return "".join(out)

hits = []
for sub in ("EMBounds", "EMFloquetCert"):
    for p in sorted((lean_dir / sub).rglob("*.lean")):
        code = strip_lean_comments(p.read_text())
        for m in forbidden.finditer(code):
            hits.append(f"{p.relative_to(lean_dir)}: {m.group(0)}")
if hits:
    print("ERROR: Forbidden token found in Lean 4 code:\n  " + "\n  ".join(hits), file=sys.stderr)
    sys.exit(1)
print("  PASS: Zero sorry / admit / native_decide / custom axioms in all Lean 4 code.")
PY

echo ""
echo "[4/4] Running Standalone Lean 4.36.0 Kernel Build & 43-Theorem Axiom Audit..."
if ! command -v lake >/dev/null 2>&1; then
  echo "ERROR: 'lake' not found on PATH. Install elan (https://github.com/leanprover/elan) or set ELAN_HOME." >&2
  exit 1
fi
(
  cd "$LEAN_DIR"
  if [ ! -d ".lake/packages/mathlib/.lake/build" ]; then
    echo "  Mathlib prebuilt cache not found; fetching via 'lake exe cache get' (first-time setup)..."
    lake exe cache get
  fi
  lake build
  AXIOM_OUT="$(lake env lean scripts/check_axioms.lean 2>&1)"
  "$PYTHON_BIN" - "$AXIOM_OUT" <<'PY'
import re, sys
txt = sys.argv[1]
allowed = {"propext", "Classical.choice", "Quot.sound"}
decls = re.findall(r"'([^']+)'\s+depends on axioms:\s*\[([^\]]+)\]", txt, re.DOTALL)
assert len(decls) == 43, f"Expected 43 theorem declarations, got {len(decls)}\n{txt}"
bad = []
for name, axs in decls:
    aset = {a.strip() for a in axs.split(",") if a.strip()}
    if not aset.issubset(allowed):
        bad.append(f"{name}: {sorted(aset - allowed)}")
if bad:
    print("ERROR: Non-standard axioms detected:\n  " + "\n  ".join(bad), file=sys.stderr)
    sys.exit(1)
print(f"  PASS: All {len(decls)}/43 Lean 4.36.0 theorems depend exclusively on [propext, Classical.choice, Quot.sound].")
PY
)

echo ""
echo "=================================================================="
echo "  ALL 4 VERIFICATION STAGES PASSED (100% CPU-ONLY, ZERO GPU)"
echo "=================================================================="
