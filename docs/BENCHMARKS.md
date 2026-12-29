# beonux-iso · verification notes

| Scenario | Result | Environment |
| :--- | ---: | :--- |
| Boot menu to usable launcher | 60-second goal, unverified | Measure on each USB and computer pairing |

On a disposable Arch builder, stage the [settings of the image](https://github.com/beonux/beonux-core/tree/feat/v0.0.1/mkosi.extra) and [assembled shell](https://github.com/beonux/beonux-shell/tree/feat/v0.0.1) as described in [the live guide](../docs/LIVE-ISO.md). Review `scripts/buildiso.sh` before running `make iso`, which invokes sudo. Test the output under `out/` without attaching a physical disk. Time three cold boots from menu selection to a launcher that accepts input. Report the median and the full range.

Record the commit with `git rev-parse HEAD`, the environment and the complete output. A successful source check cannot establish desktop speed, hardware compatibility or recovery after a power loss.
