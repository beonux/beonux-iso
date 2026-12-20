<!-- SPDX-License-Identifier: MIT -->

<p align="center">
  <img src="https://raw.githubusercontent.com/beonux/.github/main/assets/beonux-org-avatar.png" alt="beonux-iso logo" width="128" />
</p>

<h1 align="center">beonux-iso</h1>

<p align="center">
  Bootable Wayland Live ISO builder with x86-64-v3, AMD znver4, and Apple Intel Mac detection plus a clean disk installer for Beonux OS.
</p>

<p align="center">
  <a href="https://github.com/beonux/beonux-iso/actions"><img src="https://img.shields.io/github/actions/workflow/status/beonux/beonux-iso/ci.yml?branch=feat%2Fv0.0.1&style=for-the-badge&logo=github" alt="CI Build" height="28" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-4349C8.svg?style=for-the-badge" alt="License: MIT" height="28" /></a>
  <img src="https://img.shields.io/badge/Arch%20ISO-archlinux-1793D1.svg?style=for-the-badge&logo=archlinux&logoColor=white" alt="Arch Linux ISO" height="28" />
  <img src="https://img.shields.io/badge/version-v0.0.1-9CA2FF.svg?style=for-the-badge" alt="Version v0.0.1" height="28" />
</p>

---

## Contents

- [Install](#install)
- [Requirements](#requirements)
- [Quick Start](#quick-start)
- [Capabilities at a glance](#capabilities-at-a-glance)
- [When not to use beonux-iso](#when-not-to-use-beonux-iso)
- [Development](#development)
- [Security](#security)
- [Stability guarantees](#stability-guarantees)
- [License](#license)

---

## Install

```bash
git clone https://github.com/beonux/beonux-iso.git
cd beonux-iso
make check
```

## Requirements

- Arch Linux / CachyOS build host with `archiso`, `squashfs-tools`, `grub`, `dosfstools`
- Target hardware: 3 GB+ RAM (8 GB recommended), 30 GB+ storage, 8 GB+ USB

## Quick Start

```bash
make check
# Build bootable Live ISO (requires Arch host with archiso):
make iso
```

## Capabilities at a glance

| Component | Purpose |
| :--- | :--- |
| `archiso/` | Live Wayland session profile with CPU-tier detection |
| `bin/beonux-install` | Clean guided disk installer deploying A/B partitions |
| `scripts/buildiso.sh` | Reproducible ISO builder and SHA-256 verification |

## When not to use beonux-iso

- As an everyday mutable Arch installer; `beonux-iso` deploys an immutable `EROFS` + `dm-verity` `/usr` system.

## Development

See [`DEVELOPMENT.md`](DEVELOPMENT.md) and [`CONTRIBUTING.md`](CONTRIBUTING.md). All work happens on `feat/v<next-version>` branches and must pass `make check` before merge.

## Security

See [`SECURITY.md`](SECURITY.md) for private vulnerability reporting and Beonux security guarantees (zero listening ports, read-only `EROFS` + `dm-verity` `/usr`, and post-quantum SSH defaults).

## Stability guarantees

`beonux-iso` follows `0.0.1` incremental SemVer (`0.0.999` → `0.1.0`). Breaking changes increment minor/major versions once `0.1.0+` is reached.

## License

Licensed under the [MIT License](LICENSE).
