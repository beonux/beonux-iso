.PHONY: check iso

check:
	@python3 scripts/check-readme.py
	@bash -n archiso/profiledef.sh
	@bash -n archiso/airootfs/usr/local/bin/beonux-live-session
	@bash -n archiso/airootfs/etc/profile.d/beonux-live-autostart.sh
	@bash -n bin/beonux-install
	@bash -n scripts/buildiso.sh
	@bash -n scripts/stage-desktop.sh
	@echo "[check] beonux-iso checks passed."

iso:
	@sudo bash scripts/buildiso.sh -p desktop -v -w /tmp/beonux-archiso-work
