# POWL 2.0 — Canonical Source of Truth

`/Users/sac/POWL` is the canonical **POWL 2.0** (Partially Ordered Workflow Language 2.0)
source of truth for the Lean 4 formalization, the `Powl8Tag` wire-tag bridge, and the
upstream POWL Miner reference tree.

## Canonical Surface

| Artifact | Role |
| --- | --- |
| `lean-toolchain` | Pinned Lean toolchain: `leanprover/lean4:v4.37.1` (with `mathlib` `v4.37.1` in `lakefile.toml`). |
| `POWL.lean`, `powl/` | Proof-oriented Lean 4 formalization (`powlFormal` / `POWL` lib + `powlVerifier` executable). |
| `powl/CoreBridge.lean` | Fixed-width `UInt8` wire-tag bridge (`POWL.CoreBridge.Powl8Tag`, `0..=8`) connecting `POWL.ModelType` and `POWL.RawModel` to `PowlCore.Powl8Op` (silent `τ` activities refine to tag `7`, observable activities to `1`). |
| `docs/SSOT_CONTRACT.md` | Authoritative SSoT contract governing upstream/downstream sync and compatibility boundaries. |
| `README_LEAN.md` | Detailed boundary, proof-state discipline, and verification-rail documentation for the Lean 4 tree. |

## Downstream Consumers

Downstream repositories consume definitions, wire discriminants, and contract
invariants from `/Users/sac/POWL` rather than maintaining divergent copies:

- `chatman-lean-core/PowlCore` — fixed-width `Powl8Op` (`0..=8`) kernel/emitter surface aligned with `powl/CoreBridge.lean`
- `wasm4pm-compat` — 1-byte `Powl8Op` wire format consumer
- `mfw/pc-powl2` — proof-carrying POWL 2.0 consumer
- `ex4pm/formal` — formalization consumer

## Standing Flags (Honest Status)

```toml
standing = "PARTIAL_ALIVE"
ga_eligible = false
emit_status = "LEAN_EMIT_PHASE0_NO_TRANS_VALIDATOR"
```

- `PARTIAL_ALIVE`: typed Lean 4 domains, kernel proofs, and the `Powl8Tag` refinement bridge are in place; not all upstream Python discovery/conversion algorithms are proved sound or complete (see `README_LEAN.md`).
- `ga_eligible = false`: do not claim GA readiness.
- `LEAN_EMIT_PHASE0_NO_TRANS_VALIDATOR`: Phase-0 forward emission carries no translation validator linking Lean theorems to emitted target ASTs.

## Build (Pinned Toolchain)

Use the pinned Lean 4.37.1 toolchain binaries (not bare `PATH` shims):

```bash
/Users/sac/.elan/toolchains/leanprover--lean4---v4.37.1/bin/lake build
/Users/sac/.elan/toolchains/leanprover--lean4---v4.37.1/bin/lake exe powlVerifier
```

`lakefile.toml` requires `mathlib` at `v4.37.1` and local path dependency `chatman_lean_core` (`/Users/sac/chatman-lean-core`).

## Upstream POWL Miner (Provenance)

This checkout is the operator fork carrying the Lean 4 formalization. The upstream
**POWL Miner** (Streamlit app `app.py`, Docker image `ghcr.io/humam-kourani/powl:latest`,
Python package `powl`, and `examples/`) implements process discovery from event logs
leveraging POWL 2.0 with BPMN and Petri net (PNML) export.

- Paper: [Unlocking Non-Block-Structured Decisions: Inductive Mining with Choice Graphs](https://arxiv.org/abs/2505.07052)
- Hosted demo: [https://powl-miner.streamlit.app/](https://powl-miner.streamlit.app/)
- Third-party licenses: bundles [bpmn-auto-layout](https://www.npmjs.com/package/bpmn-auto-layout) (MIT); see `THIRD_PARTY_LICENSES.txt`.
