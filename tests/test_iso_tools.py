"""Module `tests/test_iso_tools.py` for beonux."""
import hashlib
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INSTALL_BIN = ROOT / "bin" / "beonux-install"
VERIFY_SCRIPT = ROOT / "scripts" / "verify-iso.sh"
FLASH_SCRIPT = ROOT / "scripts" / "flash-usb.sh"
QEMU_SCRIPT = ROOT / "scripts" / "test-iso-qemu.sh"
STAGE_SCRIPT = ROOT / "scripts" / "stage-desktop.sh"


class TestBeonuxISOTools(unittest.TestCase):
    """Class `TestBeonuxISOTools`."""
    def setUp(self):
        """Function `setUp`."""
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)

    def tearDown(self):
        """Function `tearDown`."""
        self.tmp.cleanup()

    def test_install_detect_profiles_from_cpuinfo(self):
        """Function `test_install_detect_profiles_from_cpuinfo`."""
        cases = [
            ("vendor_id : AuthenticAMD\nflags : avx2 avx512f\n", "beonux-znver4"),
            ("vendor_id : GenuineIntel\nflags : avx2 avx512f\n", "beonux-v4"),
            ("vendor_id : GenuineIntel\nflags : sse4_2 avx2\n", "beonux-v3"),
        ]
        for content, expected in cases:
            cpuinfo = self.dir / f"cpuinfo_{expected}"
            cpuinfo.write_text(content, encoding="utf-8")
            env = dict(os.environ, BEONUX_CPUINFO_FILE=str(cpuinfo))
            res = subprocess.run(
                ["bash", str(INSTALL_BIN), "--detect"],
                capture_output=True,
                text=True,
                env=env,
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertTrue(res.stdout.strip().startswith(expected), res.stdout)

    def test_install_dry_run_is_non_destructive(self):
        """Function `test_install_dry_run_is_non_destructive`."""
        meminfo = self.dir / "meminfo"
        meminfo.write_text("MemTotal: 8388608 kB\n")
        res = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--profile", "beonux-v3", "--release-url", "http://127.0.0.1:9"],
            env=dict(os.environ, BEONUX_MEMINFO_FILE=str(meminfo)),
            capture_output=True,
            text=True,
        )
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertIn("[dry-run]", res.stdout)
        self.assertIn("beonux-v3", res.stdout)

    def test_verify_iso_accepts_valid_and_rejects_corrupt_checksum(self):
        """Function `test_verify_iso_accepts_valid_and_rejects_corrupt_checksum`."""
        iso = self.dir / "beonux-desktop-0.0.1.iso"
        payload = b"beonux-live-iso-mock-image-v0.0.1"
        iso.write_bytes(payload)
        digest = hashlib.sha256(payload).hexdigest()
        sha_file = self.dir / "beonux-desktop-0.0.1.iso.sha256"
        sha_file.write_text(f"{digest}  {iso.name}\n", encoding="utf-8")

        ok = subprocess.run(
            ["bash", str(VERIFY_SCRIPT), str(iso), "--no-boot-check"],
            capture_output=True,
            text=True,
        )
        self.assertEqual(ok.returncode, 0, ok.stderr)

        sha_file.write_text(f"{'0' * 64}  {iso.name}\n", encoding="utf-8")
        bad = subprocess.run(
            ["bash", str(VERIFY_SCRIPT), str(iso), "--no-boot-check"],
            capture_output=True,
            text=True,
        )
        self.assertNotEqual(bad.returncode, 0)

    def test_flash_usb_dry_run_requires_valid_checksum(self):
        """Function `test_flash_usb_dry_run_requires_valid_checksum`."""
        iso = self.dir / "beonux-desktop-0.0.1.iso"
        iso.write_bytes(b"beonux-usb-test")
        # Fails without .sha256
        no_sha = subprocess.run(
            ["bash", str(FLASH_SCRIPT), "--iso", str(iso), "--device", "/dev/null", "--dry-run"],
            capture_output=True,
            text=True,
        )
        self.assertNotEqual(no_sha.returncode, 0)

        # Passes --dry-run with matching .sha256
        digest = hashlib.sha256(b"beonux-usb-test").hexdigest()
        (self.dir / f"{iso.name}.sha256").write_text(f"{digest}  {iso.name}\n", encoding="utf-8")
        ok = subprocess.run(
            ["bash", str(FLASH_SCRIPT), "--iso", str(iso), "--device", "/dev/sdz", "--dry-run"],
            capture_output=True,
            text=True,
        )
        self.assertEqual(ok.returncode, 0, ok.stderr)
        self.assertIn("[dry-run]", ok.stdout)

    def test_qemu_dry_run_builds_live_uefi_command(self):
        """Function `test_qemu_dry_run_builds_live_uefi_command`."""
        iso = self.dir / "beonux-desktop-0.0.1.iso"
        iso.write_bytes(b"iso")
        res = subprocess.run(
            ["bash", str(QEMU_SCRIPT), "--iso", str(iso), "--ram", "4096", "--cpus", "4", "--dry-run"],
            capture_output=True,
            text=True,
        )
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertIn("qemu-system-x86_64", res.stdout)
        self.assertIn("-cdrom", res.stdout)

    def test_stage_desktop_stages_full_live_airootfs(self):
        """Function `test_stage_desktop_stages_full_live_airootfs`."""
        src = self.dir / "src"
        airootfs = self.dir / "airootfs"
        files = {
            "beonux-settings/usr/bin/beonux-assist": "#!/usr/bin/env python3\n",
            "beonux-settings/usr/bin/beonux-search": "#!/usr/bin/env python3\n",
            "beonux-settings/usr/lib/systemd/user/beonux-ai.service": "[Unit]\n",
            "beonux-settings/etc/zsh/beonux-shift-tab.zsh": "# shift-tab\n",
            "beonux-settings/etc/zsh/zshrc": "# zshrc\n",
            "beonux-settings/etc/profile.d/95-beonux-ai-env.sh": "export OLLAMA_HOST=http://127.0.0.1:11434\n",
            "beonux-settings/etc/ssh/ssh_config.d/10-beonux-pqc.conf": "Host *\n",
            "beonux-settings/usr/share/beonux/niri/config.kdl": "overview { backdrop-color \"#0d0d18\" }\n",
            "beonux-settings/usr/share/beonux/dms/settings.json": "{}\n",
            "beonux-settings/usr/share/beonux/kitty/kitty.conf": "font_size 11\n",
            "beonux-shell/build/shell/Common/Beonux.js": "// palette",
            "beonux-shell/build/shell/DCommon/Widgets/Symbols.js": "// icons",
            "beonux-shell/build/shell/DMSShell.qml": "import QtQuick\n",
            "beonux-shell/shell/PLUGINS/BeonuxAI/plugin.json": "{\"id\":\"beonuxAI\"}\n",
            "beonux-icons/themes/beonux/index.theme": "[Icon Theme]\n",
            "beonux-icons/themes/beonux-dark/index.theme": "[Icon Theme]\n",
        }
        for rel, body in files.items():
            p = src / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(body, encoding="utf-8")

        res = subprocess.run(
            ["bash", str(STAGE_SCRIPT), str(src), str(airootfs)],
            capture_output=True,
            text=True,
        )
        self.assertEqual(res.returncode, 0, res.stderr)
        for expected in (
            "usr/bin/beonux-assist",
            "usr/bin/beonux-search",
            "usr/lib/systemd/user/beonux-ai.service",
            "etc/zsh/beonux-shift-tab.zsh",
            "etc/ssh/ssh_config.d/10-beonux-pqc.conf",
            "usr/share/beonux/niri/config.kdl",
            "usr/share/beonux/shell/DMSShell.qml",
            "usr/share/beonux/shell/PLUGINS/BeonuxAI/plugin.json",
            "usr/share/icons/beonux-dark/index.theme",
        ):
            self.assertTrue((airootfs / expected).is_file(), f"missing staged {expected}")

    def test_archiso_packages_include_core_mvp(self):
        """Function `test_archiso_packages_include_core_mvp`."""
        pkgs = {
            line.strip()
            for line in (ROOT / "archiso" / "packages.x86_64").read_text(encoding="utf-8").splitlines()
            if line.strip() and not line.strip().startswith("#")
        }
        for required in ("linux-cachyos", "linux-lts", "linux-t2", "niri", "quickshell", "fuse2", "fuse3", "distrobox", "podman", "tmux", "llama-cpp"):
            self.assertIn(required, pkgs, f"missing package {required}")

    def test_cachyos_live_iso_boot_and_readonly_invariants(self):
        # Ventoy loopback + UEFI systemd-boot entries + root buildiso.sh/testiso.sh
        """Function `test_cachyos_live_iso_boot_and_readonly_invariants`."""
        for rel in (
            "buildiso.sh",
            "testiso.sh",
            "archiso/grub/grub.cfg",
            "archiso/grub/loopback.cfg",
            "archiso/efiboot/loader/loader.conf",
            "archiso/efiboot/loader/entries/01-beonux-cachyos.conf",
            "archiso/efiboot/loader/entries/02-beonux-t2.conf",
            "archiso/efiboot/loader/entries/03-beonux-lts.conf",
            "archiso/efiboot/loader/entries/04-beonux-nomodeset.conf",
            "archiso/airootfs/etc/mkinitcpio.conf.d/archiso.conf",
            "archiso/airootfs/etc/systemd/journald.conf.d/volatile-storage.conf",
            "archiso/airootfs/etc/systemd/logind.conf.d/do-not-suspend.conf",
            "archiso/airootfs/etc/polkit-1/rules.d/49-beonux-live.rules",
            "archiso/airootfs/etc/systemd/system/pacman-init.service",
        ):
            self.assertTrue((ROOT / rel).is_file(), f"missing {rel}")

        # Verify systemd-gpt-auto-generator is masked to /dev/null so live boot never touches internal disks
        gpt_gen = ROOT / "archiso/airootfs/etc/systemd/system-generators/systemd-gpt-auto-generator"
        self.assertTrue(gpt_gen.is_symlink(), "systemd-gpt-auto-generator must be masked symlink")
        self.assertEqual(os.readlink(gpt_gen), "/dev/null")


if __name__ == "__main__":
    unittest.main()
