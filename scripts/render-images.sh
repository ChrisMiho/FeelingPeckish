#!/usr/bin/env bash
# Redraw the CurseForge page images (docs/curseforge/images/*.png) from their
# HTML sources in docs/curseforge/images/src/. Needs Chrome or Edge.
#
# Usage (Git Bash):  scripts/render-images.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
img="$root/docs/curseforge/images"

browser=""
for candidate in \
	"/c/Program Files/Google/Chrome/Application/chrome.exe" \
	"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" \
	"$(command -v google-chrome || true)" \
	"$(command -v chromium || true)"; do
	if [ -n "$candidate" ] && [ -x "$candidate" ]; then
		browser="$candidate"
		break
	fi
done
[ -n "$browser" ] || { echo "Chrome or Edge not found" >&2; exit 1; }

# name width height
render() {
	local src out
	src="$img/src/$1.html"
	out="$img/$1.png"
	if command -v cygpath > /dev/null 2>&1; then
		src="$(cygpath -m "$src")"
		out="$(cygpath -w "$out")"
	fi
	"$browser" --headless --disable-gpu --hide-scrollbars \
		--window-size="$2,$3" --screenshot="$out" "file:///$src" > /dev/null 2>&1
	echo "Drew $1.png ($2x$3)"
}

render logo 512 512
render banner 1200 400
render chat-falloff 960 420
render chat-combat 960 420
render settings 960 540
