#!/usr/bin/env bash
# Prints a Markdown report of upstream commits newer than the `reviewed`
# commit of each entry in the given upstream.json. Prints NOTHING_NEW when
# every upstream is still at its reviewed commit. Uses plain git over HTTPS,
# so it needs no token.
set -euo pipefail

config=$(realpath "${1:-.github/upstream.json}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

total=0
body=''
count=$(jq '.upstreams | length' "$config")
for ((i = 0; i < count; i++)); do
  name=$(jq -r ".upstreams[$i].name" "$config")
  repo=$(jq -r ".upstreams[$i].repo" "$config")
  branch=$(jq -r ".upstreams[$i].branch" "$config")
  reviewed=$(jq -r ".upstreams[$i].reviewed" "$config")
  note=$(jq -r ".upstreams[$i].note // empty" "$config")
  url="https://github.com/$repo"
  dir="$work/$i"

  git init -q --bare "$dir"
  git -C "$dir" fetch -q --filter=blob:none "$url" "refs/heads/$branch:refs/heads/$branch"
  tip=$(git -C "$dir" rev-parse "refs/heads/$branch")
  header=$'\n'"### $name ([$repo@$branch]($url/tree/$branch))"$'\n\n'

  if ! full=$(git -C "$dir" rev-parse -q --verify "$reviewed^{commit}" 2> /dev/null); then
    # A rewritten history drops the reviewed commit from the branch; GitHub
    # still serves it by id for a while, which lets us show the new history.
    git -C "$dir" fetch -q --filter=blob:none "$url" "$reviewed" 2> /dev/null || true
    full=$(git -C "$dir" rev-parse -q --verify "$reviewed^{commit}" 2> /dev/null || true)
  fi
  if [ -z "$full" ]; then
    body+="$header**Reviewed commit \`$reviewed\` is gone upstream** (history rewritten). Pick a new \`reviewed\` commit by hand."$'\n'
    total=$((total + 1))
    continue
  fi
  [ "$full" = "$tip" ] && continue

  body+="$header"
  if git -C "$dir" merge-base --is-ancestor "$full" "$tip"; then
    range="$full..$tip"
    body+="[Compare]($url/compare/${full:0:12}...$branch)"$'\n\n'
  else
    range="$full..$tip"
    body+="**History rewritten upstream:** \`$branch\` no longer contains \`${reviewed}\`. The list below is everything on \`$branch\` that the reviewed commit does not have; review it by hand."$'\n\n'
  fi
  [ -n "$note" ] && body+="> $note"$'\n\n'
  ahead=$(git -C "$dir" rev-list --count "$range")
  total=$((total + ahead))
  body+="$ahead new commits (newest 60 shown):"$'\n\n'
  body+=$(git -C "$dir" log -n 60 --format="- [\`%h\`]($url/commit/%H) %cs %s" "$range")
  body+=$'\n'
done

if [ "$total" = 0 ]; then
  echo NOTHING_NEW
  exit 0
fi

echo "Upstream commits newer than the last reviewed ones in \`.github/upstream.json\` (checked $(date -u +%Y-%m-%d))."
echo
echo "Port or skip them in a sync PR into \`beta\`, then bump \`reviewed\`. This issue closes itself once nothing is new."
printf '%s\n' "$body"
