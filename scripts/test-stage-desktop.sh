#!/usr/bin/env bash
# Exercise missing and complete sibling inputs without root or archiso.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
src="$tmp/repos"
out="$tmp/live"
settings=beonux-settings/usr
for file in "$settings"/share/beonux/{niri/config.kdl,dms/settings.json,kitty/kitty.conf} \
            "$settings"/{bin/beonux-assist,bin/beonux-search,lib/systemd/user/beonux-ai.service} \
            beonux-shell/build/shell/{DMSShell.qml,Common/Beonux.js} \
            beonux-shell/shell/PLUGINS/BeonuxAI/plugin.json \
            beonux-icons/themes/{beonux,beonux-dark}/index.theme; do
    mkdir -p "$src/${file%/*}"
    echo "$file" > "$src/$file"
done
if bash scripts/stage-desktop.sh "$src" "$out" 2>"$tmp/error"; then
    echo "Staging accepted a missing icon map" >&2
    exit 1
fi
grep -q 'Symbols.js' "$tmp/error"
test ! -e "$out"
widgets="$src/beonux-shell/build/shell/DCommon/Widgets"
mkdir -p "$widgets"
echo symbols > "$widgets/Symbols.js"
bash scripts/stage-desktop.sh "$src" "$out"
test -x "$out/usr/bin/beonux-assist"
test -x "$out/usr/bin/beonux-search"
test -s "$out/usr/lib/systemd/user/beonux-ai.service"
test -s "$out/usr/share/beonux/shell/PLUGINS/BeonuxAI/plugin.json"
test -s "$out/usr/share/beonux/niri/config.kdl"
for theme in beonux beonux-dark; do
    test -s "$out/usr/share/icons/$theme/index.theme"
done
cmp "$widgets/Symbols.js" "$out/usr/share/beonux/shell/DCommon/Widgets/Symbols.js"
