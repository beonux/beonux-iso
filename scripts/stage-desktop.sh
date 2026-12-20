#!/usr/bin/env bash
# Stage a complete desktop into a fresh archiso tree without requiring root.
set -euo pipefail
source_root=${1:?expected sibling checkout directory}
dest=${2:?expected airootfs directory}/usr/share
settings=beonux-settings/usr/share/beonux
shell=beonux-shell/build/shell
icons=beonux-icons/themes

for file in beonux-settings/usr/{bin/beonux-assist,bin/beonux-search,lib/systemd/user/beonux-ai.service} \
            "$settings"/{niri/config.kdl,dms/settings.json,kitty/kitty.conf} \
            "$shell"/{DMSShell.qml,Common/Beonux.js,DCommon/Widgets/Symbols.js} \
            "$icons"/{beonux,beonux-dark}/index.theme; do
    if [[ ! -s "$source_root/$file" ]]; then
        printf 'Missing %s. Follow docs/LIVE-ISO.md before building.\n' "$file" >&2
        exit 1
    fi
done

mkdir -p "$dest/beonux/shell" "$dest/icons"
cp -a "$source_root/$settings/." "$dest/beonux/"
cp -a "$source_root/$shell/." "$dest/beonux/shell/"
cp -a "$source_root/$icons/"{beonux,beonux-dark} "$dest/icons/"

# The live AI setup desktop entry calls these tools from the user's session.
install -Dm755 "$source_root/beonux-settings/usr/bin/beonux-assist" "$dest/../bin/beonux-assist"
install -Dm755 "$source_root/beonux-settings/usr/bin/beonux-search" "$dest/../bin/beonux-search"
install -Dm644 "$source_root/beonux-settings/usr/lib/systemd/user/beonux-ai.service" \
    "$dest/../lib/systemd/user/beonux-ai.service"
plugin="$source_root/beonux-shell/shell/PLUGINS/BeonuxAI"
if [[ -f "$plugin/plugin.json" ]]; then
    mkdir -p "$dest/beonux/shell/PLUGINS"
    cp -a "$plugin" "$dest/beonux/shell/PLUGINS/"
fi
