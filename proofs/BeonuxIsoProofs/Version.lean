/-
  SPDX-FileCopyrightText: 2026 Sebastien Rousseau
  SPDX-License-Identifier: MIT OR Apache-2.0

  Formal verification of beonux dotted numeric version rollover ordering.
-/

namespace BeonuxIsoProofs

/-- Compare two natural numbers into `Ordering`. -/
def cmpNat (a b : Nat) : Ordering :=
  if a < b then Ordering.lt
  else if b < a then Ordering.gt
  else Ordering.eq

/-- Lexicographic dotted numeric version comparison with zero padding. -/
def cmpVersion : List Nat → List Nat → Ordering
  | [], [] => Ordering.eq
  | a :: as, [] =>
    match cmpNat a 0 with
    | Ordering.eq => cmpVersion as []
    | o => o
  | [], b :: bs =>
    match cmpNat 0 b with
    | Ordering.eq => cmpVersion [] bs
    | o => o
  | a :: as, b :: bs =>
    match cmpNat a b with
    | Ordering.eq => cmpVersion as bs
    | o => o

/-- `cmpNat` is reflexive. -/
theorem cmpNat_refl (a : Nat) : cmpNat a a = Ordering.eq := by
  simp [cmpNat]

/-- `cmpVersion` is reflexive. -/
theorem cmpVersion_refl : ∀ v : List Nat, cmpVersion v v = Ordering.eq
  | [] => by simp [cmpVersion]
  | a :: as => by simp [cmpVersion, cmpNat_refl, cmpVersion_refl as]

/-- Rollover ordering: `0.0.999 < 0.1.0`. -/
theorem version_minor_rollover : cmpVersion [0, 0, 999] [0, 1, 0] = Ordering.lt := by
  simp [cmpVersion, cmpNat]

/-- Rollover ordering: `0.999.999 < 1.0.0`. -/
theorem version_major_rollover : cmpVersion [0, 999, 999] [1, 0, 0] = Ordering.lt := by
  simp [cmpVersion, cmpNat]

end BeonuxIsoProofs
