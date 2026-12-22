import POWL.CoreBridge

set_option autoImplicit false

namespace POWL.CoreBridgeTests

open POWL
open POWL.CoreBridge

/-! ### 1. `Powl8Tag` discriminant encoding, round-trips, predicates, and fail-closed bounds -/

example : Powl8Tag.toUInt8 .noOp        = 0 := rfl
example : Powl8Tag.toUInt8 .act         = 1 := rfl
example : Powl8Tag.toUInt8 .choice      = 2 := rfl
example : Powl8Tag.toUInt8 .parallel    = 3 := rfl
example : Powl8Tag.toUInt8 .join        = 4 := rfl
example : Powl8Tag.toUInt8 .loop        = 5 := rfl
example : Powl8Tag.toUInt8 .block       = 6 := rfl
example : Powl8Tag.toUInt8 .silent      = 7 := rfl
example : Powl8Tag.toUInt8 .choiceGraph = 8 := rfl

example : Powl8Tag.fromUInt8 0 = some .noOp        := by decide
example : Powl8Tag.fromUInt8 1 = some .act         := by decide
example : Powl8Tag.fromUInt8 2 = some .choice      := by decide
example : Powl8Tag.fromUInt8 3 = some .parallel    := by decide
example : Powl8Tag.fromUInt8 4 = some .join        := by decide
example : Powl8Tag.fromUInt8 5 = some .loop        := by decide
example : Powl8Tag.fromUInt8 6 = some .block       := by decide
example : Powl8Tag.fromUInt8 7 = some .silent      := by decide
example : Powl8Tag.fromUInt8 8 = some .choiceGraph := by decide

example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .noOp)        = some .noOp        :=
  Powl8Tag.fromUInt8_toUInt8 .noOp
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .act)         = some .act         :=
  Powl8Tag.fromUInt8_toUInt8 .act
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .choice)      = some .choice      :=
  Powl8Tag.fromUInt8_toUInt8 .choice
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .parallel)    = some .parallel    :=
  Powl8Tag.fromUInt8_toUInt8 .parallel
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .join)        = some .join        :=
  Powl8Tag.fromUInt8_toUInt8 .join
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .loop)        = some .loop        :=
  Powl8Tag.fromUInt8_toUInt8 .loop
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .block)       = some .block       :=
  Powl8Tag.fromUInt8_toUInt8 .block
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .silent)      = some .silent      :=
  Powl8Tag.fromUInt8_toUInt8 .silent
example : Powl8Tag.fromUInt8 (Powl8Tag.toUInt8 .choiceGraph) = some .choiceGraph :=
  Powl8Tag.fromUInt8_toUInt8 .choiceGraph

example : Powl8Tag.toUInt8 .noOp        = 0 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 0 = some .noOp)
example : Powl8Tag.toUInt8 .act         = 1 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 1 = some .act)
example : Powl8Tag.toUInt8 .choice      = 2 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 2 = some .choice)
example : Powl8Tag.toUInt8 .parallel    = 3 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 3 = some .parallel)
example : Powl8Tag.toUInt8 .join        = 4 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 4 = some .join)
example : Powl8Tag.toUInt8 .loop        = 5 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 5 = some .loop)
example : Powl8Tag.toUInt8 .block       = 6 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 6 = some .block)
example : Powl8Tag.toUInt8 .silent      = 7 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 7 = some .silent)
example : Powl8Tag.toUInt8 .choiceGraph = 8 :=
  Powl8Tag.toUInt8_of_fromUInt8 (by decide : Powl8Tag.fromUInt8 8 = some .choiceGraph)

example {b : UInt8} {t : Powl8Tag} (h : Powl8Tag.fromUInt8 b = some t) : t.toUInt8 = b :=
  Powl8Tag.toUInt8_of_fromUInt8 h

example {a b : Powl8Tag} (h : a.toUInt8 = b.toUInt8) : a = b :=
  Powl8Tag.toUInt8_injective h

example {a b : Powl8Tag} (h : a ≠ b) : a.toUInt8 ≠ b.toUInt8 :=
  fun heq => h (Powl8Tag.toUInt8_injective heq)

example (b : UInt8) : (Powl8Tag.fromUInt8 b).isSome = true ↔ b ≤ 8 :=
  Powl8Tag.fromUInt8_isSome_iff b

example : (Powl8Tag.fromUInt8 0).isSome = true :=
  (Powl8Tag.fromUInt8_isSome_iff 0).mpr (by decide)
example : (Powl8Tag.fromUInt8 8).isSome = true :=
  (Powl8Tag.fromUInt8_isSome_iff 8).mpr (by decide)
example : ¬ (Powl8Tag.fromUInt8 9).isSome = true :=
  fun hs => absurd ((Powl8Tag.fromUInt8_isSome_iff 9).mp hs) (by decide)
example : ¬ (Powl8Tag.fromUInt8 255).isSome = true :=
  fun hs => absurd ((Powl8Tag.fromUInt8_isSome_iff 255).mp hs) (by decide)

example : Powl8Tag.isValidTag 0 = true := by decide
example : Powl8Tag.isValidTag 1 = true := by decide
example : Powl8Tag.isValidTag 2 = true := by decide
example : Powl8Tag.isValidTag 3 = true := by decide
example : Powl8Tag.isValidTag 4 = true := by decide
example : Powl8Tag.isValidTag 5 = true := by decide
example : Powl8Tag.isValidTag 6 = true := by decide
example : Powl8Tag.isValidTag 7 = true := by decide
example : Powl8Tag.isValidTag 8 = true := by decide

-- `isChoiceGraph` accepts only `.choiceGraph` (`8`).
example : Powl8Tag.isChoiceGraph .noOp        = false := rfl
example : Powl8Tag.isChoiceGraph .act         = false := rfl
example : Powl8Tag.isChoiceGraph .choice      = false := rfl
example : Powl8Tag.isChoiceGraph .parallel    = false := rfl
example : Powl8Tag.isChoiceGraph .join        = false := rfl
example : Powl8Tag.isChoiceGraph .loop        = false := rfl
example : Powl8Tag.isChoiceGraph .block       = false := rfl
example : Powl8Tag.isChoiceGraph .silent      = false := rfl
example : Powl8Tag.isChoiceGraph .choiceGraph = true  := rfl

example (t : Powl8Tag) : Powl8Tag.isChoiceGraph t = true ↔ t = .choiceGraph := by
  cases t <;> decide

-- `isCompositeOp` accepts `{choice, parallel, join, loop, block, choiceGraph}`.
example : Powl8Tag.isCompositeOp .noOp        = false := rfl
example : Powl8Tag.isCompositeOp .act         = false := rfl
example : Powl8Tag.isCompositeOp .choice      = true  := rfl
example : Powl8Tag.isCompositeOp .parallel    = true  := rfl
example : Powl8Tag.isCompositeOp .join        = true  := rfl
example : Powl8Tag.isCompositeOp .loop        = true  := rfl
example : Powl8Tag.isCompositeOp .block       = true  := rfl
example : Powl8Tag.isCompositeOp .silent      = false := rfl
example : Powl8Tag.isCompositeOp .choiceGraph = true  := rfl

example (t : Powl8Tag) : Powl8Tag.isChoiceGraph t = true → Powl8Tag.isCompositeOp t = true := by
  cases t <;> decide

theorem all_nine_tags_valid (t : Powl8Tag) :
    Powl8Tag.isValidTag t.toUInt8 = true := by
  rw [Powl8Tag.isValidTag_eq_isSome, Powl8Tag.fromUInt8_toUInt8]
  rfl

theorem all_nine_tags_roundtrip (t : Powl8Tag) :
    Powl8Tag.fromUInt8 t.toUInt8 = some t ∧ t.toUInt8 ≤ 8 :=
  ⟨Powl8Tag.fromUInt8_toUInt8 t, Powl8Tag.toUInt8_le_eight t⟩

/-! ### 1b. Out-of-range fail-closed checks (`9`, `255`, and arbitrary `b > 8`) -/

theorem tag_9_is_none : Powl8Tag.fromUInt8 9 = none :=
  Powl8Tag.fromUInt8_eq_none_of_gt (by decide : (8 : UInt8) < 9)

theorem tag_255_is_none : Powl8Tag.fromUInt8 255 = none :=
  Powl8Tag.fromUInt8_eq_none_of_gt (by decide : (8 : UInt8) < 255)

example : Powl8Tag.isValidTag 9 = false := by decide
example : Powl8Tag.isValidTag 255 = false := by decide

theorem tag_gt_eight_rejected (b : UInt8) (h : 8 < b) :
    Powl8Tag.fromUInt8 b = none ∧ Powl8Tag.isValidTag b = false := by
  refine ⟨Powl8Tag.fromUInt8_eq_none_of_gt h, ?_⟩
  rw [Powl8Tag.isValidTag_eq_isSome, Powl8Tag.fromUInt8_eq_none_of_gt h]
  rfl

/-! ### 2. `ModelType` tag refinements, inverse round-trip, and strict-subset decoding -/

example : modelTypeToPowl8 .activity     = .act         := rfl
example : modelTypeToPowl8 .partialOrder = .parallel    := rfl
example : modelTypeToPowl8 .choiceGraph  = .choiceGraph := rfl

example : modelTypeToUInt8 .activity     = 1 := rfl
example : modelTypeToUInt8 .partialOrder = 3 := rfl
example : modelTypeToUInt8 .choiceGraph  = 8 := rfl

example : modelTypeFromUInt8 1 = some .activity     := by decide
example : modelTypeFromUInt8 3 = some .partialOrder := by decide
example : modelTypeFromUInt8 8 = some .choiceGraph  := by decide

example : modelTypeToUInt8 .activity = 1 :=
  modelTypeToUInt8_of_fromUInt8 (by decide : modelTypeFromUInt8 1 = some .activity)
example : modelTypeToUInt8 .partialOrder = 3 :=
  modelTypeToUInt8_of_fromUInt8 (by decide : modelTypeFromUInt8 3 = some .partialOrder)
example : modelTypeToUInt8 .choiceGraph = 8 :=
  modelTypeToUInt8_of_fromUInt8 (by decide : modelTypeFromUInt8 8 = some .choiceGraph)

example {b : UInt8} {mt : ModelType} (h : modelTypeFromUInt8 b = some mt) :
    modelTypeToUInt8 mt = b :=
  modelTypeToUInt8_of_fromUInt8 h

-- Out-of-range bytes fail closed.
example : modelTypeFromUInt8 9 = none :=
  modelTypeFromUInt8_eq_none_of_gt (by decide : (8 : UInt8) < 9)
example : modelTypeFromUInt8 255 = none :=
  modelTypeFromUInt8_eq_none_of_gt (by decide : (8 : UInt8) < 255)

-- In-range `Powl8Tag` discriminants that do not denote a top-level `ModelType` fail closed.
example : modelTypeFromUInt8 0 = none := by decide
example : modelTypeFromUInt8 2 = none := by decide
example : modelTypeFromUInt8 4 = none := by decide
example : modelTypeFromUInt8 5 = none := by decide
example : modelTypeFromUInt8 6 = none := by decide
example : modelTypeFromUInt8 7 = none := by decide

theorem modelType_roundtrip_and_bridge (mt : ModelType) :
    modelTypeFromUInt8 (modelTypeToUInt8 mt) = some mt ∧
    Powl8Tag.fromUInt8 (modelTypeToUInt8 mt) = some (modelTypeToPowl8 mt) ∧
    modelTypeToUInt8 mt ≤ 8 :=
  ⟨modelTypeFromUInt8_toUInt8 mt,
   powl8_roundtrip_modelType mt,
   modelTypeToUInt8_le_eight mt⟩

theorem modelType_injective_check {a b : ModelType}
    (h : modelTypeToUInt8 a = modelTypeToUInt8 b) : a = b :=
  modelTypeToUInt8_injective h

/-! ### 3. `RawModel` tag refinements (silent vs observable activity, composites) -/

private def silentAct : Activity String := { label := none }
private def observableAct : Activity String := { label := some "approve" }
private def emptyGraph : IndexedGraph (RawModel String) := { nodes := [] }

example : rawModelToPowl8 (.activity silentAct) = .silent := rfl
example : rawModelToUInt8 (.activity silentAct) = 7 := rfl
example : silentAct.IsSilent := rfl
example : rawModelToUInt8 (.activity silentAct) ≠
    modelTypeToUInt8 (RawModel.activity silentAct).modelType := by
  decide

example : rawModelToPowl8 (.activity observableAct) = .act := rfl
example : rawModelToUInt8 (.activity observableAct) = 1 := rfl
example : observableAct.IsObservable := ⟨"approve", rfl⟩
example : rawModelToUInt8 (.activity observableAct) =
    modelTypeToUInt8 (RawModel.activity observableAct).modelType := rfl

example : rawModelToPowl8 (.partialOrder Frequency.once emptyGraph) = .parallel := rfl
example : rawModelToUInt8 (.partialOrder Frequency.once emptyGraph) = 3 :=
  rawModelToUInt8_partialOrder Frequency.once emptyGraph
example : rawModelToUInt8 (.partialOrder Frequency.optional emptyGraph) = 3 :=
  rawModelToUInt8_partialOrder Frequency.optional emptyGraph
example : rawModelToUInt8 (.partialOrder Frequency.oneOrMore emptyGraph) = 3 :=
  rawModelToUInt8_partialOrder Frequency.oneOrMore emptyGraph
example : rawModelToUInt8 (.partialOrder Frequency.zeroOrMore emptyGraph) = 3 :=
  rawModelToUInt8_partialOrder Frequency.zeroOrMore emptyGraph
example : rawModelToUInt8 (.partialOrder Frequency.once emptyGraph) =
    modelTypeToUInt8 (RawModel.partialOrder Frequency.once emptyGraph).modelType := rfl

example : rawModelToPowl8 (.choiceGraph Frequency.once emptyGraph) = .choiceGraph := rfl
example : rawModelToUInt8 (.choiceGraph Frequency.once emptyGraph) = 8 :=
  rawModelToUInt8_choiceGraph Frequency.once emptyGraph
example : rawModelToUInt8 (.choiceGraph Frequency.zeroOrMore emptyGraph) = 8 :=
  rawModelToUInt8_choiceGraph Frequency.zeroOrMore emptyGraph
example : rawModelToUInt8 (.choiceGraph Frequency.once emptyGraph) =
    modelTypeToUInt8 (RawModel.choiceGraph Frequency.once emptyGraph).modelType := rfl

example : Powl8Tag.fromUInt8 (rawModelToUInt8 (.activity silentAct)) = some .silent :=
  powl8_roundtrip_rawModel (.activity silentAct)
example : Powl8Tag.fromUInt8 (rawModelToUInt8 (.activity observableAct)) = some .act :=
  powl8_roundtrip_rawModel (.activity observableAct)
example : Powl8Tag.fromUInt8 (rawModelToUInt8 (.partialOrder Frequency.once emptyGraph)) =
    some .parallel :=
  powl8_roundtrip_rawModel (.partialOrder Frequency.once emptyGraph)
example : Powl8Tag.fromUInt8 (rawModelToUInt8 (.choiceGraph Frequency.once emptyGraph)) =
    some .choiceGraph :=
  powl8_roundtrip_rawModel (.choiceGraph Frequency.once emptyGraph)

theorem rawModel_silent_iff_check (a : Activity String) :
    rawModelToUInt8 (.activity a) = 7 ↔ a.IsSilent :=
  rawModelToUInt8_activity_eq_silent_iff a

theorem rawModel_observable_iff_check (a : Activity String) :
    rawModelToUInt8 (.activity a) = 1 ↔ a.IsObservable :=
  rawModelToUInt8_activity_eq_act_iff a

theorem rawModel_refinement_and_roundtrip (m : RawModel String) :
    Powl8Tag.fromUInt8 (rawModelToUInt8 m) = some (rawModelToPowl8 m) ∧
    rawModelToUInt8 m ≤ 8 ∧
    (rawModelToUInt8 m = modelTypeToUInt8 m.modelType ∨
      ∃ a : Activity String, m = .activity a ∧ a.IsSilent ∧ rawModelToUInt8 m = 7) :=
  ⟨powl8_roundtrip_rawModel m,
   rawModelToUInt8_le_eight m,
   rawModelToUInt8_refines_modelType m⟩

/-! ### 4. `PowlRefusal` reserved band (`0xEC01..0xEC07`) and disjointness checks -/

example : PowlRefusal.toCode .invalidOp          = 0xEC01 := rfl
example : PowlRefusal.toCode .disabledTransition = 0xEC02 := rfl
example : PowlRefusal.toCode .overflow           = 0xEC03 := rfl
example : PowlRefusal.toCode .invalidBounds      = 0xEC04 := rfl
example : PowlRefusal.toCode .staleOrUsed        = 0xEC05 := rfl
example : PowlRefusal.toCode .invalidCounts      = 0xEC06 := rfl
example : PowlRefusal.toCode .nonCanonicalPair   = 0xEC07 := rfl

example : PowlRefusal.fromCode 0xEC01 = some .invalidOp          := by decide
example : PowlRefusal.fromCode 0xEC02 = some .disabledTransition := by decide
example : PowlRefusal.fromCode 0xEC03 = some .overflow           := by decide
example : PowlRefusal.fromCode 0xEC04 = some .invalidBounds      := by decide
example : PowlRefusal.fromCode 0xEC05 = some .staleOrUsed        := by decide
example : PowlRefusal.fromCode 0xEC06 = some .invalidCounts      := by decide
example : PowlRefusal.fromCode 0xEC07 = some .nonCanonicalPair   := by decide

example : PowlRefusal.fromCode (PowlRefusal.toCode .invalidOp) = some .invalidOp :=
  PowlRefusal.fromCode_toCode .invalidOp
example : PowlRefusal.fromCode (PowlRefusal.toCode .disabledTransition) =
    some .disabledTransition :=
  PowlRefusal.fromCode_toCode .disabledTransition
example : PowlRefusal.fromCode (PowlRefusal.toCode .overflow) = some .overflow :=
  PowlRefusal.fromCode_toCode .overflow
example : PowlRefusal.fromCode (PowlRefusal.toCode .invalidBounds) = some .invalidBounds :=
  PowlRefusal.fromCode_toCode .invalidBounds
example : PowlRefusal.fromCode (PowlRefusal.toCode .staleOrUsed) = some .staleOrUsed :=
  PowlRefusal.fromCode_toCode .staleOrUsed
example : PowlRefusal.fromCode (PowlRefusal.toCode .invalidCounts) = some .invalidCounts :=
  PowlRefusal.fromCode_toCode .invalidCounts
example : PowlRefusal.fromCode (PowlRefusal.toCode .nonCanonicalPair) = some .nonCanonicalPair :=
  PowlRefusal.fromCode_toCode .nonCanonicalPair

example : PowlRefusal.toCode .invalidOp = 0xEC01 :=
  PowlRefusal.toCode_of_fromCode (by decide : PowlRefusal.fromCode 0xEC01 = some .invalidOp)
example : PowlRefusal.toCode .disabledTransition = 0xEC02 :=
  PowlRefusal.toCode_of_fromCode (by decide : PowlRefusal.fromCode 0xEC02 = some .disabledTransition)
example : PowlRefusal.toCode .overflow = 0xEC03 :=
  PowlRefusal.toCode_of_fromCode (by decide : PowlRefusal.fromCode 0xEC03 = some .overflow)
example : PowlRefusal.toCode .invalidBounds = 0xEC04 :=
  PowlRefusal.toCode_of_fromCode (by decide : PowlRefusal.fromCode 0xEC04 = some .invalidBounds)
example : PowlRefusal.toCode .staleOrUsed = 0xEC05 :=
  PowlRefusal.toCode_of_fromCode (by decide : PowlRefusal.fromCode 0xEC05 = some .staleOrUsed)
example : PowlRefusal.toCode .invalidCounts = 0xEC06 :=
  PowlRefusal.toCode_of_fromCode (by decide : PowlRefusal.fromCode 0xEC06 = some .invalidCounts)
example : PowlRefusal.toCode .nonCanonicalPair = 0xEC07 :=
  PowlRefusal.toCode_of_fromCode (by decide : PowlRefusal.fromCode 0xEC07 = some .nonCanonicalPair)

example {code : UInt16} {r : PowlRefusal} (h : PowlRefusal.fromCode code = some r) :
    r.toCode = code :=
  PowlRefusal.toCode_of_fromCode h

example (code : UInt16) :
    (PowlRefusal.fromCode code).isSome = true ↔ 0xEC01 ≤ code ∧ code ≤ 0xEC07 :=
  PowlRefusal.fromCode_isSome_iff code

example {a b : PowlRefusal} (h : a.toCode = b.toCode) : a = b :=
  PowlRefusal.toCode_injective h

example {a b : PowlRefusal} (h : a ≠ b) : a.toCode ≠ b.toCode :=
  fun heq => h (PowlRefusal.toCode_injective heq)

-- Invalid and reserved external codes fail closed.
example : PowlRefusal.fromCode 0xE501 = none := by decide
example : PowlRefusal.fromCode 0xEC00 = none := by decide
example : PowlRefusal.fromCode 0xEC08 = none := by decide
example : PowlRefusal.fromCode 0x0000 = none := by decide
example : PowlRefusal.fromCode 0xFFFF = none := by decide
example : PowlRefusal.fromCode 0xE102 = none := by decide
example : PowlRefusal.fromCode 0xE90B = none := by decide
example : PowlRefusal.fromCode 0xEB01 = none := by decide
example : PowlRefusal.fromCode 0xEB10 = none := by decide

theorem powlRefusal_band_and_0xE501_disjoint (r : PowlRefusal) :
    (0xEC01 ≤ r.toCode ∧ r.toCode ≤ 0xEC07) ∧ r.toCode ≠ 0xE501 :=
  ⟨PowlRefusal.toCode_in_band r, PowlRefusal.no_0xE501_collision r⟩

theorem powlRefusal_disjoint_tks (r : PowlRefusal) :
    r.toCode < 0xE102 ∨ 0xE90B < r.toCode := by
  cases r <;> decide

theorem powlRefusal_disjoint_lean2ex (r : PowlRefusal) :
    r.toCode < 0xEB01 ∨ 0xEB10 < r.toCode := by
  cases r <;> decide

theorem powlRefusal_out_of_band_rejected (code : UInt16)
    (h : code < 0xEC01 ∨ 0xEC07 < code) :
    (PowlRefusal.fromCode code).isSome = false := by
  cases hd : PowlRefusal.fromCode code with
  | none => rfl
  | some r =>
    have hc : r.toCode = code := PowlRefusal.toCode_of_fromCode hd
    have hb : 0xEC01 ≤ code ∧ code ≤ 0xEC07 := by
      rw [← hc]
      exact PowlRefusal.toCode_in_band r
    cases h with
    | inl hlt =>
      exact absurd
        (Nat.lt_of_lt_of_le (UInt16.lt_iff_toNat_lt.mp hlt) (UInt16.le_iff_toNat_le.mp hb.1))
        (Nat.lt_irrefl _)
    | inr hgt =>
      exact absurd
        (Nat.lt_of_lt_of_le (UInt16.lt_iff_toNat_lt.mp hgt) (UInt16.le_iff_toNat_le.mp hb.2))
        (Nat.lt_irrefl _)

/-! ### 5. `MoveKindTag` (`0..=3`), costs, and checked unsigned 64-bit cost accumulation -/

example : MoveKindTag.toUInt8 .sync        = 0 := rfl
example : MoveKindTag.toUInt8 .logOnly     = 1 := rfl
example : MoveKindTag.toUInt8 .modelOnly   = 2 := rfl
example : MoveKindTag.toUInt8 .silentModel = 3 := rfl

example : MoveKindTag.fromUInt8 0 = some .sync        := by decide
example : MoveKindTag.fromUInt8 1 = some .logOnly     := by decide
example : MoveKindTag.fromUInt8 2 = some .modelOnly   := by decide
example : MoveKindTag.fromUInt8 3 = some .silentModel := by decide

example : MoveKindTag.fromUInt8 (MoveKindTag.toUInt8 .sync)        = some .sync        :=
  MoveKindTag.fromUInt8_toUInt8 .sync
example : MoveKindTag.fromUInt8 (MoveKindTag.toUInt8 .logOnly)     = some .logOnly     :=
  MoveKindTag.fromUInt8_toUInt8 .logOnly
example : MoveKindTag.fromUInt8 (MoveKindTag.toUInt8 .modelOnly)   = some .modelOnly   :=
  MoveKindTag.fromUInt8_toUInt8 .modelOnly
example : MoveKindTag.fromUInt8 (MoveKindTag.toUInt8 .silentModel) = some .silentModel :=
  MoveKindTag.fromUInt8_toUInt8 .silentModel

example : MoveKindTag.toUInt8 .sync        = 0 :=
  MoveKindTag.toUInt8_of_fromUInt8 (by decide : MoveKindTag.fromUInt8 0 = some .sync)
example : MoveKindTag.toUInt8 .logOnly     = 1 :=
  MoveKindTag.toUInt8_of_fromUInt8 (by decide : MoveKindTag.fromUInt8 1 = some .logOnly)
example : MoveKindTag.toUInt8 .modelOnly   = 2 :=
  MoveKindTag.toUInt8_of_fromUInt8 (by decide : MoveKindTag.fromUInt8 2 = some .modelOnly)
example : MoveKindTag.toUInt8 .silentModel = 3 :=
  MoveKindTag.toUInt8_of_fromUInt8 (by decide : MoveKindTag.fromUInt8 3 = some .silentModel)

example {b : UInt8} {m : MoveKindTag} (h : MoveKindTag.fromUInt8 b = some m) :
    m.toUInt8 = b :=
  MoveKindTag.toUInt8_of_fromUInt8 h

example {a b : MoveKindTag} (h : a.toUInt8 = b.toUInt8) : a = b :=
  MoveKindTag.toUInt8_injective h

example (b : UInt8) : (MoveKindTag.fromUInt8 b).isSome = true ↔ b ≤ 3 :=
  MoveKindTag.fromUInt8_isSome_iff b

example : (MoveKindTag.fromUInt8 0).isSome = true :=
  (MoveKindTag.fromUInt8_isSome_iff 0).mpr (by decide)
example : (MoveKindTag.fromUInt8 3).isSome = true :=
  (MoveKindTag.fromUInt8_isSome_iff 3).mpr (by decide)
example : ¬ (MoveKindTag.fromUInt8 4).isSome = true :=
  fun hs => absurd ((MoveKindTag.fromUInt8_isSome_iff 4).mp hs) (by decide)

-- Invalid tags fail closed.
theorem moveKind_4_is_none : MoveKindTag.fromUInt8 4 = none :=
  MoveKindTag.fromUInt8_eq_none_of_gt (by decide : (3 : UInt8) < 4)

theorem moveKind_255_is_none : MoveKindTag.fromUInt8 255 = none :=
  MoveKindTag.fromUInt8_eq_none_of_gt (by decide : (3 : UInt8) < 255)

theorem moveKind_gt_three_rejected (b : UInt8) (h : 3 < b) :
    MoveKindTag.fromUInt8 b = none ∧ (MoveKindTag.fromUInt8 b).isSome = false := by
  refine ⟨MoveKindTag.fromUInt8_eq_none_of_gt h, ?_⟩
  rw [MoveKindTag.fromUInt8_eq_none_of_gt h]
  rfl

-- Unit costs and zero-cost predicate.
example : MoveKindTag.moveCost .sync        = 0 := rfl
example : MoveKindTag.moveCost .logOnly     = 1 := rfl
example : MoveKindTag.moveCost .modelOnly   = 1 := rfl
example : MoveKindTag.moveCost .silentModel = 0 := rfl

example : MoveKindTag.isCostFree .sync        = true  := rfl
example : MoveKindTag.isCostFree .logOnly     = false := rfl
example : MoveKindTag.isCostFree .modelOnly   = false := rfl
example : MoveKindTag.isCostFree .silentModel = true  := rfl

theorem moveKind_cost_laws (m : MoveKindTag) :
    m.toUInt8 ≤ 3 ∧
    MoveKindTag.moveCost m ≤ 1 ∧
    (MoveKindTag.moveCost m = 0 ↔ MoveKindTag.isCostFree m = true) :=
  ⟨MoveKindTag.toUInt8_le_three m,
   MoveKindTag.moveCost_le_one m,
   MoveKindTag.moveCost_eq_zero_iff_costFree m⟩

-- Checked `UInt64` cost accumulation: normal path and overflow fail-closed (`none`).
example : MoveKindTag.checkedCostAdd 0 0 = some 0 := by decide
example : MoveKindTag.checkedCostAdd 0 (MoveKindTag.moveCost .sync) = some 0 := by decide
example : MoveKindTag.checkedCostAdd 0 (MoveKindTag.moveCost .silentModel) = some 0 := by decide
example : MoveKindTag.checkedCostAdd 41 (MoveKindTag.moveCost .logOnly) = some 42 := by decide
example : MoveKindTag.checkedCostAdd 41 (MoveKindTag.moveCost .modelOnly) = some 42 := by decide
example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFE 1 = some 0xFFFFFFFFFFFFFFFF := by decide
example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFF 0 = some 0xFFFFFFFFFFFFFFFF := by decide
example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFF (MoveKindTag.moveCost .sync) =
    some 0xFFFFFFFFFFFFFFFF := by decide
example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFF (MoveKindTag.moveCost .silentModel) =
    some 0xFFFFFFFFFFFFFFFF := by decide

example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFF 1 = none := by decide
example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFF (MoveKindTag.moveCost .logOnly) = none := by
  decide
example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFF (MoveKindTag.moveCost .modelOnly) =
    none := by
  decide
example : MoveKindTag.checkedCostAdd 0xFFFFFFFFFFFFFFFE 2 = none := by decide
example : MoveKindTag.checkedCostAdd 0x8000000000000000 0x8000000000000000 = none := by decide

end POWL.CoreBridgeTests
