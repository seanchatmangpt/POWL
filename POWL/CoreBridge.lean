import POWL.Model

set_option autoImplicit false

namespace POWL.CoreBridge

/-- Fixed-width `UInt8` discriminant tags matching `PowlCore.Powl8Op` (`0..=8`).

Mirrors the canonical 1-byte wire format from `wasm4pm-compat::powl8_op::Powl8Op`
and `chatman-lean-core/docs/reference/WASM4PM_LEAN_EMIT_SPEC.md`:
- `0` = `noOp`
- `1` = `act`
- `2` = `choice`
- `3` = `parallel`
- `4` = `join`
- `5` = `loop`
- `6` = `block`
- `7` = `silent`
- `8` = `choiceGraph` -/
inductive Powl8Tag : Type
  | noOp
  | act
  | choice
  | parallel
  | join
  | loop
  | block
  | silent
  | choiceGraph
  deriving DecidableEq, Repr

namespace Powl8Tag

/-- Encode a `Powl8Tag` to its canonical `UInt8` discriminant in `0..=8`. -/
def toUInt8 : Powl8Tag → UInt8
  | .noOp        => 0
  | .act         => 1
  | .choice      => 2
  | .parallel    => 3
  | .join        => 4
  | .loop        => 5
  | .block       => 6
  | .silent      => 7
  | .choiceGraph => 8

/-- Total fail-closed decoder from a raw `UInt8` byte to `Powl8Tag`.
Returns `none` for every byte outside `0..=8`. -/
def fromUInt8 (b : UInt8) : Option Powl8Tag :=
  if b = 0 then some .noOp
  else if b = 1 then some .act
  else if b = 2 then some .choice
  else if b = 3 then some .parallel
  else if b = 4 then some .join
  else if b = 5 then some .loop
  else if b = 6 then some .block
  else if b = 7 then some .silent
  else if b = 8 then some .choiceGraph
  else none

/-- Total validity predicate matching `rangeCheckU32 0 8`. -/
def isValidTag (b : UInt8) : Bool :=
  decide (b ≤ 8)

/-- Return `true` iff `t` is the non-block-structured `choiceGraph` operator,
matching `PowlCore.Powl8Op.isChoiceGraph` verbatim. -/
def isChoiceGraph : Powl8Tag → Bool
  | .choiceGraph => true
  | _            => false

/-- Return `true` iff `t` is a composite operator combining sub-models
(`choice`, `parallel`, `join`, `loop`, `block`, `choiceGraph`),
matching `PowlCore.Powl8Op.isCompositeOp` verbatim. -/
def isCompositeOp : Powl8Tag → Bool
  | .noOp        => false
  | .act         => false
  | .choice      => true
  | .parallel    => true
  | .join        => true
  | .loop        => true
  | .block       => true
  | .silent      => false
  | .choiceGraph => true

@[simp] theorem toUInt8_le_eight (t : Powl8Tag) : t.toUInt8 ≤ 8 := by
  cases t <;> decide

@[simp] theorem fromUInt8_toUInt8 (t : Powl8Tag) : fromUInt8 t.toUInt8 = some t := by
  cases t <;> simp [fromUInt8, toUInt8]

/-- Round-trip injectivity of `Powl8Tag.toUInt8`. -/
theorem toUInt8_injective {a b : Powl8Tag} (h : a.toUInt8 = b.toUInt8) : a = b := by
  have := congrArg fromUInt8 h
  simpa [fromUInt8_toUInt8] using this

/-- Inverse round-trip: every accepted byte decodes to a tag that re-encodes to that byte. -/
theorem toUInt8_of_fromUInt8 {b : UInt8} {t : Powl8Tag} (h : fromUInt8 b = some t) :
    t.toUInt8 = b := by
  unfold fromUInt8 at h
  by_cases h0 : b = 0
  · simp [h0] at h; subst h; simp [toUInt8, h0]
  · by_cases h1 : b = 1
    · simp [h0, h1] at h; subst h; simp [toUInt8, h1]
    · by_cases h2 : b = 2
      · simp [h0, h1, h2] at h; subst h; simp [toUInt8, h2]
      · by_cases h3 : b = 3
        · simp [h0, h1, h2, h3] at h; subst h; simp [toUInt8, h3]
        · by_cases h4 : b = 4
          · simp [h0, h1, h2, h3, h4] at h; subst h; simp [toUInt8, h4]
          · by_cases h5 : b = 5
            · simp [h0, h1, h2, h3, h4, h5] at h; subst h; simp [toUInt8, h5]
            · by_cases h6 : b = 6
              · simp [h0, h1, h2, h3, h4, h5, h6] at h; subst h; simp [toUInt8, h6]
              · by_cases h7 : b = 7
                · simp [h0, h1, h2, h3, h4, h5, h6, h7] at h; subst h; simp [toUInt8, h7]
                · by_cases h8 : b = 8
                  · simp [h0, h1, h2, h3, h4, h5, h6, h7, h8] at h; subst h; simp [toUInt8, h8]
                  · simp [h0, h1, h2, h3, h4, h5, h6, h7, h8] at h

/-- Fail-closed refusal for any byte strictly greater than `8`. -/
theorem fromUInt8_eq_none_of_gt {b : UInt8} (h : 8 < b) : fromUInt8 b = none := by
  have hne : ∀ k : UInt8, k ≤ 8 → b ≠ k := fun k hk heq => by
    subst heq
    exact absurd
      (Nat.lt_of_lt_of_le (UInt8.lt_iff_toNat_lt.mp h) (UInt8.le_iff_toNat_le.mp hk))
      (Nat.lt_irrefl _)
  simp [fromUInt8,
    hne 0 (by decide), hne 1 (by decide), hne 2 (by decide),
    hne 3 (by decide), hne 4 (by decide), hne 5 (by decide),
    hne 6 (by decide), hne 7 (by decide), hne 8 (by decide)]

/-- `fromUInt8` succeeds iff the byte is within `0..=8`. -/
theorem fromUInt8_isSome_iff (b : UInt8) : (fromUInt8 b).isSome = true ↔ b ≤ 8 := by
  constructor
  · intro h
    cases hd : fromUInt8 b with
    | none => simp [hd] at h
    | some t =>
      have ht : t.toUInt8 = b := toUInt8_of_fromUInt8 hd
      rw [← ht]
      exact toUInt8_le_eight t
  · intro hle
    have hnat : b.toNat ≤ 8 := UInt8.le_iff_toNat_le.mp hle
    match hn : b.toNat with
    | 0 => have : b = 0 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 1 => have : b = 1 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 2 => have : b = 2 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 3 => have : b = 3 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 4 => have : b = 4 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 5 => have : b = 5 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 6 => have : b = 6 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 7 => have : b = 7 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 8 => have : b = 8 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | n + 9 => omega

theorem isValidTag_eq_isSome (b : UInt8) : isValidTag b = (fromUInt8 b).isSome := by
  unfold isValidTag
  by_cases h : b ≤ 8
  · simp [h, (fromUInt8_isSome_iff b).mpr h]
  · have hnot : ¬ (fromUInt8 b).isSome = true := fun hs => h ((fromUInt8_isSome_iff b).mp hs)
    cases hd : fromUInt8 b with
    | none => simp [h]
    | some t =>
      exfalso
      apply hnot
      simp [hd]

end Powl8Tag

/-! ### `POWL.ModelType` ↔ `Powl8Tag` / `UInt8` refinement bridge -/

/-- Map `POWL.ModelType` constructors to their corresponding `Powl8Tag`. -/
def modelTypeToPowl8 : ModelType → Powl8Tag
  | .activity     => .act
  | .partialOrder => .parallel
  | .choiceGraph  => .choiceGraph

/-- Map `POWL.ModelType` constructors directly to `UInt8` discriminants. -/
def modelTypeToUInt8 (mt : ModelType) : UInt8 :=
  (modelTypeToPowl8 mt).toUInt8

/-- Fail-closed decoder from `UInt8` discriminant back to `POWL.ModelType`.
Accepts only `1` (`activity`), `3` (`partialOrder`), and `8` (`choiceGraph`). -/
def modelTypeFromUInt8 (b : UInt8) : Option ModelType :=
  if b = 1 then some .activity
  else if b = 3 then some .partialOrder
  else if b = 8 then some .choiceGraph
  else none

@[simp] theorem modelTypeToUInt8_le_eight (mt : ModelType) : modelTypeToUInt8 mt ≤ 8 :=
  Powl8Tag.toUInt8_le_eight (modelTypeToPowl8 mt)

@[simp] theorem modelTypeFromUInt8_toUInt8 (mt : ModelType) :
    modelTypeFromUInt8 (modelTypeToUInt8 mt) = some mt := by
  cases mt <;> simp [modelTypeFromUInt8, modelTypeToUInt8, modelTypeToPowl8, Powl8Tag.toUInt8]

/-- Injectivity of `modelTypeToUInt8`. -/
theorem modelTypeToUInt8_injective {a b : ModelType}
    (h : modelTypeToUInt8 a = modelTypeToUInt8 b) : a = b := by
  have := congrArg modelTypeFromUInt8 h
  simpa [modelTypeFromUInt8_toUInt8] using this

/-- Inverse round-trip for `modelTypeFromUInt8` and `modelTypeToUInt8`. -/
theorem modelTypeToUInt8_of_fromUInt8 {b : UInt8} {mt : ModelType}
    (h : modelTypeFromUInt8 b = some mt) : modelTypeToUInt8 mt = b := by
  unfold modelTypeFromUInt8 at h
  by_cases h1 : b = 1
  · simp [h1] at h; subst h; simp [modelTypeToUInt8, modelTypeToPowl8, Powl8Tag.toUInt8, h1]
  · by_cases h3 : b = 3
    · simp [h1, h3] at h; subst h; simp [modelTypeToUInt8, modelTypeToPowl8, Powl8Tag.toUInt8, h3]
    · by_cases h8 : b = 8
      · simp [h1, h3, h8] at h; subst h; simp [modelTypeToUInt8, modelTypeToPowl8, Powl8Tag.toUInt8, h8]
      · simp [h1, h3, h8] at h

/-- Any byte strictly greater than `8` is rejected by `modelTypeFromUInt8`. -/
theorem modelTypeFromUInt8_eq_none_of_gt {b : UInt8} (h : 8 < b) :
    modelTypeFromUInt8 b = none := by
  have hne : ∀ k : UInt8, k ≤ 8 → b ≠ k := fun k hk heq => by
    subst heq
    exact absurd
      (Nat.lt_of_lt_of_le (UInt8.lt_iff_toNat_lt.mp h) (UInt8.le_iff_toNat_le.mp hk))
      (Nat.lt_irrefl _)
  simp [modelTypeFromUInt8, hne 1 (by decide), hne 3 (by decide), hne 8 (by decide)]

/-- `modelTypeToPowl8` agrees with `Powl8Tag.fromUInt8` after encoding. -/
@[simp] theorem powl8_roundtrip_modelType (mt : ModelType) :
    Powl8Tag.fromUInt8 (modelTypeToUInt8 mt) = some (modelTypeToPowl8 mt) :=
  Powl8Tag.fromUInt8_toUInt8 (modelTypeToPowl8 mt)

/-! ### `POWL.RawModel` → `Powl8Tag` / `UInt8` refinement bridge -/

section RawModelBridge

universe u
variable {Label : Type u}

/-- Map a `POWL.RawModel` node to its `Powl8Tag`, refining silent (`τ`) activities
to `Powl8Tag.silent` (`7`) and observable activities to `Powl8Tag.act` (`1`). -/
def rawModelToPowl8 : RawModel Label → Powl8Tag
  | .activity a =>
    match a.label with
    | none   => .silent
    | some _ => .act
  | .partialOrder _ _ => .parallel
  | .choiceGraph _ _  => .choiceGraph

/-- Map a `POWL.RawModel` node directly to its `UInt8` wire discriminant. -/
def rawModelToUInt8 (m : RawModel Label) : UInt8 :=
  (rawModelToPowl8 m).toUInt8

@[simp] theorem rawModelToUInt8_le_eight (m : RawModel Label) : rawModelToUInt8 m ≤ 8 :=
  Powl8Tag.toUInt8_le_eight (rawModelToPowl8 m)

@[simp] theorem powl8_roundtrip_rawModel (m : RawModel Label) :
    Powl8Tag.fromUInt8 (rawModelToUInt8 m) = some (rawModelToPowl8 m) :=
  Powl8Tag.fromUInt8_toUInt8 (rawModelToPowl8 m)

theorem rawModelToUInt8_activity_eq_silent_iff (a : Activity Label) :
    rawModelToUInt8 (.activity a) = 7 ↔ a.IsSilent := by
  unfold rawModelToUInt8 rawModelToPowl8 Activity.IsSilent
  cases h : a.label with
  | none   => simp [Powl8Tag.toUInt8, h]
  | some _ => simp [Powl8Tag.toUInt8, h]

theorem rawModelToUInt8_activity_eq_act_iff (a : Activity Label) :
    rawModelToUInt8 (.activity a) = 1 ↔ a.IsObservable := by
  unfold rawModelToUInt8 rawModelToPowl8 Activity.IsObservable
  cases h : a.label with
  | none   => simp [Powl8Tag.toUInt8, h]
  | some _ => simp [Powl8Tag.toUInt8, h]

@[simp] theorem rawModelToUInt8_partialOrder (f : Frequency)
    (g : IndexedGraph (RawModel Label)) :
    rawModelToUInt8 (.partialOrder f g) = 3 := rfl

@[simp] theorem rawModelToUInt8_choiceGraph (f : Frequency)
    (g : IndexedGraph (RawModel Label)) :
    rawModelToUInt8 (.choiceGraph f g) = 8 := rfl

/-- Coherence with `ModelType`: `rawModelToUInt8` matches `modelTypeToUInt8` on all
`partialOrder`, `choiceGraph`, and observable `activity` nodes, and refines silent
activities (`label = none`) to discriminant `7` (`Powl8Tag.silent`). -/
theorem rawModelToUInt8_refines_modelType (m : RawModel Label) :
    rawModelToUInt8 m = modelTypeToUInt8 m.modelType ∨
    (∃ a : Activity Label, m = .activity a ∧ a.IsSilent ∧ rawModelToUInt8 m = 7) := by
  cases m with
  | activity a =>
    cases h : a.label with
    | none =>
      right
      exact ⟨a, rfl, h, by simp [rawModelToUInt8, rawModelToPowl8, Powl8Tag.toUInt8, h]⟩
    | some _ =>
      left
      simp [rawModelToUInt8, rawModelToPowl8, RawModel.modelType,
        modelTypeToUInt8, modelTypeToPowl8, Powl8Tag.toUInt8, h]
  | partialOrder f g =>
    left
    rfl
  | choiceGraph f g =>
    left
    rfl

end RawModelBridge

/-! ### Canonical `PowlRefusal` (`0xEC01..0xEC07`) matching `PowlCore.RefusalCodes`

NOTE: `0xEC01..0xEC07` is locally reserved pending formal `sjira` registration
in `/Users/sac/sjira/rules/graphlaw/refusal_registry.toml` (verified absent there). -/

/-- Closed set of `PowlCore` fail-closed refusal reasons in the locally reserved
`0xEC01..0xEC07` band (pending `sjira` registration), disjoint from `sjira`
(`0xE501`), `tks` (`0xE102..0xE90B`), and `lean2ex` (`0xEB01..0xEB10`). -/
inductive PowlRefusal : Type
  | invalidOp
  | disabledTransition
  | overflow
  | invalidBounds
  | staleOrUsed
  | invalidCounts
  | nonCanonicalPair
  deriving DecidableEq, Repr

namespace PowlRefusal

/-- Total mapping from `PowlRefusal` to its wire code in `0xEC01..0xEC07`. -/
def toCode : PowlRefusal → UInt16
  | .invalidOp          => 0xEC01
  | .disabledTransition => 0xEC02
  | .overflow           => 0xEC03
  | .invalidBounds      => 0xEC04
  | .staleOrUsed        => 0xEC05
  | .invalidCounts      => 0xEC06
  | .nonCanonicalPair   => 0xEC07

/-- Total inverse decoder from wire code back to `Option PowlRefusal`. -/
def fromCode (code : UInt16) : Option PowlRefusal :=
  if code = 0xEC01 then some .invalidOp
  else if code = 0xEC02 then some .disabledTransition
  else if code = 0xEC03 then some .overflow
  else if code = 0xEC04 then some .invalidBounds
  else if code = 0xEC05 then some .staleOrUsed
  else if code = 0xEC06 then some .invalidCounts
  else if code = 0xEC07 then some .nonCanonicalPair
  else none

/-- Decoding any encoded `PowlRefusal` recovers the original constructor. -/
@[simp] theorem fromCode_toCode (r : PowlRefusal) : fromCode (toCode r) = some r := by
  cases r <;> decide

/-- Inverse round-trip: every accepted code decodes to a refusal that re-encodes to that code. -/
theorem toCode_of_fromCode {code : UInt16} {r : PowlRefusal}
    (h : fromCode code = some r) : r.toCode = code := by
  unfold fromCode at h
  by_cases h1 : code = 0xEC01
  · simp [h1] at h; subst h; simp [toCode, h1]
  · by_cases h2 : code = 0xEC02
    · simp [h1, h2] at h; subst h; simp [toCode, h2]
    · by_cases h3 : code = 0xEC03
      · simp [h1, h2, h3] at h; subst h; simp [toCode, h3]
      · by_cases h4 : code = 0xEC04
        · simp [h1, h2, h3, h4] at h; subst h; simp [toCode, h4]
        · by_cases h5 : code = 0xEC05
          · simp [h1, h2, h3, h4, h5] at h; subst h; simp [toCode, h5]
          · by_cases h6 : code = 0xEC06
            · simp [h1, h2, h3, h4, h5, h6] at h; subst h; simp [toCode, h6]
            · by_cases h7 : code = 0xEC07
              · simp [h1, h2, h3, h4, h5, h6, h7] at h; subst h; simp [toCode, h7]
              · simp [h1, h2, h3, h4, h5, h6, h7] at h

/-- Every `PowlRefusal` code lies within the closed band `0xEC01..0xEC07`. -/
@[simp] theorem toCode_in_band (r : PowlRefusal) :
    0xEC01 ≤ toCode r ∧ toCode r ≤ 0xEC07 := by
  cases r <;> decide

/-- `fromCode` succeeds iff the code lies within the closed band `0xEC01..0xEC07`. -/
theorem fromCode_isSome_iff (code : UInt16) :
    (fromCode code).isSome = true ↔ 0xEC01 ≤ code ∧ code ≤ 0xEC07 := by
  constructor
  · intro h
    cases hd : fromCode code with
    | none => simp [hd] at h
    | some r =>
      have hr : r.toCode = code := toCode_of_fromCode hd
      rw [← hr]
      exact toCode_in_band r
  · intro h
    have hlo : (0xEC01 : Nat) ≤ code.toNat :=
      Nat.le_trans (by decide : (0xEC01 : Nat) ≤ (0xEC01 : UInt16).toNat)
        (UInt16.le_iff_toNat_le.mp h.1)
    have hhi : code.toNat ≤ (0xEC07 : Nat) :=
      Nat.le_trans (UInt16.le_iff_toNat_le.mp h.2)
        (by decide : (0xEC07 : UInt16).toNat ≤ (0xEC07 : Nat))
    have hcases :
        code = 0xEC01 ∨ code = 0xEC02 ∨ code = 0xEC03 ∨ code = 0xEC04 ∨
        code = 0xEC05 ∨ code = 0xEC06 ∨ code = 0xEC07 := by
      have : code.toNat = 0xEC01 ∨ code.toNat = 0xEC02 ∨ code.toNat = 0xEC03 ∨
             code.toNat = 0xEC04 ∨ code.toNat = 0xEC05 ∨ code.toNat = 0xEC06 ∨
             code.toNat = 0xEC07 := by omega
      rcases this with hn | hn | hn | hn | hn | hn | hn
      · left; exact UInt16.toNat_inj.mp (by rw [hn]; decide)
      · right; left; exact UInt16.toNat_inj.mp (by rw [hn]; decide)
      · right; right; left; exact UInt16.toNat_inj.mp (by rw [hn]; decide)
      · right; right; right; left; exact UInt16.toNat_inj.mp (by rw [hn]; decide)
      · right; right; right; right; left; exact UInt16.toNat_inj.mp (by rw [hn]; decide)
      · right; right; right; right; right; left; exact UInt16.toNat_inj.mp (by rw [hn]; decide)
      · right; right; right; right; right; right; exact UInt16.toNat_inj.mp (by rw [hn]; decide)
    rcases hcases with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> decide

/-- Fail-closed refusal for any code outside the closed band `0xEC01..0xEC07`. -/
theorem fromCode_eq_none_of_out_of_band {code : UInt16}
    (h : code < 0xEC01 ∨ 0xEC07 < code) : fromCode code = none := by
  cases hd : fromCode code with
  | none => rfl
  | some r =>
    exfalso
    have hin : 0xEC01 ≤ code ∧ code ≤ 0xEC07 := (fromCode_isSome_iff code).mp (by simp [hd])
    rcases h with hlt | hgt
    · exact absurd
        (Nat.lt_of_lt_of_le (UInt16.lt_iff_toNat_lt.mp hlt) (UInt16.le_iff_toNat_le.mp hin.1))
        (Nat.lt_irrefl _)
    · exact absurd
        (Nat.lt_of_lt_of_le (UInt16.lt_iff_toNat_lt.mp hgt) (UInt16.le_iff_toNat_le.mp hin.2))
        (Nat.lt_irrefl _)

/-- No `PowlRefusal` code collides with `sjira` slot `0xE501`. -/
theorem no_0xE501_collision (r : PowlRefusal) : toCode r ≠ 0xE501 := by
  cases r <;> decide

/-- Every `PowlRefusal` code is strictly above and disjoint from the `tks` band (`0xE102..0xE90B`). -/
theorem disjoint_from_tks_band (r : PowlRefusal) :
    ∀ c : UInt16, 0xE102 ≤ c → c ≤ 0xE90B → toCode r ≠ c := by
  intro c _ hchi heq
  subst heq
  have hgt : 0xE90B < toCode r := by cases r <;> decide
  exact absurd
    (Nat.lt_of_lt_of_le (UInt16.lt_iff_toNat_lt.mp hgt) (UInt16.le_iff_toNat_le.mp hchi))
    (Nat.lt_irrefl _)

/-- Every `PowlRefusal` code is strictly above and disjoint from the `lean2ex` band (`0xEB01..0xEB10`). -/
theorem disjoint_from_lean2ex_band (r : PowlRefusal) :
    ∀ c : UInt16, 0xEB01 ≤ c → c ≤ 0xEB10 → toCode r ≠ c := by
  intro c _ hchi heq
  subst heq
  have hgt : 0xEB10 < toCode r := by cases r <;> decide
  exact absurd
    (Nat.lt_of_lt_of_le (UInt16.lt_iff_toNat_lt.mp hgt) (UInt16.le_iff_toNat_le.mp hchi))
    (Nat.lt_irrefl _)

/-- Round-trip injectivity of `PowlRefusal.toCode`. -/
theorem toCode_injective {a b : PowlRefusal} (h : a.toCode = b.toCode) : a = b := by
  have := congrArg fromCode h
  simpa [fromCode_toCode] using this

end PowlRefusal

/-! ### Canonical `MoveKindTag` (`0..=3`) matching `PowlCore.MoveCost` -/

/-- Fixed-width `UInt8` discriminant tags matching `PowlCore.MoveCost.MoveKind` (`0..=3`):
- `0` = `sync` (cost 0)
- `1` = `logOnly` (cost 1)
- `2` = `modelOnly` (cost 1)
- `3` = `silentModel` (cost 0) -/
inductive MoveKindTag : Type
  | sync
  | logOnly
  | modelOnly
  | silentModel
  deriving DecidableEq, Repr

namespace MoveKindTag

/-- Encode a `MoveKindTag` to its canonical `UInt8` discriminant in `0..=3`. -/
def toUInt8 : MoveKindTag → UInt8
  | .sync        => 0
  | .logOnly     => 1
  | .modelOnly   => 2
  | .silentModel => 3

/-- Total fail-closed decoder from a raw `UInt8` byte to `MoveKindTag`.
Returns `none` for every byte outside `0..=3`. -/
def fromUInt8 (b : UInt8) : Option MoveKindTag :=
  if b = 0 then some .sync
  else if b = 1 then some .logOnly
  else if b = 2 then some .modelOnly
  else if b = 3 then some .silentModel
  else none

/-- Unit alignment cost matching `PowlCore.MoveCost.moveCost`. -/
def moveCost : MoveKindTag → UInt64
  | .sync        => 0
  | .logOnly     => 1
  | .modelOnly   => 1
  | .silentModel => 0

/-- True iff the move incurs zero alignment cost, matching `PowlCore.MoveCost.isCostFree`. -/
def isCostFree : MoveKindTag → Bool
  | .sync        => true
  | .logOnly     => false
  | .modelOnly   => false
  | .silentModel => true

/-- Checked unsigned 64-bit cost accumulation; returns `none` on wraparound overflow.
Matches `PowlCore.MoveCost.checkedCostAdd` verbatim. -/
def checkedCostAdd (acc delta : UInt64) : Option UInt64 :=
  let s := acc + delta
  if s < acc then none else some s

@[simp] theorem toUInt8_le_three (m : MoveKindTag) : m.toUInt8 ≤ 3 := by
  cases m <;> decide

@[simp] theorem fromUInt8_toUInt8 (m : MoveKindTag) : fromUInt8 m.toUInt8 = some m := by
  cases m <;> simp [fromUInt8, toUInt8]

/-- Round-trip injectivity of `MoveKindTag.toUInt8`. -/
theorem toUInt8_injective {a b : MoveKindTag} (h : a.toUInt8 = b.toUInt8) : a = b := by
  have := congrArg fromUInt8 h
  simpa [fromUInt8_toUInt8] using this

/-- Inverse round-trip: every accepted byte decodes to a move kind that re-encodes to that byte. -/
theorem toUInt8_of_fromUInt8 {b : UInt8} {m : MoveKindTag} (h : fromUInt8 b = some m) :
    m.toUInt8 = b := by
  unfold fromUInt8 at h
  by_cases h0 : b = 0
  · simp [h0] at h; subst h; simp [toUInt8, h0]
  · by_cases h1 : b = 1
    · simp [h0, h1] at h; subst h; simp [toUInt8, h1]
    · by_cases h2 : b = 2
      · simp [h0, h1, h2] at h; subst h; simp [toUInt8, h2]
      · by_cases h3 : b = 3
        · simp [h0, h1, h2, h3] at h; subst h; simp [toUInt8, h3]
        · simp [h0, h1, h2, h3] at h

/-- Fail-closed refusal for any byte strictly greater than `3`. -/
theorem fromUInt8_eq_none_of_gt {b : UInt8} (h : 3 < b) : fromUInt8 b = none := by
  have hne : ∀ k : UInt8, k ≤ 3 → b ≠ k := fun k hk heq => by
    subst heq
    exact absurd
      (Nat.lt_of_lt_of_le (UInt8.lt_iff_toNat_lt.mp h) (UInt8.le_iff_toNat_le.mp hk))
      (Nat.lt_irrefl _)
  simp [fromUInt8,
    hne 0 (by decide), hne 1 (by decide), hne 2 (by decide), hne 3 (by decide)]

/-- `fromUInt8` succeeds iff the byte is within `0..=3`. -/
theorem fromUInt8_isSome_iff (b : UInt8) : (fromUInt8 b).isSome = true ↔ b ≤ 3 := by
  constructor
  · intro h
    cases hd : fromUInt8 b with
    | none => simp [hd] at h
    | some m =>
      have hm : m.toUInt8 = b := toUInt8_of_fromUInt8 hd
      rw [← hm]
      exact toUInt8_le_three m
  · intro hle
    have hnat : b.toNat ≤ 3 := UInt8.le_iff_toNat_le.mp hle
    match hn : b.toNat with
    | 0 => have : b = 0 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 1 => have : b = 1 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 2 => have : b = 2 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | 3 => have : b = 3 := by apply UInt8.toNat_inj.mp; exact hn
           simp [fromUInt8, this]
    | n + 4 => omega

/-- Every move kind has cost at most `1`. -/
theorem moveCost_le_one (m : MoveKindTag) : moveCost m ≤ 1 := by
  cases m <;> decide

/-- A move has zero cost iff `isCostFree` returns `true`. -/
theorem moveCost_eq_zero_iff_costFree (m : MoveKindTag) :
    moveCost m = 0 ↔ isCostFree m = true := by
  cases m <;> decide

/-- Adding `1` to the maximum `UInt64` value overflows and returns `none`. -/
theorem checkedCostAdd_max_one_none :
    checkedCostAdd 0xFFFFFFFFFFFFFFFF 1 = none := by
  decide

/-- Adding zero cost never overflows and preserves the accumulator. -/
theorem checkedCostAdd_zero_right (acc : UInt64) :
    checkedCostAdd acc 0 = some acc := by
  unfold checkedCostAdd
  simp

end MoveKindTag

end POWL.CoreBridge
