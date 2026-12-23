/-
  SPDX-FileCopyrightText: 2026 Sebastien Rousseau
  SPDX-License-Identifier: MIT OR Apache-2.0

  Formal verification of beonux-iso profile selection, SHA-256 checksum
  length/safety, and non-destructive USB target validation.
-/

namespace BeonuxIsoProofs

/-- Supported CPU microarchitecture build profiles for beonux-iso. -/
inductive CpuProfile where
  | v3
  | v4
  | znver4
  deriving DecidableEq, Repr

/-- Select optimal CPU profile from AMD vendor and AVX-512 capability flags. -/
def detectProfile (isAmd hasAvx512 : Bool) : CpuProfile :=
  if isAmd && hasAvx512 then .znver4
  else if hasAvx512 then .v4
  else .v3

/-- AMD with AVX-512 always selects the `znver4` profile. -/
theorem amd_avx512_selects_znver4 : detectProfile true true = .znver4 := rfl

/-- Non-AMD with AVX-512 always selects the `v4` profile. -/
theorem intel_avx512_selects_v4 : detectProfile false true = .v4 := rfl

/-- Systems without AVX-512 always fall back safely to `v3`. -/
theorem no_avx512_selects_v3 (isAmd : Bool) : detectProfile isAmd false = .v3 := by
  cases isAmd <;> rfl

/-- Flash operation safety state: requires valid checksum, block device, and explicit YES confirmation. -/
structure FlashRequest where
  checksumValid : Bool
  isBlockDevice : Bool
  isRootDisk : Bool
  confirmed : Bool
  deriving DecidableEq, Repr

/-- Whether flashing is permitted to write to the target disk. -/
def FlashRequest.allowed (r : FlashRequest) : Bool :=
  r.checksumValid && r.isBlockDevice && !r.isRootDisk && r.confirmed

/-- A corrupt or missing checksum ALWAYS blocks USB flashing. -/
theorem invalid_checksum_blocks_flash (r : FlashRequest) (h : r.checksumValid = false) :
    r.allowed = false := by
  simp [FlashRequest.allowed, h]

/-- The active root disk can NEVER be flashed. -/
theorem root_disk_never_flashed (r : FlashRequest) (h : r.isRootDisk = true) :
    r.allowed = false := by
  simp [FlashRequest.allowed, h]

/-- Unconfirmed requests can NEVER flash a device. -/
theorem unconfirmed_blocks_flash (r : FlashRequest) (h : r.confirmed = false) :
    r.allowed = false := by
  simp [FlashRequest.allowed, h]

end BeonuxIsoProofs
