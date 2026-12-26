/-
  SPDX-FileCopyrightText: 2026 Sebastien Rousseau
  SPDX-License-Identifier: MIT OR Apache-2.0

  Formal completeness proofs for beonux's six-locale i18n catalog.
-/

namespace BeonuxIsoProofs

/-- Supported six-locale catalog. -/
inductive Locale where
  | enGB
  | enUS
  | frFR
  | deDE
  | esES
  | jaJP
  deriving DecidableEq, Repr

/-- BCP-47 tag for each locale. -/
def Locale.code : Locale → String
  | .enGB => "en-GB"
  | .enUS => "en-US"
  | .frFR => "fr-FR"
  | .deDE => "de-DE"
  | .esES => "es-ES"
  | .jaJP => "ja-JP"

/-- Every locale has a non-empty BCP-47 tag. -/
theorem locale_code_nonempty (l : Locale) : l.code ≠ "" := by
  cases l <;> decide

/-- Distinct locales have distinct BCP-47 tags. -/
theorem locale_code_injective (a b : Locale) (h : a.code = b.code) : a = b := by
  cases a <;> cases b <;> simp [Locale.code] at h ⊢

end BeonuxIsoProofs
