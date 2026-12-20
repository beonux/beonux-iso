# Beonux Live & Install ISO

Bootable Arch-based live environment (`archiso`) for **Beonux Desktop Edition** (Niri + Beonux Shell v0.0.1 + Beonux Icons v0.0.1), supporting **Apple Intel MacBook Air 2019 (T2)** and **Geekom A9 (AMD Zen 5)** with Stable (`linux-cachyos`), T2 (`linux-t2`), and LTS (`linux-lts`) kernels.

See [docs/LIVE-ISO.md](docs/LIVE-ISO.md) for hardware requirements, flashing tools, and verification.

## Targets

- `make check` — validate ISO scripts and `archiso` profile syntax
- `make iso` — build the live/install `.iso` and `.sha256` (`sudo ./scripts/buildiso.sh -p desktop -v -w`)
