# POWL 2.0 Single Source of Truth (SSOT) Contract

**Status:** Active (`PARTIAL_ALIVE`, `ga_eligible = false`, `LEAN_EMIT_PHASE0_NO_TRANS_VALIDATOR`, `SHA-512-CHAIN-PHASE0`)  
**Authority:** `/Users/sac/POWL` (`powlFormal`, Lean `v4.37.1`)  
**Last Verified Against Disk:** 2026-12-22

This document declares `/Users/sac/POWL` as the **canonical Single Source of Truth (SSOT)** for POWL 2.0 operators, the reserved refusal band, trace-language semantics, normalization obligations, and downstream lowering contracts. Downstream repositories mirror or lower from `/Users/sac/POWL`; none may redefine operator discriminants, refusal codes, or admission invariants independently.

---

## 1. Authoritative Surface in `/Users/sac/POWL`

| Concern | Authoritative Module | Key Definitions |
| --- | --- | --- |
| Wire operator discriminants (`0..=8`) | `powl/CoreBridge.lean` | `POWL.CoreBridge.Powl8Tag`, `toUInt8`, `fromUInt8`, `isValidTag`, `modelTypeToPowl8`, `rawModelToPowl8` |
| Syntax & admission standing | `powl/Model.lean` | `ModelType`, `Attributes`, `Activity`, `RawModel`, `RawModel.WellFormed`, `Model`, `Interpretation` |
| Frequency bounds | `powl/Foundation/Frequency.lean` | `Frequency`, `Allows`, `IsSkippable`, `IsUnbounded`, `IsRepeatable`, `once`, `optional`, `oneOrMore`, `zeroOrMore` |
| Graph relations & bounds | `powl/Foundation/Relation.lean` | `Digraph`, `StrictPartialOrder`, `IndexedGraph`, `ReferencesInBounds`, `BoundaryConnected`, `HasBoundaries` |
| Trace-language semantics | `powl/Semantics/Language.lean` | `Trace`, `Language`, `epsilon`, `atom`, `choice`, `seq`, `Interleaves`, `parallel`, `power`, `star`, `boundedPower` |
| Normalization contract | `powl/Process/Normalization.lean` | `RewriteKind`, `Step`, `Sound`, `Normalizer`, `PreservesLanguage`, `Idempotent` |
| Python runtime refusals | `powl/execution/refusals.py` | `PowlRefusal` (`StrEnum`) |
| Root Lean umbrella | `POWL.lean` | Re-exports foundation, semantics, model, process, repository coverage, and examples |

The Python package (`powl/`) remains the executable discovery, replay, and visualization implementation. Standing begins only after raw syntax satisfies `RawModel.WellFormed` (references in bounds, acyclicity and transitive reduction for `partialOrder`, non-empty boundaries and boundary connectivity for `choiceGraph`, and recursive well-formedness of all children).

---

## 2. Canonical Operator Discriminants (`0..=8`)

Every POWL 2.0 wire encoding uses the fixed-width 1-byte `UInt8` discriminant defined by `POWL.CoreBridge.Powl8Tag` (`powl/CoreBridge.lean`). Bytes strictly greater than `8` (`tag > 8`) MUST fail closed (`fromUInt8 b = none`, conceptually mapping to the locally reserved refusal code `0xEC01`; see Section 3).

| Discriminant (`UInt8`) | Constructor | Composite | Bridge Refinement from `POWL.Model` |
| --- | --- | --- | --- |
| `0` | `noOp` | `false` | Wire-level identity / no-operation |
| `1` | `act` | `false` | `ModelType.activity`, `RawModel.activity a` with `a.IsObservable` (`label = some _`) |
| `2` | `choice` | `true` | Exclusive/nondeterministic choice combinator |
| `3` | `parallel` | `true` | `ModelType.partialOrder`, `RawModel.partialOrder _ _` |
| `4` | `join` | `true` | Parallel join / synchronization combinator |
| `5` | `loop` | `true` | Iterative loop combinator |
| `6` | `block` | `true` | Block-structured sequential/composite wrapper |
| `7` | `silent` | `false` | `RawModel.activity a` with `a.IsSilent` (`label = none`, τ) |
| `8` | `choiceGraph` | `true` | `ModelType.choiceGraph`, `RawModel.choiceGraph _ _` (non-block-structured) |

### Proven Bridge Laws (`powl/CoreBridge.lean`)

- **Range bound:** `∀ t : Powl8Tag, t.toUInt8 ≤ 8` (`toUInt8_le_eight`).
- **Round-trip:** `∀ t : Powl8Tag, fromUInt8 t.toUInt8 = some t` (`fromUInt8_toUInt8`).
- **Injectivity:** `a.toUInt8 = b.toUInt8 → a = b` (`toUInt8_injective`).
- **Inverse round-trip:** `fromUInt8 b = some t → t.toUInt8 = b` (`toUInt8_of_fromUInt8`).
- **Fail-closed refusal:** `8 < b → fromUInt8 b = none` (`fromUInt8_eq_none_of_gt`).
- **Exact validity:** `isValidTag b = (fromUInt8 b).isSome` and `(fromUInt8 b).isSome = true ↔ b ≤ 8`.
- **Silent refinement:** `rawModelToUInt8 (.activity a) = 7 ↔ a.IsSilent` and `rawModelToUInt8 (.activity a) = 1 ↔ a.IsObservable`.
- **`ModelType` coherence:** `rawModelToUInt8_refines_modelType` proves agreement with `modelTypeToUInt8` on `partialOrder`, `choiceGraph`, and observable activities, with silent activities refined to `7`.

`modelTypeFromUInt8` accepts only `{1, 3, 8}` and rejects all other bytes fail-closed.

---

## 3. Locally Reserved Refusal Band (`0xEC01..0xEC07`)

POWL 2.0 **locally reserves** the closed 16-bit wire refusal band **`0xEC01..0xEC07`** in `PowlCore.RefusalCodes` (`/Users/sac/chatman-lean-core/PowlCore/RefusalCodes.lean`) and `POWL.CoreBridge.PowlRefusal` (`/Users/sac/POWL/powl/CoreBridge.lean`). This band is **not yet registered** in `/Users/sac/sjira/rules/graphlaw/refusal_registry.toml` (verified on disk: zero `0xEC01..0xEC07` entries in `refusal_registry.toml`). It is numerically disjoint from `sjira` (`0xE501` = `UNGROUNDED_FACT`), `tks` (`0xE102..0xE90B`), and `lean2ex` (`0xEB01..0xEB10`).

| Wire Code (`UInt16`) | `PowlCore.RefusalCodes.PowlRefusal` | Meaning |
| --- | --- | --- |
| `0xEC01` | `invalidOp` | Operator tag outside `0..=8` or unsupported node type |
| `0xEC02` | `disabledTransition` | Transition fired while not enabled under current marking/guard |
| `0xEC03` | `overflow` | Arithmetic or step/transition budget overflow |
| `0xEC04` | `invalidBounds` | Frequency or graph reference bounds violated (`min > max` or out-of-range node index) |
| `0xEC05` | `staleOrUsed` | Stale token, epoch, or already-consumed capability/envelope |
| `0xEC06` | `invalidCounts` | Replay or multiplicity counts inconsistent with declared bounds |
| `0xEC07` | `nonCanonicalPair` | Unordered or non-canonical pair violating canonical representation rules |

### Python Runtime Refusal Mapping (`powl/execution/refusals.py`)

`powl.execution.refusals.PowlRefusal` enumerates execution-layer violations raised by `powl.execution.engine`:

- `NO_START_NODES` (boundary/graph admission violation)
- `CHOOSER_RETURNED_UNOFFERED_OPTION` (chooser returned a successor outside the offered set)
- `CHOICE_GRAPH_DISCONNECTED` (violates `IndexedGraph.BoundaryConnected`)
- `MAX_STEPS_EXCEEDED` (step-budget exhaustion; aligns with `0xEC03` `overflow`)
- `UNSUPPORTED_NODE_TYPE` (aligns with `0xEC01` `invalidOp`)
- `TRANSITION_BUDGET_EXHAUSTED` (reserved; reuse `MAX_STEPS_EXCEEDED` rather than duplicating today)
- `CONFORMANCE_DIVERGENCE` (reserved for conformance-checker phase)

Formal registration of `0xEC01..0xEC07` itself — as well as any new refusal code outside `0xEC01..0xEC07` — requires a coordinated allocation in the authoritative registry (`/Users/sac/sjira/rules/graphlaw/refusal_registry.toml`) and must never collide with `0xE501` (`UNGROUNDED_FACT`).

---

## 4. Semantics Contract (`powl/Semantics/Language.lean`, `powl/Model.lean`)

Semantics are defined over trace languages `Language α := Set (List α)` via explicit `POWL.Interpretation`:

- **Silent activity (τ):** `a.IsSilent → denote (.activity a) = Language.epsilon` (`{[]}`).
- **Observable activity:** `a.label = some label → denote (.activity a) = Language.atom label` (`{[label]}`).
- **Choice:** `Language.choice languages = ⋃₀ languages`.
- **Sequence:** `Language.seq left right = {w | ∃ u ∈ left, ∃ v ∈ right, w = u ++ v}` with proven left/right `epsilon` identity laws (`seq_epsilon_left`, `seq_epsilon_right`).
- **Concurrency (interleaving):** `Language.parallel left right` is the set of all order-preserving interleavings witnessed by `Language.Interleaves`.
- **Iteration:** `power body n` is exact `n`-fold sequential composition (`power body 0 = epsilon`); `star body` is Kleene closure `⋃ n, power body n`; `boundedPower body frequency` restricts `n` to `frequency.Allows n`.
- **Frequency bounds:** `Frequency.Allows f count` holds iff `f.min ≤ count` and `(f.max = some upper → count ≤ upper)`, with `Frequency.valid` enforcing `min ≤ upper`.

### Proof-State Discipline

Unproved Python execution, discovery, conversion, and conformance claims are modeled as explicit Lean predicates/structures rather than axioms. In particular, `powl.execution` replay soundness (respecting `min_freq`/`max_freq` budgets, offered `ChoiceGraph` successors, and valid final states) remains an explicit open proof obligation.

---

## 5. Normalization Contract (`powl/Process/Normalization.lean`)

Normalization operates as a total transformation over admitted `Model Label` values via `Normalization.Normalizer`. Every rewrite step belongs to one of the seven canonical `RewriteKind` families:

1. `removeSimpleTau`
2. `markSkippable`
3. `abstractSelfLoop`
4. `abstractStronglyConnectedComponent`
5. `sequentializeChoiceGraph`
6. `flattenPartialOrder`
7. `mergeFrequency`

Every normalizer MUST satisfy two formal obligations:

- **Language preservation (`PreservesLanguage`):** `∀ model, sem.Equivalent (normalizer.normalize model).raw model.raw` (syntax may change; denoted trace language may not).
- **Idempotence (`Idempotent`):** `∀ model, normalizer.normalize (normalizer.normalize model) = normalizer.normalize model`.

---

## 6. Downstream Lowering Contracts

Downstream consumers treat `/Users/sac/POWL` as read-only upstream truth. All integrity digests binding emitted or lowered artifacts MUST use full 128-character lowercase hex `SHA-512` (`shasum -a 512`, `sha512:` ABI v2 prefix).

| Downstream Target | Role | Contract & Required Alignment |
| --- | --- | --- |
| `chatman-lean-core/PowlCore` | Zero-dependency Lean 4 core wire model | `PowlCore.Powl8Op` mirrors `POWL.CoreBridge.Powl8Tag` verbatim (`0..=8`, pure structural wire model, no execution effects). `PowlCore.RefusalCodes` holds the local Lean encoding of `0xEC01..0xEC07` (not yet registered in `sjira/rules/graphlaw/refusal_registry.toml`) with proven `fromCode_toCode`, `toCode_in_band`, and `no_0xE501_collision`. |
| `wasm4pm-compat` | `#![no_std]` Rust / WASM wire compatibility layer | `~/wasm4pm-compat/src/powl8_op.rs` encodes `Powl8Op` discriminants `0..=8` and returns `Err(Powl8OpError::InvalidDiscriminant)` for bytes outside `0..=8` — it does **not** return `0xEC01` directly. `InvalidDiscriminant` maps conceptually to the locally reserved `0xEC01`, pending `sjira` registration. |
| `mfw/pc-powl2` | Proof-carrying POWL 2.0 consumer / runtime projection | Must consume admitted `Powl8Tag` discriminants and `0xEC01..0xEC07` refusal codes without re-indexing operators or weakening `WellFormed` / frequency preconditions. |
| `ex4pm/formal` | Formal verification / Elixir process-mining bridge | Must preserve operator tags `0..=8`, refusal band `0xEC01..0xEC07`, trace-language semantics, and normalization soundness obligations without introducing conflicting definitions. |

### Change-Control Rule

Any change to:

1. `Powl8Tag` constructors or `UInt8` tags (`0..=8`),
2. the `0xEC01..0xEC07` refusal band,
3. `RawModel.WellFormed` or `Frequency` invariants, or
4. `Language` denotations / `RewriteKind` normalization laws

MUST land in `/Users/sac/POWL` first, update this contract, and then propagate downstream to `chatman-lean-core/PowlCore`, `wasm4pm-compat`, `mfw/pc-powl2`, and `ex4pm/formal` with paired Red Witnesses confirming fail-closed rejection of invalid discriminants and refusal codes.

---

## 7. Honest Standing & Limits

- `PARTIAL_ALIVE`
- `ga_eligible = false`
- `LEAN_EMIT_PHASE0_NO_TRANS_VALIDATOR`: no translation validation currently links Lean theorems to emitted Rust/Elixir/WASM ASTs.
- `SHA-512-CHAIN-PHASE0`: integrity digests use full 128-lowercase-hex `SHA-512` (`shasum -a 512`, `sha512:` ABI v2 prefix).
- `0xEC01..0xEC07` is locally reserved in `PowlCore.RefusalCodes` and `POWL.CoreBridge.PowlRefusal` only; it is **not yet registered** in `/Users/sac/sjira/rules/graphlaw/refusal_registry.toml` (disjoint from `0xE501` = `UNGROUNDED_FACT`).
- `~/wasm4pm-compat/src/powl8_op.rs` returns `Powl8OpError::InvalidDiscriminant`, not numeric `0xEC01` (conceptual mapping only, pending `sjira` registration).
- No claim of full verification of the Python discovery, conversion, or replay algorithms is asserted by this contract.
- All downstream lowering gates require explicit positive checks paired with non-zero-exit negative controls (Red Witnesses).
