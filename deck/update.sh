#!/usr/bin/env bash
# Install or update a Steam Deck build.
#
# Default: install the latest published main-branch release.
# PR testing: bash update.sh --pr 17
#
# Needs a fine-grained GitHub token (this repo only, Contents: Read,
# Pull requests: Read, Actions: Read) saved in ~/.config/deck-game/token.
set -euo pipefail

repo="aatrostle/deck-game"
dir="$HOME/Games/deck-game"
token_file="$HOME/.config/deck-game/token"
pr_number=""

usage() {
  echo "Usage: bash update.sh [--pr PULL_REQUEST_NUMBER]"
}

while (($#)); do
  case "$1" in
    --pr)
      [[ $# -ge 2 && "$2" =~ ^[0-9]+$ ]] || { usage >&2; exit 2; }
      pr_number="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done

[ -s "$token_file" ] || { echo "Missing token file: $token_file" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
(umask 077; printf 'Authorization: Bearer %s\n' "$(tr -d '[:space:]' < "$token_file")" > "$tmp/auth")
api="https://api.github.com/repos/$repo"

if [[ -n "$pr_number" ]]; then
  # Resolve the current PR head, then locate a successful build for that
  # exact commit. Never substitute main or a stale build from the branch.
  curl -fsSL -H @"$tmp/auth" "$api/pulls/$pr_number" -o "$tmp/pr.json"
  read -r head_sha head_branch < <(python3 -I - "$tmp/pr.json" <<'PY'
import json, sys
pr = json.load(open(sys.argv[1]))
if pr.get("state") != "open":
    raise SystemExit("Pull request is not open.")
print(pr["head"]["sha"], pr["head"]["ref"])
PY
  )

  curl -fsSL -H @"$tmp/auth" "$api/actions/runs?branch=$(python3 -c 'import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1], safe=""))' "$head_branch")&per_page=50" -o "$tmp/runs.json"
  read -r run_id run_number < <(python3 -I - "$tmp/runs.json" "$head_sha" <<'PY'
import json, sys
runs = json.load(open(sys.argv[1])).get("workflow_runs", [])
matches = [
    r for r in runs
    if r.get("head_sha") == sys.argv[2]
    and r.get("name") == "build"
    and r.get("status") == "completed"
    and r.get("conclusion") == "success"
]
if not matches:
    raise SystemExit("No successful completed build exists for the current PR head. Wait for CI, then retry.")
run = max(matches, key=lambda r: r.get("run_number", 0))
print(run["id"], run["run_number"])
PY
  )

  curl -fsSL -H @"$tmp/auth" "$api/actions/runs/$run_id/artifacts" -o "$tmp/artifacts.json"
  artifact_id="$(python3 -I - "$tmp/artifacts.json" "$run_number" <<'PY'
import json, sys
name = "deck-game-linux-" + sys.argv[2]
for artifact in json.load(open(sys.argv[1])).get("artifacts", []):
    if artifact.get("name") == name and not artifact.get("expired"):
        print(artifact["id"])
        break
else:
    raise SystemExit("The successful PR build has no downloadable Linux artifact.")
PY
  )"

  curl -fsSL -H @"$tmp/auth" -H "Accept: application/vnd.github+json" \
    "$api/actions/artifacts/$artifact_id/zip" -o "$tmp/artifact.zip"
  unzip -p "$tmp/artifact.zip" deck-game-linux.zip > "$tmp/game.zip"
  version="pr-$pr_number-$head_sha"
  echo "Installing PR #$pr_number build $run_number ($head_sha)"
else
  curl -fsSL -H @"$tmp/auth" "$api/releases/latest" -o "$tmp/release.json"
  read -r version asset_url < <(python3 -I - "$tmp/release.json" <<'PY'
import json, sys
release = json.load(open(sys.argv[1]))
asset = next(a for a in release["assets"] if a["name"] == "deck-game-linux.zip")
print(release["tag_name"], asset["url"])
PY
  )
  curl -fsSL -H @"$tmp/auth" -H "Accept: application/octet-stream" "$asset_url" -o "$tmp/game.zip"
  echo "Installing published release $version"
fi

if [ -f "$dir/version" ] && [ "$(cat "$dir/version")" = "$version" ]; then
  echo "Already up to date ($version)"
  exit 0
fi

mkdir -p "$dir"
unzip -oq "$tmp/game.zip" -d "$dir"
test -s "$dir/deck-game.x86_64"
chmod +x "$dir/deck-game.x86_64"
echo "$version" > "$dir/version"
echo "Installed $version in $dir"
