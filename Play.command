#!/bin/zsh
set -eu
cd "$(dirname "$0")"
for engine in "/Applications/Godot.app/Contents/MacOS/Godot" "$HOME/Library/Caches/zhonggang-4.8/Godot.app/Contents/MacOS/Godot" "${commands[godot]:-}"; do
	if [[ -x "$engine" && -f "$engine" ]]; then
		"$engine" --headless --import
		exec "$engine" --path .
	fi
done
echo "請先安裝 Godot 4.8 到「應用程式」。"
exit 1
