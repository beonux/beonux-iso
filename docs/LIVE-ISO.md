# Try the desktop before you install

The v0.0.1 branch contains a build recipe. Start in a disposable UEFI virtual machine with no physical disks attached. A 60-second start is the test target. Actual times depend on the USB device and computer.

## Build the live image

Use a disposable x86-64 Arch Linux builder with archiso, mkinitcpio-archiso, squashfs-tools, xorriso, GRUB, Git, Make and Python 3. Review the six checkouts before running a privileged build. From an empty directory, run

```sh
for repo in beonux-iso beonux-settings beonux-ai beonux-shell beonux-fonts; do
    git clone --branch feat/v0.0.1 --recurse-submodules "https://github.com/beonux/$repo.git"
done
git clone https://github.com/beonux/beonux-icons.git
make -C beonux-shell beonux-shell
cd beonux-iso
make check
bash scripts/stage-desktop.sh .. "$(mktemp -d)"
make iso-preview
```

Record the six revisions. The staging step checks the shell overlay, both icon themes, the settings and every font. The builder writes an ISO and checksum under `out/`. Check the digest against a trusted source before use. A checksum distributed beside the file detects accidental corruption. It cannot establish who published it.

## Trusted Apple T2 packages

The ISO includes the T2 kernel. Its packages must carry signatures trusted by the builder’s pacman keyring. An unsigned mirror stops the build. For a project-operated signed mirror, pass `-m /path/to/t2-mirrorlist` to `scripts/buildiso.sh`. The file accepts HTTPS `Server =` lines. Verify the package signer independently before enrolling its public key on the builder.

## Build offline release media

Use an authenticated Core bundle for the selected tier. Obtain the release public key independently from the release signer. On the Arch builder, run:

```sh
make iso IMAGES=/path/to/core-bundle PUBLIC_KEY=/path/to/trusted-release.pub TIER=beonux-v3
```

For the AMD image, select `TIER=beonux-znver4`. Each USB carries its own tier. The builder checks the manifest signature and the copied disk image before running archiso. A production build requires the bundle and key. The preview target above builds network-install media. Boot the final ISO without networking, check the build ID after installation and record its digest before promotion.

## Take a look around

Boot the ISO. Close the installer terminal to explore. Try the launcher, open Kitty with **Super + Return** and Yazi with **Super + E**. Move between columns with **Super + H** and **Super + L**. Check Wi-Fi, sound, keyboard and display scaling before considering installation.

The optional AI setup downloads a model and requests a local server. Skip it to test the base desktop and measure default sockets. Changes made during a live session may be lost at shutdown.

## Installing erases the whole destination drive

Back up your files and disconnect drives you want to keep. The live environment and the installed image are separate. The installer needs a network connection and a published matching image and checksum. Check the model, serial and size with `lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN`. Run `beonux-install` only on a disposable target during this preview. Stop if you cannot identify the drive.

The suggested CPU profile is a hint. Check all required CPU features. Use x86-64-v3 on compatible Intel or AMD hardware and znver4 for supported AMD Zen 4 or 5 systems. Test Intel Mac peripherals separately. Apple silicon is outside this build.

Typing **YES** authorises replacement of the entire disk, including other operating systems. After flashing, remove the USB drive and reboot. Verify storage, encryption and boot recovery independently before entrusting personal files to the installation.
