#!/usr/bin/env bash
set -euo pipefail

BRAIN_DIR="$HOME/brain"
MODEL="${BRAIN_MODEL:-mistral}"

if [[ $# -eq 0 ]]; then
  echo "Usage: ask \"<question>\" [extra-file1] [extra-file2] ..."
  echo ""
  echo "Auto-loaded context: last 3 daily files, all storms/useful, last 3 weekly recaps."
  echo "Pass extra files as additional arguments to include them too."
  exit 1
fi

QUESTION="$1"
shift

FILE_CONTEXT=""
FILE_COUNT=0

add_file() {
  local f="$1"
  [[ -f "$f" ]] || return 0
  local label="${f#$BRAIN_DIR/}"
  FILE_CONTEXT+="
--- $label ---
$(cat "$f")
"
  FILE_COUNT=$((FILE_COUNT + 1))
}

add_dir_recursive() {
  local dir="$1"
  [[ -d "$dir" ]] || return 0
  while IFS= read -r f; do
    add_file "$f"
  done < <(find "$dir" -name "*.md" -type f | sort)
}

# Last 3 daily files
while IFS= read -r f; do
  add_file "$f"
done < <(ls -1 "$BRAIN_DIR/01-daily/"*.md 2>/dev/null | sort -r | head -3 || true)

# All of storms, useful, archive
add_dir_recursive "$BRAIN_DIR/02-storms"
add_dir_recursive "$BRAIN_DIR/03-useful"

# Last 3 weekly recaps
while IFS= read -r f; do
  add_file "$f"
done < <(ls -1 "$BRAIN_DIR/05-weekly/"*.md 2>/dev/null | sort -r | head -3 || true)

# Any extra files passed explicitly
for f in "$@"; do
  if [[ -f "$f" ]]; then
    add_file "$f"
  else
    echo "→ Warning: file not found: $f" >&2
  fi
done

echo "→ $FILE_COUNT file(s) loaded. Asking $MODEL..."
echo ""

PROMPT="You are a knowledgeable assistant with full context of my personal knowledge base (~/brain).

I'm a tech lead and software engineer. My brain folder contains:
- 01-daily/YYYY-MM-DD.md — daily tasks (must/should/could) and log
- 02-storms/ — brainstorming notes and project explorations
- 03-useful/ — bookmarks, snippets, references
- 05-weekly/ — weekly reviews generated from daily files

Below is my full context ($FILE_COUNT files):

---
$FILE_CONTEXT
---

My question: $QUESTION

Be concise and direct. Use the same language as my question (English or Italian)."

echo "$PROMPT" | ollama run "$MODEL"
