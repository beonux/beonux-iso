# Beonux ISO Agent Instructions

- **Versioning:** Starts at `0.0.1` and increments by `0.0.1`.
- **Branching:** Work on `feat/v<next-version>`; `main` stays empty until PR merge.
- **Verification:** Always run `make check` after changes.
- **Principles:** Ephemeral RAM-only live session (zero host disk writes), `x86-64-v3` baseline for broad hardware compatibility, online installer follows Dusk & Porcelain design.
