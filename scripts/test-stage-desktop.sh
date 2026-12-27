#!/usr/bin/env bash
# Exercise missing and complete sibling inputs without root or archiso.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
src="$tmp/repos"
out="$tmp/live"
settings=beonux-settings/usr
for file in "$settings"/share/beonux/{niri/config.kdl,dms/settings.json,kitty/kitty.conf,yazi/theme.toml} \
            "$settings"/bin/beonux-search \
            beonux-ai/usr/{bin/beonux-assist,lib/systemd/user/beonux-ai.service,share/applications/beonux-ai-setup.desktop} \
            beonux-ai/etc/profile.d/95-beonux-ai-env.sh \
            beonux-fonts/fonts/{beonux-sans,beonux-sans-mono,beonux-sans-languages}/{sample.ttf,OFL.txt} \
            beonux-settings/etc/fonts/conf.d/60-beonux.conf \
            beonux-shell/build/shell/{DMSShell.qml,Common/Beonux.js} \
            beonux-ai/shell/PLUGINS/BeonuxAI/plugin.json \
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
sums=$(command -v sha256sum || echo "shasum -a 256")
(cd "$src/beonux-fonts/fonts" && $sums */* > SHA256SUMS && echo changed > beonux-sans/sample.ttf)
if bash scripts/stage-desktop.sh "$src" "$out" 2>"$tmp/error"; then
    echo "Staging accepted a changed font" >&2
    exit 1
fi
grep -q 'do not match' "$tmp/error"
test ! -e "$out"
(cd "$src/beonux-fonts/fonts" && $sums */*.* > SHA256SUMS)
bash scripts/stage-desktop.sh "$src" "$out"
test -x "$out/usr/bin/beonux-assist"
test -x "$out/usr/bin/beonux-search"
test -s "$out/usr/lib/systemd/user/beonux-ai.service"
test -s "$out/usr/share/beonux/shell/PLUGINS/BeonuxAI/plugin.json"
test -s "$out/usr/share/applications/beonux-ai-setup.desktop"
test -s "$out/etc/profile.d/95-beonux-ai-env.sh"
test -s "$out/usr/share/beonux/niri/config.kdl"
for theme in beonux beonux-dark; do
    test -s "$out/usr/share/icons/$theme/index.theme"
done
cmp "$widgets/Symbols.js" "$out/usr/share/beonux/shell/DCommon/Widgets/Symbols.js"
for family in beonux-sans beonux-sans-mono beonux-sans-languages; do
    cmp "$src/beonux-fonts/fonts/$family/sample.ttf" "$out/usr/share/fonts/$family/sample.ttf"
    test -s "$out/usr/share/licenses/$family/OFL.txt"
done
