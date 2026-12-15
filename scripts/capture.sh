#!/usr/bin/env bash
# Pull the live versions of every tracked file back into the repo, so a change
# made on a machine (by hand or through Omarchy's menus) can be committed.
#
#   scripts/capture.sh       copy $HOME -> home/, then show `git diff --stat`
#
# Review the diff before committing: machine-specific lines (monitor names,
# hardware workarounds) don't belong in the repo. See README "What's left out".

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

while IFS= read -r -d '' tracked; do
  rel=${tracked#"$REPO/home/"}
  live="$HOME/$rel"
  if [[ -f $live ]]; then
    cmp -s "$live" "$tracked" || cp -p "$live" "$tracked"
  else
    echo "not on this machine: ~/$rel"
  fi
done < <(find "$REPO/home" -type f -print0)

# Keep the volatile omamail chat-reset timestamp out of the repo.
shell="$REPO/home/.config/omarchy/shell.json"
if command -v jq >/dev/null 2>&1 && [[ -f $shell ]]; then
  tmp=$(mktemp)
  jq --indent 2 'del(.bar.layout.right[]? | select(.id=="omamail") | .aiChatResetAt)' "$shell" >"$tmp" && mv "$tmp" "$shell"
fi

git -C "$REPO" diff --stat
