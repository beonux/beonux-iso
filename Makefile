TIER ?= beonux-v3
.PHONY: check test iso verify test-vm

check:
	@python3 scripts/check-diagrams.py
	@python3 scripts/check-readme.py
	@python3 scripts/check-name.py
	@python3 scripts/check_names.py
	@bash -n buildiso.sh
	@bash -n testiso.sh
	@bash -n archiso/profiledef.sh
	@bash -n archiso/airootfs/usr/local/bin/beonux-live-session
	@bash -n archiso/airootfs/etc/profile.d/beonux-live-autostart.sh
	@bash -n bin/beonux-install
	@bash -n scripts/buildiso.sh
	@bash -n scripts/stage-desktop.sh
	@bash scripts/test-stage-desktop.sh
	@bash -n scripts/verify-iso.sh
	@bash -n scripts/flash-usb.sh
	@bash -n scripts/test-iso-qemu.sh
	@echo "[check] beonux-iso checks passed."

test: check
	@python3 -m unittest discover -s tests -v

iso:
	@sudo bash scripts/buildiso.sh -p desktop -v -w /tmp/beonux-archiso-work -i "$(IMAGES)" -k "$(PUBLIC_KEY)" -t "$(TIER)"

.PHONY: iso-preview
iso-preview:
	@sudo bash scripts/buildiso.sh -p desktop -v -w /tmp/beonux-archiso-work -n

verify:
	@bash scripts/verify-iso.sh "$(ISO)"

test-vm:
	@bash scripts/test-iso-qemu.sh --iso "$(ISO)"

.PHONY: bench
bench:
	@bash scripts/bench.sh

.PHONY: coverage
coverage:
	@python3 scripts/coverage.py

.PHONY: lean
lean:
	@PATH="$$HOME/.elan/bin:$$PATH" bash -c 'cd proofs && lake build'

.PHONY: telemetry
telemetry:
	@python3 scripts/observability.py

.PHONY: sbom
sbom:
	@python3 scripts/sbom.py --verify
