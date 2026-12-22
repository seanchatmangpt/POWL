import POWL.CoreBridge

set_option autoImplicit false

namespace POWL.EmitManifest

open POWL.CoreBridge

/-! ### Manifest entry structures -/

/-- Canonical SSoT manifest entry for a `Powl8Tag` wire discriminant (`0..=8`). -/
structure Powl8Entry where
  tag : UInt8
  ctor : Powl8Tag
  name : String
  deriving DecidableEq, Repr

/-- Canonical SSoT manifest entry for a `PowlRefusal` wire code (`0xEC01..0xEC07`). -/
structure PowlRefusalEntry where
  code : UInt16
  ctor : PowlRefusal
  name : String
  deriving DecidableEq, Repr

/-- Canonical SSoT manifest entry for a `MoveKindTag` wire discriminant (`0..=3`). -/
structure MoveKindEntry where
  tag : UInt8
  ctor : MoveKindTag
  name : String
  cost : UInt64
  isCostFree : Bool
  deriving DecidableEq, Repr

/-! ### Exact constructor name projections -/

/-- Exact constructor identifier for each `Powl8Tag` variant. -/
def powl8CtorName : Powl8Tag → String
  | .noOp        => "noOp"
  | .act         => "act"
  | .choice      => "choice"
  | .parallel    => "parallel"
  | .join        => "join"
  | .loop        => "loop"
  | .block       => "block"
  | .silent      => "silent"
  | .choiceGraph => "choiceGraph"

/-- Exact constructor identifier for each `PowlRefusal` variant. -/
def powlRefusalCtorName : PowlRefusal → String
  | .invalidOp          => "invalidOp"
  | .disabledTransition => "disabledTransition"
  | .overflow           => "overflow"
  | .invalidBounds      => "invalidBounds"
  | .staleOrUsed        => "staleOrUsed"
  | .invalidCounts      => "invalidCounts"
  | .nonCanonicalPair   => "nonCanonicalPair"

/-- Exact constructor identifier for each `MoveKindTag` variant. -/
def moveKindCtorName : MoveKindTag → String
  | .sync        => "sync"
  | .logOnly     => "logOnly"
  | .modelOnly   => "modelOnly"
  | .silentModel => "silentModel"

/-! ### Canonical SSoT emission tables matching `POWL.CoreBridge` -/

/-- Canonical `Powl8Tag` manifest (`0..=8`), matching `POWL.CoreBridge.Powl8Tag`. -/
def powl8Manifest : List Powl8Entry :=
  [ { tag := 0, ctor := .noOp,        name := "noOp" }
  , { tag := 1, ctor := .act,         name := "act" }
  , { tag := 2, ctor := .choice,      name := "choice" }
  , { tag := 3, ctor := .parallel,    name := "parallel" }
  , { tag := 4, ctor := .join,        name := "join" }
  , { tag := 5, ctor := .loop,        name := "loop" }
  , { tag := 6, ctor := .block,       name := "block" }
  , { tag := 7, ctor := .silent,      name := "silent" }
  , { tag := 8, ctor := .choiceGraph, name := "choiceGraph" }
  ]

/-- Canonical `PowlRefusal` manifest (`0xEC01..0xEC07`), matching `POWL.CoreBridge.PowlRefusal`. -/
def powlRefusalManifest : List PowlRefusalEntry :=
  [ { code := 0xEC01, ctor := .invalidOp,          name := "invalidOp" }
  , { code := 0xEC02, ctor := .disabledTransition, name := "disabledTransition" }
  , { code := 0xEC03, ctor := .overflow,           name := "overflow" }
  , { code := 0xEC04, ctor := .invalidBounds,      name := "invalidBounds" }
  , { code := 0xEC05, ctor := .staleOrUsed,        name := "staleOrUsed" }
  , { code := 0xEC06, ctor := .invalidCounts,      name := "invalidCounts" }
  , { code := 0xEC07, ctor := .nonCanonicalPair,   name := "nonCanonicalPair" }
  ]

/-- Canonical `MoveKindTag` manifest (`0..=3`), matching `POWL.CoreBridge.MoveKindTag`. -/
def moveKindManifest : List MoveKindEntry :=
  [ { tag := 0, ctor := .sync,        name := "sync",        cost := 0, isCostFree := true }
  , { tag := 1, ctor := .logOnly,     name := "logOnly",     cost := 1, isCostFree := false }
  , { tag := 2, ctor := .modelOnly,   name := "modelOnly",   cost := 1, isCostFree := false }
  , { tag := 3, ctor := .silentModel, name := "silentModel", cost := 0, isCostFree := true }
  ]

/-! ### Kernel-checked consistency theorems: `powl8Manifest` -/

theorem powl8Manifest_length : powl8Manifest.length = 9 := rfl

theorem powl8Manifest_tags_eq :
    powl8Manifest.map (·.tag) = [0, 1, 2, 3, 4, 5, 6, 7, 8] := rfl

theorem powl8Manifest_tags_nodup : (powl8Manifest.map (·.tag)).Nodup := by decide

theorem powl8Manifest_ctors_nodup : (powl8Manifest.map (·.ctor)).Nodup := by decide

theorem powl8Manifest_roundtrip :
    ∀ e ∈ powl8Manifest,
      e.ctor.toUInt8 = e.tag ∧ Powl8Tag.fromUInt8 e.tag = some e.ctor := by
  intro e he
  simp only [powl8Manifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact ⟨rfl, Powl8Tag.fromUInt8_toUInt8 _⟩

theorem powl8Manifest_names_match :
    ∀ e ∈ powl8Manifest, e.name = powl8CtorName e.ctor := by
  intro e he
  simp only [powl8Manifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> rfl

theorem powl8Manifest_complete (t : Powl8Tag) :
    t ∈ powl8Manifest.map (·.ctor) := by
  cases t <;> simp [powl8Manifest]

/-! ### Kernel-checked consistency theorems: `powlRefusalManifest` -/

theorem powlRefusalManifest_length : powlRefusalManifest.length = 7 := rfl

theorem powlRefusalManifest_codes_eq :
    powlRefusalManifest.map (·.code) =
      [0xEC01, 0xEC02, 0xEC03, 0xEC04, 0xEC05, 0xEC06, 0xEC07] := rfl

theorem powlRefusalManifest_codes_nodup : (powlRefusalManifest.map (·.code)).Nodup := by decide

theorem powlRefusalManifest_ctors_nodup : (powlRefusalManifest.map (·.ctor)).Nodup := by decide

theorem powlRefusalManifest_roundtrip :
    ∀ e ∈ powlRefusalManifest,
      e.ctor.toCode = e.code ∧ PowlRefusal.fromCode e.code = some e.ctor := by
  intro e he
  simp only [powlRefusalManifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact ⟨rfl, PowlRefusal.fromCode_toCode _⟩

theorem powlRefusalManifest_names_match :
    ∀ e ∈ powlRefusalManifest, e.name = powlRefusalCtorName e.ctor := by
  intro e he
  simp only [powlRefusalManifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> rfl

theorem powlRefusalManifest_in_band :
    ∀ e ∈ powlRefusalManifest, 0xEC01 ≤ e.code ∧ e.code ≤ 0xEC07 := by
  intro e he
  simp only [powlRefusalManifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact PowlRefusal.toCode_in_band _

theorem powlRefusalManifest_no_0xE501 :
    ∀ e ∈ powlRefusalManifest, e.code ≠ 0xE501 := by
  intro e he
  simp only [powlRefusalManifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    exact PowlRefusal.no_0xE501_collision _

theorem powlRefusalManifest_complete (r : PowlRefusal) :
    r ∈ powlRefusalManifest.map (·.ctor) := by
  cases r <;> simp [powlRefusalManifest]

/-! ### Kernel-checked consistency theorems: `moveKindManifest` -/

theorem moveKindManifest_length : moveKindManifest.length = 4 := rfl

theorem moveKindManifest_tags_eq :
    moveKindManifest.map (·.tag) = [0, 1, 2, 3] := rfl

theorem moveKindManifest_tags_nodup : (moveKindManifest.map (·.tag)).Nodup := by decide

theorem moveKindManifest_ctors_nodup : (moveKindManifest.map (·.ctor)).Nodup := by decide

theorem moveKindManifest_roundtrip :
    ∀ e ∈ moveKindManifest,
      e.ctor.toUInt8 = e.tag ∧ MoveKindTag.fromUInt8 e.tag = some e.ctor := by
  intro e he
  simp only [moveKindManifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl <;>
    exact ⟨rfl, MoveKindTag.fromUInt8_toUInt8 _⟩

theorem moveKindManifest_names_match :
    ∀ e ∈ moveKindManifest, e.name = moveKindCtorName e.ctor := by
  intro e he
  simp only [moveKindManifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl <;> rfl

theorem moveKindManifest_cost_matches :
    ∀ e ∈ moveKindManifest,
      e.cost = e.ctor.moveCost ∧ e.isCostFree = e.ctor.isCostFree := by
  intro e he
  simp only [moveKindManifest, List.mem_cons, List.not_mem_nil, or_false] at he
  rcases he with rfl | rfl | rfl | rfl <;> exact ⟨rfl, rfl⟩

theorem moveKindManifest_complete (m : MoveKindTag) :
    m ∈ moveKindManifest.map (·.ctor) := by
  cases m <;> simp [moveKindManifest]

end POWL.EmitManifest
