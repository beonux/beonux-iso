#!/usr/bin/env bash
# Stage a complete Beonux live desktop, AI tools, Shift+Tab Zsh, and PQC SSH into airootfs without root.
set -euo pipefail

source_root=${1:?expected sibling checkout directory}
airootfs=${2:?expected airootfs directory}
offline_images_dir=${3:-${BEONUX_OFFLINE_IMAGES_DIR:-}}
iso_repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="$airootfs/usr/share"
settings=beonux-settings/usr/share/beonux
icons=beonux-icons/themes

# Prefer prebuilt beonux-shell/build/shell, fall back to synced shell in beonux-core
if [[ -s "$source_root/beonux-shell/build/shell/DMSShell.qml" ]]; then
    shell=beonux-shell/build/shell
elif [[ -s "$source_root/beonux-core/mkosi.extra/usr/share/beonux/shell/DMSShell.qml" ]]; then
    shell=beonux-core/mkosi.extra/usr/share/beonux/shell
else
    printf 'Missing built beonux-shell (expected beonux-shell/build/shell or beonux-core synced shell).\n' >&2
    exit 1
fi

for file in beonux-settings/usr/bin/beonux-search \
            beonux-ai/usr/{bin/beonux-assist,lib/systemd/user/beonux-ai.service,share/applications/beonux-ai-setup.desktop} \
            beonux-ai/etc/profile.d/95-beonux-ai-env.sh beonux-ai/shell/PLUGINS/BeonuxAI/plugin.json \
            "$settings"/{niri/config.kdl,dms/settings.json,kitty/kitty.conf,yazi/theme.toml} \
            "$shell"/{DMSShell.qml,Common/Beonux.js,DCommon/Widgets/Symbols.js} \
            beonux-fonts/fonts/{SHA256SUMS,beonux-sans/OFL.txt,beonux-sans-mono/OFL.txt,beonux-sans-languages/OFL.txt} \
            "$icons"/{beonux,beonux-dark}/index.theme; do
    if [[ ! -s "$source_root/$file" ]]; then
        printf 'Missing %s. Follow docs/LIVE-ISO.md before building.\n' "$file" >&2
        exit 1
    fi
done

sums=$(command -v sha256sum || echo "shasum -a 256")
(cd "$source_root/beonux-fonts/fonts" && $sums --quiet -c SHA256SUMS) || { echo "The Beonux fonts do not match their recorded sums." >&2; exit 1; }

mkdir -p "$airootfs/usr/bin" "$airootfs/usr/lib/systemd/user"
mkdir -p "$dest/beonux/shell" "$dest/icons" "$airootfs/etc/zsh" "$airootfs/etc/profile.d" "$airootfs/etc/ssh/ssh_config.d"
cp -a "$source_root/$settings/." "$dest/beonux/"
cp -a "$source_root/$shell/." "$dest/beonux/shell/"
cp -a "$source_root/$icons/"{beonux,beonux-dark} "$dest/icons/"

# Stage the shared search from beonux-settings and the offline assistant from beonux-ai
install -m755 "$source_root/beonux-settings/usr/bin/beonux-search" "$airootfs/usr/bin/beonux-search"
ai="$source_root/beonux-ai"
mkdir -p "$dest/applications" "$dest/beonux/shell/PLUGINS"
install -m755 "$ai/usr/bin/beonux-assist" "$airootfs/usr/bin/beonux-assist"
install -m644 "$ai/usr/lib/systemd/user/beonux-ai.service" "$airootfs/usr/lib/systemd/user/beonux-ai.service"
install -m644 "$ai/usr/share/applications/beonux-ai-setup.desktop" "$dest/applications/beonux-ai-setup.desktop"
install -m644 "$ai/etc/profile.d/95-beonux-ai-env.sh" "$airootfs/etc/profile.d/95-beonux-ai-env.sh"
cp -a "$ai/shell/PLUGINS/BeonuxAI" "$dest/beonux/shell/PLUGINS/"

# GTK, Qt and the shell share one set of fonts in both live and installed sessions.
for family in beonux-sans beonux-sans-mono beonux-sans-languages; do
    install -d "$dest/fonts/$family" "$dest/licenses/$family"
    install -m644 "$source_root/beonux-fonts/fonts/$family/"*.ttf "$dest/fonts/$family/"
    install -m644 "$source_root/beonux-fonts/fonts/$family/OFL.txt" "$dest/licenses/$family/OFL.txt"
done
install -d "$airootfs/etc/fonts/conf.d"
install -m644 "$source_root/beonux-settings/etc/fonts/conf.d/60-beonux.conf" "$airootfs/etc/fonts/conf.d/60-beonux.conf"

# Stage Shift+Tab Zsh suggestions and PQC SSH policy if present
for rel in etc/zsh/beonux-shift-tab.zsh etc/zsh/zshrc etc/ssh/ssh_config.d/10-beonux-pqc.conf; do
    if [[ -f "$source_root/beonux-settings/$rel" ]]; then
        install -m644 "$source_root/beonux-settings/$rel" "$airootfs/$rel"
    fi
done

# Stage live installer, local hardware check ("Try it on this Mac/PC"), and desktop entries
mkdir -p "$airootfs/usr/local/bin" "$dest/applications"
if [[ -f "$iso_repo_dir/bin/beonux-install" ]]; then
    install -m755 "$iso_repo_dir/bin/beonux-install" "$airootfs/usr/local/bin/beonux-install"
fi
if [[ -f "$iso_repo_dir/bin/beonux-hwcheck" ]]; then
    install -m755 "$iso_repo_dir/bin/beonux-hwcheck" "$airootfs/usr/local/bin/beonux-hwcheck"
fi
cat > "$dest/applications/beonux-hwcheck.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Beonux Hardware Check
Comment=Try it on this Mac or PC (local-only hardware check)
Exec=kitty -e /usr/local/bin/beonux-hwcheck
Icon=computer
Terminal=false
Categories=System;Utility;
EOF
cat > "$dest/applications/beonux-install.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Install Beonux OS
Comment=Install the verified Beonux system offline or online
Exec=kitty -e /usr/local/bin/beonux-install
Icon=system-software-install
Terminal=false
Categories=System;
EOF

# The builder supplies the trusted public key independently of the release bundle.
if [[ -n "$offline_images_dir" ]]; then
    trusted_key=${4:-${BEONUX_RELEASE_PUBKEY:-}}
    [[ -s "$trusted_key" ]] || { echo "Supply the trusted release public key." >&2; exit 1; }
    bundle="$dest/beonux/offline-images"
    mkdir -p "$bundle" "$dest/beonux/keys"
    install -m644 "$trusted_key" "$dest/beonux/keys/beonux-release.pub"
    install -m644 "$offline_images_dir/SHA256SUMS" "$bundle/SHA256SUMS"
    for sig in SHA256SUMS.sig SHA256SUMS.minisig SHA256SUMS.asc; do
        if [[ -f "$offline_images_dir/$sig" ]]; then
            install -m644 "$offline_images_dir/$sig" "$bundle/$sig"
        fi
    done
    profile=${5:-beonux-v3}
    case "$profile" in beonux-v3|beonux-znver4) ;; *) echo "Unsupported ISO tier: $profile" >&2; exit 1 ;; esac
    image=$(bash "$iso_repo_dir/bin/beonux-install" --verify-image --require-signature \
        --offline-dir "$offline_images_dir" --pubkey "$trusted_key" --profile "$profile")
    install -m644 "$offline_images_dir/$image" "$bundle/$image"
    # Validate copied bytes as well as the source before ISO generation.
    bash "$iso_repo_dir/bin/beonux-install" --verify-image --require-signature \
        --offline-dir "$bundle" --pubkey "$dest/beonux/keys/beonux-release.pub" --profile "$profile" >/dev/null
    printf '%s\n' "$profile" > "$bundle/profile"
fi
