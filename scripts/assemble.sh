#!/usr/bin/env bash
# Usage: assemble.sh <upstream-tag> <patches-file> <report-file>
# Run inside a clone with remotes "upstream" and "origin" fetched.
# Checks out the tag, cherry-picks each patch branch, then drops upstream
# workflows. Exits 1 on conflict, leaving details in the report file.
set -euo pipefail

tag="$1"
patches="$2"
report="$3"

git checkout -q --detach "refs/tags/$tag"
: > "$report"

while read -r branch; do
  [ -z "$branch" ] && continue
  base="$(git merge-base upstream/main "origin/$branch")"
  mapfile -t commits < <(git rev-list --reverse --no-merges "$base..origin/$branch")
  before="$(git rev-parse HEAD)"
  for c in "${commits[@]}"; do
    if ! git cherry-pick --empty=drop -x "$c" >/dev/null 2>&1; then
      {
        echo "### Conflict applying \`$branch\`"
        echo
        echo "Commit: \`$(git log -1 --format='%h %s' "$c")\`"
        echo
        echo "Conflicting files:"
        echo
        git diff --name-only --diff-filter=U | sed 's/^/- `/; s/$/`/'
      } >> "$report"
      git cherry-pick --abort || true
      exit 1
    fi
  done
  applied="$(git rev-list --count "$before..HEAD")"
  if [ "$applied" -eq 0 ]; then
    echo "- \`$branch\`: already in $tag, dropped. Remove it from patches.txt." >> "$report"
  else
    echo "- \`$branch\` @ \`$(git rev-parse --short "origin/$branch")\`: $applied commit(s)" >> "$report"
  fi
done < <(grep -v '^\s*#' "$patches")

if [ -d .github/workflows ]; then
  git rm -rq .github/workflows
  git -c user.name=fork-ci -c user.email=fork-ci@users.noreply.github.com \
    commit -qm "fork: remove upstream workflows from build commit"
fi
