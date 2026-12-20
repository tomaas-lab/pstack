#!/usr/bin/env bash
# Links the pstack skills from harness/pstack/t3/skills and harness/pstack/t3/docs next to them
# into the folders T3 Code's sessions read: ~/.claude (Claude Code), ~/.agents (Codex) and
# ~/.gemini/config (Antigravity, which does not read ~/.agents/skills), or a project's .claude
# and .agents (Antigravity reads a project's .agents/skills).
# An entry that already has a skill's name or docs is kept and reported, unless it is this checkout's own link.
set -euo pipefail

usage() {
  printf 'usage: t3-local/install.sh [--project <dir>] [--dry-run]\n' >&2
  exit 64
}

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SOURCE="$ROOT/harness/pstack/t3/skills"
DOCS="$ROOT/harness/pstack/t3/docs"
base="$HOME"
project=0
dry_run=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --project)
      [[ $# -ge 2 && -n "$2" ]] || usage
      [[ -d "$2" ]] || { printf 'no project folder at %s\n' "$2" >&2; exit 66; }
      base="$(cd "$2" && pwd -P)"
      project=1
      shift 2
      ;;
    --dry-run) dry_run=1; shift ;;
    *) usage ;;
  esac
done

if [[ ! -f "$SOURCE/poteto-mode/SKILL.md" || ! -f "$DOCS/harness/t3.md" ]]; then
  printf 'no generated tree at %s: run node scripts/generate-pstack-t3-tree.mjs --overlay t3-local\n' "$SOURCE" >&2
  exit 66
fi

run() {
  if [[ "$dry_run" -eq 1 ]]; then
    printf 'would run:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

status=0
targets=("$base/.claude/skills" "$base/.agents/skills")
[[ "$project" -eq 0 ]] && targets+=("$base/.gemini/config/skills")
for target in "${targets[@]}"; do
  linked=0
  current=0
  kept=0
  [[ -d "$target" ]] || run mkdir -p "$target"
  for skill in "$SOURCE"/*/; do
    skill="${skill%/}"
    name="$(basename "$skill")"
    entry="$target/$name"
    if [[ -L "$entry" ]]; then
      if [[ "$(readlink "$entry")" == "$skill" ]]; then
        current=$((current + 1))
        continue
      fi
      printf 'keep %s (%s is a link to %s)\n' "$name" "$entry" "$(readlink "$entry")"
      kept=$((kept + 1))
      continue
    fi
    if [[ -e "$entry" ]]; then
      printf 'keep %s (%s exists and is not a link)\n' "$name" "$entry"
      kept=$((kept + 1))
      continue
    fi
    run ln -s "$skill" "$entry" || status=1
    linked=$((linked + 1))
  done
  verb="linked"
  [[ "$dry_run" -eq 1 ]] && verb="would link"
  docs_entry="$(dirname "$target")/docs"
  if [[ -L "$docs_entry" ]]; then
    if [[ "$(readlink "$docs_entry")" == "$DOCS" ]]; then
      docs_state="already linked"
    else
      printf 'keep docs (%s is a link to %s)\n' "$docs_entry" "$(readlink "$docs_entry")"
      docs_state="kept"
    fi
  elif [[ -e "$docs_entry" ]]; then
    printf 'keep docs (%s exists and is not a link)\n' "$docs_entry"
    docs_state="kept"
  elif run ln -s "$DOCS" "$docs_entry"; then
    docs_state="$verb"
  else
    status=1
    docs_state="failed"
  fi
  printf '%s %d skills into %s (%d already linked, %d kept), docs %s\n' "$verb" "$linked" "$target" "$current" "$kept" "$docs_state"
done
exit "$status"
