#!/usr/bin/env bash
# Install or update the latest Linux build on a Steam Deck.
# Needs a fine-grained GitHub token (this repo only, Contents: read-only)
# saved in ~/.config/deck-game/token.
set -euo pipefail

repo="aatrostle/deck-game"
dir="$HOME/Games/deck-game"
token_file="$HOME/.config/deck-game/token"

[ -s "$token_file" ] || { echo "Missing token file: $token_file" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
(umask 077; printf 'Authorization: Bearer %s\n' "$(tr -d '[:space:]' < "$token_file")" > "$tmp/auth")

curl -fsSL -H @"$tmp/auth" "https://api.github.com/repos/$repo/releases/latest" -o "$tmp/release.json"
read -r tag url < <(python3 -I - "$tmp/release.json" <<'PY'
import json, sys
release = json.load(open(sys.argv[1]))
asset = next(a for a in release["assets"] if a["name"] == "deck-game-linux.zip")
print(release["tag_name"], asset["url"])
PY
)

if [ -f "$dir/version" ] && [ "$(cat "$dir/version")" = "$tag" ]; then
  echo "Already up to date ($tag)"
  exit 0
fi

curl -fsSL -H @"$tmp/auth" -H "Accept: application/octet-stream" "$url" -o "$tmp/game.zip"
mkdir -p "$dir"
unzip -oq "$tmp/game.zip" -d "$dir"
chmod +x "$dir/deck-game.x86_64"
echo "$tag" > "$dir/version"
echo "Installed $tag in $dir"
