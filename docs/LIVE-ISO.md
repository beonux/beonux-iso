# Beonux Live & Install ISO (Desktop Edition)

Beonux ships a bootable Arch-based live environment (`archiso`) that runs **Niri + Beonux Shell** completely in RAM without modifying any files on the host drive, and includes the **Beonux Online Installer** (`beonux-install`).

## Hardware & USB Preparation

- **Minimum:** 3 GB RAM, 30 GB storage
- **Recommended:** 8 GB RAM, 50 GB SSD/NVMe, stable internet connection (bare-metal installs are recommended over VMs)
- **USB drive:** 8 GB+ USB flash drive
- **Supported machines:** Broad x86-64-v3+ compatibility — including **Apple Intel MacBook Air 2019 (T2)** and **Geekom A9 (AMD Ryzen AI / Zen 5)**

## Live ISO Notes

- **Session & kernels:** The live ISO boots directly into a **Wayland** session (`niri` + Beonux Shell) and bundles:
  - `linux-cachyos` (Stable, default)
  - `linux-t2` + `apple-bce-dkms-git` + `t2fanrd` (Apple Intel MacBook Air 2019 keyboard, trackpad, audio, NVMe)
  - `linux-lts` (broad hardware fallback and `nomodeset` safe-graphics entry)
- **CPU optimization:** The live ISO uses `x86-64-v3` baseline packages so it boots on both Apple Intel (2019) and AMD Zen 4/5. During installation, `beonux-install` detects the host CPU and selects `beonux-znver4`, `beonux-v4`, or `beonux-v3`.
- **Flashing tools:** Rufus (Windows, **ISO image mode**), balenaEtcher (Windows/macOS/Linux), Ventoy, or `dd` on Linux.
- **Verification:** Check the `.sha256` hash (`shasum -a 256 -c beonux-desktop-*.iso.sha256`) and verify the `.sig` file against the Beonux / CachyOS GPG key (`F3B607488DB35A47` for CachyOS-derived repos) before flashing.

## Building from Source

Install `archiso`, `mkinitcpio-archiso`, `git`, `squashfs-tools`, `xorriso`, and `grub`, then run:

```bash
sudo ./scripts/buildiso.sh -p desktop -v -w /tmp/beonux-archiso-work
```

Or via `make iso`. Output `.iso` and `.sha256` are written to `out/`.
