<!-- SPDX-License-Identifier: MIT -->

<p align="center">
  <img src="https://cloudcdn.pro/beonux-icons/v1/logos/beonux-icons.svg" alt="Beonux b logo" width="128" />
</p>

<h1 align="center">beonux-iso</h1>

<p align="center">
  Try the Beonux desktop from a USB drive and decide whether it belongs on your computer.
</p>

<p align="center">
  <a href="https://github.com/beonux/beonux-iso/actions"><img src="https://img.shields.io/github/actions/workflow/status/beonux/beonux-iso/ci.yml?event=pull_request&amp;style=for-the-badge&amp;logo=github" alt="Build" height="28" /></a>
  <a href="https://github.com/beonux/beonux-iso/tree/main"><img src="https://img.shields.io/badge/source-v0.0.1-fc8d62?style=for-the-badge&amp;logo=github" alt="Source v0.0.1" height="28" /></a>
  <a href="DEVELOPMENT.md"><img src="https://img.shields.io/badge/docs-guide-4349C8?style=for-the-badge&amp;labelColor=555555&amp;logo=readthedocs" alt="Docs" height="28" /></a>
  <a href="https://scorecard.dev/viewer/?uri=github.com/beonux/beonux-iso"><img src="https://img.shields.io/ossf-scorecard/github.com/beonux/beonux-iso?style=for-the-badge&amp;label=OpenSSF%20Scorecard&amp;logo=openssf" alt="OpenSSF Scorecard" height="28" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg?style=for-the-badge" alt="License: MIT" height="28" /></a>
  <a href="#requirements"><img src="https://img.shields.io/badge/Arch%20Linux-93450a.svg?style=for-the-badge&amp;logo=linux" alt="Arch Linux" height="28" /></a>
</p>

<p align="center">
  <img src="https://cloudcdn.pro/beonux-shell/v1/images/demo-1200-0.0.1.webp" alt="Beonux Shell on niri. Open the launcher and control centre, then switch from Dusk to Porcelain." width="100%" />
</p>

---

## Contents

**Getting started**

- [Install](#install)
- [Requirements](#requirements)
- [Quick Start](#quick-start)

**The beonux-iso ecosystem**

- [The beonux-iso ecosystem](#the-beonux-iso-ecosystem)

**Desktop reference**

- [Capabilities at a glance](#capabilities-at-a-glance)
- [Ecosystem comparison](#ecosystem-comparison)
- [Benchmarks](#benchmarks)
- [Features](#features)
- [Configuration](#configuration)
- [Examples](#examples)

**Operational**

- [When not to use beonux-iso](#when-not-to-use-beonux-iso)
- [Development](#development)
- [Security](#security)
- [Documentation](#documentation)
- [Stability guarantees](#stability-guarantees)
- [License](#license)

---

## Install

**This is not how Beonux 0.0.1 is installed.** The USB key holds the normal image of [beonux-core](https://github.com/beonux/beonux-core), and it installs itself: see [Start from a USB key](https://github.com/beonux/beonux-core/blob/main/docs/LIVE-ISO.md). This repository keeps the earlier builder of a separate live system. It publishes no images.

**Building the preview?** Start with the source. These steps do not install an operating system.

```sh
git clone --branch feat/v0.0.1 https://github.com/beonux/beonux-iso.git
cd beonux-iso
```

---

## Requirements

For the source checks, use Git, Bash, Make, Python 3, curl and sha256sum. For an image build, use a disposable Arch Linux host with archiso, squashfs-tools, xorriso and GRUB. The live profile targets x86-64-v3. Plan for 8 GB RAM and a UEFI test machine. The online installer needs a network connection and a dedicated disk of at least 30 GiB.

| Start with | Intended hardware | Check before booting |
| :--- | :--- | :--- |
| `x86-64-v3` | Compatible Intel and AMD PCs, including some Intel Macs | Check the full v3 instruction set, UEFI, Wi-Fi, keyboard and storage support. Apple silicon uses a different architecture. |
| `znver4` | AMD Zen 4 and Zen 5 | Check the processor model and firmware settings. |

These are the two starting points. The source also contains an x86-64-v4 profile and an optional NVIDIA configuration.

---

## Quick Start

```sh
make test
bash scripts/buildiso.sh -h
```

This runs the staging, checksum and installer tests and shows the builder options. On a Linux test machine, use `bash bin/beonux-install --detect` to see the suggested profile and `bash bin/beonux-install --dry-run` to check prerequisites. An unreachable release manifest produces a warning in dry-run mode. It leaves your drives alone. Read [the live session guide](docs/LIVE-ISO.md) before preparing a USB drive.

---

## The beonux-iso ecosystem

Start with the [Beonux website](https://beonux.com/) for a tour of the desktop, or read the [USB guide](https://github.com/beonux/beonux-core/blob/main/docs/LIVE-ISO.md) to try it on your computer.

| Component | Purpose | Use case |
| :--- | :--- | :--- |
| [beonux.github.io](https://github.com/beonux/beonux.github.io) | The website, beonux.com. | Discover |
| [beonux-wiki](https://github.com/beonux/beonux-wiki) | The handbook, from the first start to troubleshooting. | Discover |
| [beonux-typography](https://github.com/beonux/beonux-typography) | How Beonux uses type, as a website in English and French. | Discover |
| [beonux-core](https://github.com/beonux/beonux-core) | The system image, its installer and its image tests. | Install |
| [beonux-mac](https://github.com/beonux/beonux-mac) | A Mac app that puts Beonux beside macOS. In preparation. | Install |
| [beonux-iso](https://github.com/beonux/beonux-iso) | The earlier builder of a live USB key. beonux-core replaces it. | Install |
| [beonux-calamares](https://github.com/beonux/beonux-calamares) | The earlier graphical installer. beonux-core replaces it. | Install |
| [beonux-shell](https://github.com/beonux/beonux-shell) | The top bar, dock, launcher, control centre and lock screen. | Desktop |
| [beonux-makiniri](https://github.com/beonux/beonux-makiniri) | The window manager of Beonux, and a Mac app with the same layout. | Desktop |
| [beonux-settings](https://github.com/beonux/beonux-settings) | System Settings, one app for every setting. | Desktop |
| [beonux-ai](https://github.com/beonux/beonux-ai) | The offline assistant, off until you turn it on. | Desktop |
| [beonux-fonts](https://github.com/beonux/beonux-fonts) | Beonux Sans, its terminal cut, and fonts for other languages. | Desktop |
| [beonux-icons](https://github.com/beonux/beonux-icons) | The icons, for light and dark. | Desktop |
| [beonux-wallpapers](https://github.com/beonux/beonux-wallpapers) | The wallpapers, each for light and dark. | Desktop |
| [beonux-plymouth](https://github.com/beonux/beonux-plymouth) | The picture while the computer starts. | Desktop |
| [beonux-common](https://github.com/beonux/beonux-common) | The code that the Beonux apps share. In preparation. | Apps |
| [beonux-preview](https://github.com/beonux/beonux-preview) | Pictures and PDF files. In preparation. | Apps |
| [beonux-video](https://github.com/beonux/beonux-video) | Video Player. In preparation. | Apps |
| [beonux-music](https://github.com/beonux/beonux-music) | Audio Player. In preparation. | Apps |
| [beonux-qr](https://github.com/beonux/beonux-qr) | QR codes, as a Rust library. | System |
| [beonux-passkey](https://github.com/beonux/beonux-passkey) | Passkeys kept on the computer. In preparation. | System |
| [beonux-decisions](https://github.com/beonux/beonux-decisions) | The rules for updates and for going back, with their proofs. | System |
| [beonux-upgrade](https://github.com/beonux/beonux-upgrade) | Updates: look for one, try it, keep it or go back. | Maintenance |
| [beonux-recovery](https://github.com/beonux/beonux-recovery) | Tools that repair a computer that does not start. | Maintenance |
| [beonux-press](https://github.com/beonux/beonux-press) | Pictures, artwork and facts for reviewers. | Project |
| [beonux-i18n](https://github.com/beonux/beonux-i18n) | The words of every translation, their style rules and one check. | Project |
| [.github](https://github.com/beonux/.github) | The page of the organisation and the rules of the community. | Project |

---

## Capabilities at a glance

| Area | Capability | Status |
| :--- | :--- | :--- |
| Live USB | Try the desktop before choosing a disk | Preview |
| System image | Choose a CPU profile and inspect the protected system files | Build recipe |
| First login | Start with familiar shortcuts and keep your own changes | Default files |
| Desktop | Find an app or switch between Dusk and Porcelain | Recorded on niri |

---

## Ecosystem comparison

| Project | Start here for | What you get | What you need |
| :--- | :---: | :---: | :---: |
| Desktop tour | Seeing the interface | A recorded session | A web browser |
| Live USB | Checking devices | A temporary session | A verified ISO |
| Guided installer | Replacing a system | A new disk image | A spare disk and network |

See [the comparison](docs/COMPARISON.md) for the evidence and limits.

---

## Benchmarks

| Scenario | Result | Environment |
| :--- | ---: | :--- |
| Boot menu to usable launcher | 60-second goal, unverified | Measure on each USB and computer pairing |

See [how to measure it](docs/BENCHMARKS.md).

---

## Features

### Look around before you install

The live session starts niri and opens **Install Beonux** in Kitty. Close that window to explore. Try your keyboard, trackpad, Wi-Fi, sound and external display. The live session is designed for temporary use. Leave internal volumes unmounted. For a guaranteed separation from your files, start in a VM with no host disks attached.

### Give your windows room

Open a terminal with **Super + Enter** and your files with **Super + E**. Niri places Kitty and Yazi in neighbouring columns. Open another app and the strip extends sideways. Your first two windows keep their width. Move left with **Super + H**, right with **Super + L**, or take in the whole workspace with **Super + Tab**.

Use **Super + A** for the control centre. In **Settings → Appearance → Theme & colors**, choose Dusk for a dark room or Porcelain for daylight. Contrast, transparency and motion have separate switches.

### When you’re ready

**Installation erases the selected disk, including other operating systems.** Back up first. Run `beonux-install` only on a disposable target during this preview. The installer suggests a CPU profile, asks for a disk and requests `YES` before writing. Stop if you cannot match the device, model and capacity.

---

## Configuration

The live package list includes Distrobox, Podman and FUSE for AppImages. Check the network and available storage before pulling a container or downloading a local AI model. A temporary session may discard both at shutdown.

See [the live package list](archiso/packages.x86_64), [session launcher](archiso/airootfs/usr/local/bin/beonux-live-session) and [installer](bin/beonux-install). The ISO uses one live baseline. The suggested profile selects the installed image. A separate v4 choice exists for some AVX-512 processors.

---

## Examples

For a built ISO, replace the example path with your own. Use an independently authenticated signing key to check any supplied signature. The resulting image still needs a boot test.

```sh
./scripts/verify-iso.sh out/beonux-desktop-0.0.1-x86_64-beonux-v3.iso --pubkey /path/to/trusted-release.pub
make test-vm ISO=out/beonux-desktop-0.0.1-x86_64-beonux-v3.iso
```

On a live test machine, inspect the hardware without starting the installer.

```sh
lscpu
lsblk -d -o NAME,SIZE,MODEL,TRAN
```

For Intel Macs, confirm that external boot is available and test the keyboard, trackpad and wireless adapter. The live package list includes T2 components. Compatibility varies by model.

---

## When not to use beonux-iso

The installer writes a whole disk. Do not use it to preserve existing partitions, set up dual boot or upgrade a working installation.

---

## Development

```sh
make check
```

On a disposable Arch builder, stage the [settings](https://github.com/beonux/beonux-settings/tree/main) and [assembled shell](https://github.com/beonux/beonux-shell/tree/main) as described in [the live guide](docs/LIVE-ISO.md). Review `scripts/buildiso.sh` before running `make iso`, which invokes sudo. Test the output under `out/` without attaching a physical disk. Time three cold boots from menu selection to a launcher that accepts input. Report the median and the full range.

---

## Security

The installer authenticates the manifest with the trusted release key, then checks the selected disk image against its SHA-256 digest. The offline release USB carries the image for its CPU tier. The live profile signs in automatically and must be treated as a public session.

Use [beonux-iso security policy](SECURITY.md) for vulnerability reports. Keep sensitive findings out of public issues.

---

## Documentation

- [Hardware and boot checklist](docs/LIVE-ISO.md)
- [Build script](scripts/buildiso.sh)
- [Profile definition](archiso/profiledef.sh)
- [Desktop tour and full-size screenshots](https://github.com/beonux/beonux-shell/tree/main#see-it-in-action)
- [Beonux organisation](https://github.com/beonux)

---

## Stability guarantees

The preview does not guarantee an installation path, image availability or a boot time on your hardware.

---

## License

The [MIT licence](LICENSE) covers this repository’s original work. The [Beonux Icons licence](https://github.com/beonux/beonux-icons/blob/main/LICENSE) sets separate terms for artwork. Third-party assets retain their own notices.
