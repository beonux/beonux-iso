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

# Prefer prebuilt beonux-shell/build/shell, fall back to synced shell in beonux-src
if [[ -s "$source_root/beonux-shell/build/shell/DMSShell.qml" ]]; then
    shell=beonux-shell/build/shell
elif [[ -s "$source_root/beonux-src/mkosi.extra/usr/share/beonux/shell/DMSShell.qml" ]]; then
    shell=beonux-src/mkosi.extra/usr/share/beonux/shell
else
    printf 'Missing built beonux-shell (expected beonux-shell/build/shell or beonux-src synced shell).\n' >&2
    exit 1
fi

for file in beonux-settings/usr/{bin/beonux-assist,bin/beonux-search,lib/systemd/user/beonux-ai.service} \
            "$settings"/{niri/config.kdl,dms/settings.json,kitty/kitty.conf} \
            "$shell"/{DMSShell.qml,Common/Beonux.js,DCommon/Widgets/Symbols.js} \
            "$icons"/{beonux,beonux-dark}/index.theme; do
    if [[ ! -s "$source_root/$file" ]]; then
        printf 'Missing %s. Follow docs/LIVE-ISO.md before building.\n' "$file" >&2
        exit 1
    fi
done

mkdir -p "$airootfs/usr/bin" "$airootfs/usr/lib/systemd/user"
mkdir -p "$dest/beonux/shell" "$dest/icons" "$airootfs/etc/zsh" "$airootfs/etc/profile.d" "$airootfs/etc/ssh/ssh_config.d"
cp -a "$source_root/$settings/." "$dest/beonux/"
cp -a "$source_root/$shell/." "$dest/beonux/shell/"
cp -a "$source_root/$icons/"{beonux,beonux-dark} "$dest/icons/"

# Stage offline AI assistant, SQLite FTS5 shared search, and loopback llama.cpp user unit
install -m755 "$source_root/beonux-settings/usr/bin/beonux-assist" "$airootfs/usr/bin/beonux-assist"
install -m755 "$source_root/beonux-settings/usr/bin/beonux-search" "$airootfs/usr/bin/beonux-search"
install -m644 "$source_root/beonux-settings/usr/lib/systemd/user/beonux-ai.service" \
    "$airootfs/usr/lib/systemd/user/beonux-ai.service"

# Stage Shift+Tab Zsh assistant, AI env defaults, and PQC SSH policy if present
for rel in etc/zsh/beonux-shift-tab.zsh etc/zsh/zshrc etc/profile.d/95-beonux-ai-env.sh etc/ssh/ssh_config.d/10-beonux-pqc.conf; do
    if [[ -f "$source_root/beonux-settings/$rel" ]]; then
        install -m644 "$source_root/beonux-settings/$rel" "$airootfs/$rel"
    fi
done

# Stage Super+Space BeonuxAI Spotlight plugin
plugin="$source_root/beonux-shell/shell/PLUGINS/BeonuxAI"
if [[ -f "$plugin/plugin.json" ]]; then
    mkdir -p "$dest/beonux/shell/PLUGINS"
    cp -a "$plugin" "$dest/beonux/shell/PLUGINS/"
fi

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

# Stage signed offline tier image, SHA256SUMS, signature, and trust anchor when provided
if [[ -n "$offline_images_dir" ]]; then
    if [[ ! -f "$offline_images_dir/SHA256SUMS" ]]; then
        printf 'Offline images directory %s is missing SHA256SUMS.\n' "$offline_images_dir" >&2
        exit 1
    fi
    if [[ "${BEONUX_ALLOW_UNSIGNED_STAGE:-0}" != "1" ]]; then
        has_sig=0
        for sig in SHA256SUMS.sig SHA256SUMS.minisig SHA256SUMS.asc; do
            [[ -f "$offline_images_dir/$sig" ]] && has_sig=1
        done
        if [[ "$has_sig" -ne 1 || ! -f "$offline_images_dir/beonux-release.pub" ]]; then
            printf 'Offline images directory %s must include a release signature (SHA256SUMS.sig/.minisig/.asc) and beonux-release.pub.\n' "$offline_images_dir" >&2
            exit 1
        fi
    fi
    mkdir -p "$dest/beonux/offline-images"
    cp -a "$offline_images_dir/." "$dest/beonux/offline-images/"
    if [[ -f "$offline_images_dir/beonux-release.pub" ]]; then
        mkdir -p "$dest/beonux/keys"
        install -m644 "$offline_images_dir/beonux-release.pub" "$dest/beonux/keys/beonux-release.pub"
    fi
fi
