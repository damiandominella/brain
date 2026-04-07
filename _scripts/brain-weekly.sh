#!/usr/bin/env bash
set -euo pipefail

BRAIN_DIR="$HOME/brain"
DAILY_DIR="$BRAIN_DIR/01-daily"
WEEKLY_DIR="$BRAIN_DIR/05-weekly"
MODEL="${BRAIN_MODEL:-mistral}"
EDITOR="${EDITOR:-zed}"

# Parse arguments
LAST_WEEK=false
for arg in "$@"; do
  case "$arg" in
    --last-week|-l) LAST_WEEK=true ;;
    *) echo "Unknown argument: $arg"; exit 1 ;;
  esac
done

DOW=$(date +%u)

if [[ "$(uname)" == "Darwin" ]]; then
  if $LAST_WEEK; then
    WEEK_NUM=$(date -v-7d +%V)
    YEAR=$(date -v-7d +%Y)
    MONDAY=$(date -v-"$((DOW + 6))d" +%Y-%m-%d)
    END_DATE=$(date -v-"${DOW}d" +%Y-%m-%d)
  else
    WEEK_NUM=$(date +%V)
    YEAR=$(date +%Y)
    MONDAY=$(date -v-"$((DOW - 1))d" +%Y-%m-%d)
    END_DATE=$(date +%Y-%m-%d)
  fi
else
  if $LAST_WEEK; then
    WEEK_NUM=$(date -d "7 days ago" +%V)
    YEAR=$(date -d "7 days ago" +%Y)
    MONDAY=$(date -d "$((DOW + 6)) days ago" +%Y-%m-%d)
    END_DATE=$(date -d "${DOW} days ago" +%Y-%m-%d)
  else
    WEEK_NUM=$(date +%V)
    YEAR=$(date +%Y)
    MONDAY=$(date -d "$((DOW - 1)) days ago" +%Y-%m-%d)
    END_DATE=$(date +%Y-%m-%d)
  fi
fi

WEEK_FILE="$WEEKLY_DIR/w${WEEK_NUM}-${YEAR}.md"

if [[ -f "$WEEK_FILE" ]]; then
  echo "→ Weekly file already exists, opening it."
  $EDITOR "$WEEK_FILE"
  exit 0
fi

mkdir -p "$WEEKLY_DIR"

echo "→ Scanning daily files from $MONDAY to $END_DATE"

DAILY_CONTENT=""
FILE_COUNT=0
for f in "$DAILY_DIR"/*.md; do
  [[ -f "$f" ]] || continue
  BASENAME=$(basename "$f" .md)
  if [[ ! "$BASENAME" < "$MONDAY" && ! "$BASENAME" > "$END_DATE" ]]; then
    DAILY_CONTENT+="
--- $(basename "$f") ---
$(cat "$f")
"
    FILE_COUNT=$((FILE_COUNT + 1))
  fi
done

if [[ $FILE_COUNT -eq 0 ]]; then
  echo "→ No daily files found for this week."
  exit 1
fi

echo "→ Found $FILE_COUNT daily file(s). Generating review with $MODEL..."

PROMPT="You are a productivity assistant. I'm a tech lead and software engineer.

Below are my daily markdown files for this week. Each has tasks marked [x] (done) or [ ] (not done), organized by must/should/could priority, and a log section.

Analyze them and output a weekly review in this EXACT markdown format:

# Week W${WEEK_NUM} — ${MONDAY} → ${END_DATE}

## review

### what got done
- (list completed tasks, grouped by theme if possible)

### what didn't get done
- (list unchecked tasks. for each, suggest: move to next week, delegate, or kill)

### what pulled me off track
- (infer from log entries or pattern of incomplete tasks)

## rollover
- [ ] (unchecked tasks worth carrying forward)

## next week focus
1. (max 3 suggested priorities based on patterns)

## notes
- (any observations: recurring blockers, overcommitment, etc.)

Be concise. No fluff. Use the same language as my notes (mix of English and Italian is fine).

---
DAILY FILES:
$DAILY_CONTENT"

echo "$PROMPT" | ollama run "$MODEL" > "$WEEK_FILE"

echo "→ Created $WEEK_FILE"
$EDITOR "$WEEK_FILE"
