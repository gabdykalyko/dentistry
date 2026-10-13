#!/usr/bin/env bash
# After Claude edits a Ruby file, apply RuboCop's safe autocorrections (-a, never
# -A: unsafe ones change behaviour, e.g. delete a `puts`). Anything RuboCop
# cannot fix goes back to Claude on stderr with exit 2, so it is fixed in the
# same turn instead of failing bin/ci later. Other files pass straight through.
set -uo pipefail

file=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input", {}).get("file_path", ""))')
case "$file" in
  *.rb|*.rake|*Gemfile) ;;
  *) exit 0 ;;
esac
[ -f "$file" ] || exit 0

cd "$CLAUDE_PROJECT_DIR" || exit 0
if ! output=$(bundle exec rubocop -a --force-exclusion --format simple "$file" 2>&1); then
  echo "$output" | grep -v '^$' >&2
  exit 2
fi
exit 0
