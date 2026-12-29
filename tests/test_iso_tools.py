"""Module `tests/test_iso_tools.py` for beonux."""
import hashlib
import os
import re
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

    def test_the_installer_chooses_the_image_for_the_processor(self):
        """Verify x86-64-v3/v4/znver4 detection and strict rejection of SSE2-only CPUs."""
        v3_flags = "sse2 ssse3 sse4_1 sse4_2 popcnt cx16 lahf_lm avx avx2 bmi1 bmi2 f16c fma movbe xsave lzcnt"
        v4_flags = f"{v3_flags} avx512f avx512bw avx512cd avx512dq avx512vl"
        cases = [
            (f"vendor_id : AuthenticAMD\nflags : {v4_flags}\n", "beonux-znver4"),
            (f"vendor_id : GenuineIntel\nflags : {v4_flags}\n", "beonux-v4"),
            (f"vendor_id : GenuineIntel\nflags : {v3_flags}\n", "beonux-v3"),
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

        # SSE2-only CPU MUST be rejected (never silently recommended x86-64-v3)
        sse2_only = self.dir / "cpuinfo_sse2_only"
        sse2_only.write_text("vendor_id : GenuineIntel\nflags : fpu vme de pse tsc msr pae sse sse2\n", encoding="utf-8")
        bad = subprocess.run(
            ["bash", str(INSTALL_BIN), "--detect"],
            capture_output=True,
            text=True,
            env=dict(os.environ, BEONUX_CPUINFO_FILE=str(sse2_only)),
        )
        self.assertNotEqual(bad.returncode, 0)
        self.assertIn("Unsupported CPU", bad.stderr)

    def test_the_installer_refuses_an_unsuitable_disk(self):
        """Verify block-device safety rejects live medium, mounted disks, partitions, and tiny disks."""
        import json

        table = {
            "blockdevices": [
                {
                    "name": "sda",
                    "path": "/dev/sda",
                    "type": "disk",
                    "size": 64 * 1024**3,
                    "mountpoints": [None],
                    "children": [
                        {
                            "name": "sda1",
                            "path": "/dev/sda1",
                            "type": "part",
                            "size": 64 * 1024**3,
                            "mountpoints": ["/run/archiso/bootmnt"],
                        }
                    ],
                },
                {
                    "name": "nvme0n1",
                    "path": "/dev/nvme0n1",
                    "type": "disk",
                    "size": 256 * 1024**3,
                    "mountpoints": [None],
                    "children": [],
                },
                {
                    "name": "sdb",
                    "path": "/dev/sdb",
                    "type": "disk",
                    "size": 16 * 1024**3,
                    "mountpoints": [None],
                    "children": [],
                },
            ]
        }
        lsblk_file = self.dir / "lsblk.json"
        lsblk_file.write_text(json.dumps(table), encoding="utf-8")
        env = dict(os.environ, BEONUX_LSBLK_JSON=str(lsblk_file))

        # Eligible unused 256 GB whole disk passes
        ok = subprocess.run(
            ["bash", str(INSTALL_BIN), "--validate-disk", "/dev/nvme0n1"],
            capture_output=True, text=True, env=env,
        )
        self.assertEqual(ok.returncode, 0, ok.stderr)
        self.assertIn("Eligible target disk", ok.stdout)

        # Live medium disk (/run/archiso/bootmnt) MUST be rejected
        live = subprocess.run(
            ["bash", str(INSTALL_BIN), "--validate-disk", "/dev/sda"],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(live.returncode, 0)
        self.assertIn("active mountpoints", live.stderr)

        # Partition (/dev/sda1) MUST be rejected
        part = subprocess.run(
            ["bash", str(INSTALL_BIN), "--validate-disk", "/dev/sda1"],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(part.returncode, 0)
        self.assertIn("type=disk", part.stderr)

        # Undersized 16 GB disk MUST be rejected
        tiny = subprocess.run(
            ["bash", str(INSTALL_BIN), "--validate-disk", "/dev/sdb"],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(tiny.returncode, 0)
        self.assertIn("minimum 30.0 GB", tiny.stderr)

    def test_an_offline_install_checks_the_image_without_a_network(self):
        """Verify airplane-mode offline install validates local SHA256SUMS and rejects tampering."""
        offline_dir = self.dir / "offline_usb"
        offline_dir.mkdir()
        img = offline_dir / "beonux-v3_0.0.1.raw.zst"
        img.write_bytes(b"mock-signed-beonux-v3-image")
        digest = hashlib.sha256(b"mock-signed-beonux-v3-image").hexdigest()
        (offline_dir / "SHA256SUMS").write_text(f"{digest}  {img.name}\n", encoding="utf-8")

        meminfo = self.dir / "meminfo"
        meminfo.write_text("MemTotal: 8388608 kB\n", encoding="utf-8")
        v3_flags = "sse2 ssse3 sse4_1 sse4_2 popcnt cx16 lahf_lm avx avx2 bmi1 bmi2 f16c fma movbe xsave lzcnt"
        cpuinfo = self.dir / "cpuinfo_v3"
        cpuinfo.write_text(f"vendor_id : GenuineIntel\nflags : {v3_flags}\n", encoding="utf-8")
        env = dict(
            os.environ,
            BEONUX_MEMINFO_FILE=str(meminfo),
            BEONUX_CPUINFO_FILE=str(cpuinfo),
        )

        ok = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--offline-dir", str(offline_dir), "--allow-unsigned"],
            capture_output=True, text=True, env=env,
        )
        self.assertEqual(ok.returncode, 0, ok.stderr)
        self.assertIn("Offline USB media", ok.stdout)
        self.assertIn("Offline USB image beonux-v3_0.0.1.raw.zst verified", ok.stdout)

        # Unsigned offline bundle MUST be rejected by default without --allow-unsigned
        default_unsigned = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--offline-dir", str(offline_dir)],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(default_unsigned.returncode, 0)
        self.assertIn("signature or public key is missing", default_unsigned.stderr)

        # Tampering with offline image MUST fail verification even with --allow-unsigned
        img.write_bytes(b"tampered-image")
        bad = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--offline-dir", str(offline_dir), "--allow-unsigned"],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(bad.returncode, 0)

    def test_the_hardware_check_tells_passed_from_failed_and_not_tested(self):
        """Verify beonux-hwcheck runs locally without mounting drives and classifies all probes."""
        import json

        hwcheck_bin = ROOT / "bin" / "beonux-hwcheck"
        vendor = self.dir / "sys_vendor"
        vendor.write_text("Apple Inc.\n", encoding="utf-8")
        product = self.dir / "product_name"
        product.write_text("MacBookAir8,2\n", encoding="utf-8")
        power = self.dir / "power_state"
        power.write_text("freeze mem disk\n", encoding="utf-8")
        snd = self.dir / "asound"
        snd.mkdir()
        (snd / "cards").write_text(" 0 [PCH]: HDA-Intel - HDA Intel PCH\n", encoding="utf-8")
        net = self.dir / "net"
        (net / "wlan0" / "wireless").mkdir(parents=True)
        backlight = self.dir / "backlight"
        (backlight / "intel_backlight").mkdir(parents=True)
        cpuinfo = self.dir / "cpuinfo_sse2"
        cpuinfo.write_text("vendor_id : GenuineIntel\nflags : sse sse2\n", encoding="utf-8")

        env = dict(
            os.environ,
            BEONUX_SYS_VENDOR_FILE=str(vendor),
            BEONUX_PRODUCT_NAME_FILE=str(product),
            BEONUX_POWER_STATE_FILE=str(power),
            BEONUX_SND_DIR=str(snd),
            BEONUX_NET_DIR=str(net),
            BEONUX_BACKLIGHT_DIR=str(backlight),
            BEONUX_CPUINFO_FILE=str(cpuinfo),
        )
        res = subprocess.run(["bash", str(hwcheck_bin), "--json"], capture_output=True, text=True, env=env)
        self.assertEqual(res.returncode, 0, res.stderr)
        data = json.loads(res.stdout)
        self.assertEqual(data["schema"], "beonux.hwcheck.v1")
        self.assertEqual(data["headline"], "Try it on this Mac")
        self.assertTrue(data["local_only"])
        self.assertFalse(data["internal_drives_mounted"])
        self.assertEqual(data["checks"]["cpu_tier"]["status"], "failed")
        self.assertEqual(data["checks"]["audio_output"]["status"], "passed")
        self.assertEqual(data["checks"]["microphone"]["status"], "untested")
        self.assertEqual(data["checks"]["wifi"]["status"], "passed")
        self.assertEqual(data["checks"]["brightness"]["status"], "passed")
        self.assertEqual(data["checks"]["suspend"]["status"], "passed")

    def test_a_dry_run_of_the_installer_changes_nothing(self):
        """Function `test_a_dry_run_of_the_installer_changes_nothing`."""
        meminfo = self.dir / "meminfo"
        meminfo.write_text("MemTotal: 8388608 kB\n")
        res = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--profile", "beonux-v3", "--release-url", "http://127.0.0.1:9"],
            env=dict(os.environ, BEONUX_MEMINFO_FILE=str(meminfo)),
            capture_output=True,
            text=True,
        )
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("Stable internet required", res.stderr)
        self.assertNotIn("Flashing", res.stdout)

    def test_only_an_iso_with_the_right_checksum_is_accepted(self):
        """Function `test_only_an_iso_with_the_right_checksum_is_accepted`."""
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

    def test_a_usb_stick_is_not_written_without_the_right_checksum(self):
        """Function `test_a_usb_stick_is_not_written_without_the_right_checksum`."""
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

    def test_the_dry_run_shows_the_command_of_the_virtual_machine(self):
        """Function `test_the_dry_run_shows_the_command_of_the_virtual_machine`."""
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

    def test_live_system_carries_the_code_name(self):
        """The live system reports the same release name as the image."""
        release = Path(STAGE_SCRIPT).parents[1] / "archiso/airootfs/etc/os-release"
        lines = release.read_text(encoding="utf-8").splitlines()
        self.assertIn('VERSION="0.0.1 (Prodigy)"', lines)
        self.assertIn("VERSION_CODENAME=prodigy", lines)

    def test_live_system_has_no_other_text_font(self):
        """The live system installs no text font besides the Beonux fonts."""
        archiso = Path(STAGE_SCRIPT).parents[1] / "archiso"
        packages = (archiso / "packages.x86_64").read_text(encoding="utf-8").split()
        self.assertEqual([p for p in packages if p.startswith(("noto-", "ttf-", "otf-", "inter-"))], [])
        left_out = re.findall(r"(?m)^NoExtract +=(.*)$", (archiso / "pacman.conf").read_text(encoding="utf-8"))
        self.assertEqual({path.strip() for path in left_out}, {"usr/share/fonts/Adwaita/*", "usr/lib/kitty/fonts/SymbolsNerdFontMono-Regular.ttf"})

    def test_the_live_system_gets_every_file_of_the_desktop(self):
        """Function `test_the_live_system_gets_every_file_of_the_desktop`."""
        src = self.dir / "src"
        airootfs = self.dir / "airootfs"
        files = {
            "beonux-ai/usr/bin/beonux-assist": "#!/usr/bin/env python3\n",
            "beonux-ai/usr/share/applications/beonux-ai-setup.desktop": "[Desktop Entry]\n",
            "beonux-core/mkosi.extra/usr/bin/beonux-search": "#!/usr/bin/env python3\n",
            "beonux-ai/usr/lib/systemd/user/beonux-ai.service": "[Unit]\n",
            "beonux-core/mkosi.extra/etc/zsh/beonux-shift-tab.zsh": "# shift-tab\n",
            "beonux-core/mkosi.extra/etc/zsh/zshrc": "# zshrc\n",
            "beonux-core/mkosi.extra/etc/ssh/ssh_config.d/10-beonux-pqc.conf": "Host *\n",
            "beonux-core/mkosi.extra/usr/share/beonux/niri/config.kdl": "overview { backdrop-color \"#0d0d18\" }\n",
            "beonux-core/mkosi.extra/usr/share/beonux/dms/settings.json": "{}\n",
            "beonux-core/mkosi.extra/usr/share/beonux/kitty/kitty.conf": "font_size 11\n",
            "beonux-core/mkosi.extra/usr/share/beonux/yazi/theme.toml": "[icon]\n",
            "beonux-core/mkosi.extra/etc/fonts/conf.d/60-beonux.conf": "<fontconfig/>",
            "beonux-fonts/fonts/beonux-sans/beonux-sans-caption.ttf": "beonux-sans fixture",
            "beonux-fonts/fonts/beonux-sans/OFL.txt": "beonux-sans fixture",
            "beonux-fonts/fonts/beonux-sans-mono/BeonuxSansMono-Regular.ttf": "beonux-sans-mono fixture",
            "beonux-fonts/fonts/beonux-sans-mono/OFL.txt": "beonux-sans-mono fixture",
            "beonux-fonts/fonts/beonux-sans-languages/BeonuxSansArabic.ttf": "beonux-sans-languages fixture",
            "beonux-fonts/fonts/beonux-sans-languages/OFL.txt": "beonux-sans-languages fixture",
            "beonux-shell/build/shell/Common/Beonux.js": "// palette",
            "beonux-shell/build/shell/DCommon/Widgets/Symbols.js": "// icons",
            "beonux-shell/build/shell/DMSShell.qml": "import QtQuick\n",
            "beonux-ai/shell/PLUGINS/BeonuxAI/plugin.json": "{\"id\":\"beonuxAI\"}\n",
            "beonux-icons/themes/beonux/index.theme": "[Icon Theme]\n",
            "beonux-icons/themes/beonux-dark/index.theme": "[Icon Theme]\n",
        }
        for rel, body in files.items():
            p = src / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(body, encoding="utf-8")
        fonts = src / "beonux-fonts/fonts"
        (fonts / "SHA256SUMS").write_text("".join(
            f"{hashlib.sha256(font.read_bytes()).hexdigest()}  {font.relative_to(fonts)}\n"
            for font in sorted(fonts.rglob("*.*"))))

        offline_bundle = self.dir / "offline_bundle"
        offline_bundle.mkdir()
        image = offline_bundle / "beonux-v3_0.0.1.raw.zst"
        image.write_bytes(b"img")
        sums = offline_bundle / "SHA256SUMS"
        sums.write_text(f"{hashlib.sha256(image.read_bytes()).hexdigest()}  {image.name}\n")
        private = self.dir / "fixture.key"
        trusted = self.dir / "trusted.pub"
        subprocess.run(["openssl", "genpkey", "-algorithm", "ED25519", "-out", private], check=True)
        subprocess.run(["openssl", "pkey", "-in", private, "-pubout", "-out", trusted], check=True)
        subprocess.run(["openssl", "pkeyutl", "-sign", "-rawin", "-inkey", private,
                        "-in", sums, "-out", offline_bundle / "SHA256SUMS.sig"], check=True)
        (offline_bundle / "unrelated-file").write_text("excluded from ISO")

        res = subprocess.run(
            ["bash", str(STAGE_SCRIPT), str(src), str(airootfs), str(offline_bundle), str(trusted)],
            capture_output=True,
            text=True,
        )
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertFalse((airootfs / "usr/share/beonux/offline-images/unrelated-file").exists())
        for expected in (
            "usr/bin/beonux-assist",
            "usr/bin/beonux-search",
            "usr/local/bin/beonux-install",
            "usr/local/bin/beonux-hwcheck",
            "usr/share/applications/beonux-hwcheck.desktop",
            "usr/share/applications/beonux-install.desktop",
            "usr/share/fonts/beonux-sans/beonux-sans-caption.ttf",
            "usr/share/licenses/beonux-sans/OFL.txt",
            "usr/share/fonts/beonux-sans-mono/BeonuxSansMono-Regular.ttf",
            "usr/share/fonts/beonux-sans-languages/BeonuxSansArabic.ttf",
            "etc/fonts/conf.d/60-beonux.conf",
            "usr/share/beonux/offline-images/SHA256SUMS",
            "usr/share/beonux/offline-images/beonux-v3_0.0.1.raw.zst",
            "usr/share/beonux/keys/beonux-release.pub",
            "usr/lib/systemd/user/beonux-ai.service",
            "usr/share/applications/beonux-ai-setup.desktop",
            "etc/zsh/beonux-shift-tab.zsh",
            "etc/ssh/ssh_config.d/10-beonux-pqc.conf",
            "usr/share/beonux/niri/config.kdl",
            "usr/share/beonux/shell/DMSShell.qml",
            "usr/share/beonux/shell/PLUGINS/BeonuxAI/plugin.json",
            "usr/share/icons/beonux-dark/index.theme",
        ):
            self.assertTrue((airootfs / expected).is_file(), f"missing staged {expected}")

    def test_the_installer_refuses_a_release_with_a_wrong_signature(self):
        """Verify offline installer authenticates Ed25519 signature on SHA256SUMS and rejects forgery."""
        offline_dir = self.dir / "signed_usb"
        offline_dir.mkdir()
        img = offline_dir / "beonux-v3_0.0.1.raw.zst"
        img.write_bytes(b"signed-beonux-v3-payload")
        digest = hashlib.sha256(b"signed-beonux-v3-payload").hexdigest()
        sums = offline_dir / "SHA256SUMS"
        sums.write_text(f"{digest}  {img.name}\n", encoding="utf-8")

        priv = self.dir / "release.key"
        pub = self.dir / "trusted-release.pub"
        sig = offline_dir / "SHA256SUMS.sig"
        subprocess.run(["openssl", "genpkey", "-algorithm", "ED25519", "-out", str(priv)], check=True, capture_output=True)
        subprocess.run(["openssl", "pkey", "-in", str(priv), "-pubout", "-out", str(pub)], check=True, capture_output=True)
        subprocess.run(
            ["openssl", "pkeyutl", "-sign", "-inkey", str(priv), "-rawin", "-in", str(sums), "-out", str(sig)],
            check=True,
            capture_output=True,
        )

        meminfo = self.dir / "meminfo"
        meminfo.write_text("MemTotal: 8388608 kB\n", encoding="utf-8")
        v3_flags = "sse2 ssse3 sse4_1 sse4_2 popcnt cx16 lahf_lm avx avx2 bmi1 bmi2 f16c fma movbe xsave lzcnt"
        cpuinfo = self.dir / "cpuinfo_v3"
        cpuinfo.write_text(f"vendor_id : GenuineIntel\nflags : {v3_flags}\n", encoding="utf-8")
        env = dict(os.environ, BEONUX_MEMINFO_FILE=str(meminfo), BEONUX_CPUINFO_FILE=str(cpuinfo))

        ok = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--offline-dir", str(offline_dir), "--require-signature", "--pubkey", str(pub)],
            capture_output=True, text=True, env=env,
        )
        self.assertEqual(ok.returncode, 0, ok.stderr)
        self.assertIn("Cryptographic signature verified", ok.stderr)

        # Tampered signature MUST be rejected
        sig.write_bytes(b"\x00" * 64)
        bad_sig = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--offline-dir", str(offline_dir), "--require-signature", "--pubkey", str(pub)],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(bad_sig.returncode, 0)
        self.assertIn("signature verification FAILED", bad_sig.stderr)

        # Missing signature with --require-signature MUST be rejected
        sig.unlink()
        missing_sig = subprocess.run(
            ["bash", str(INSTALL_BIN), "--dry-run", "--offline-dir", str(offline_dir), "--require-signature", "--pubkey", str(pub)],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(missing_sig.returncode, 0)
        self.assertIn("signature or public key is missing", missing_sig.stderr)

    def test_the_live_system_lists_the_packages_it_needs(self):
        """Function `test_the_live_system_lists_the_packages_it_needs`."""
        pkgs = {
            line.strip()
            for line in (ROOT / "archiso" / "packages.x86_64").read_text(encoding="utf-8").splitlines()
            if line.strip() and not line.strip().startswith("#")
        }
        for required in ("linux-cachyos", "linux-lts", "linux-t2", "niri", "quickshell", "fuse2", "fuse3", "distrobox", "podman", "tmux", "llama-cpp"):
            self.assertIn(required, pkgs, f"missing package {required}")

    def test_the_live_system_has_its_start_files_and_stays_unchanged(self):
        # Ventoy loopback + UEFI systemd-boot entries + root buildiso.sh/testiso.sh
        """Function `test_the_live_system_has_its_start_files_and_stays_unchanged`."""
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
