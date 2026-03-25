#!/usr/bin/env bash
set -euo pipefail

BRAIN_DIR="$HOME/brain"
DAILY_DIR="$BRAIN_DIR/01-daily"
TEMPLATE="$BRAIN_DIR/00-templates/daily.md"
EDITOR="${EDITOR:-zed}"
OFFSET="${1:-0}"

# Target date
if [[ "$(uname)" == "Darwin" ]]; then
  TARGET=$(date -v+"${OFFSET}d" +%Y-%m-%d)
else
  TARGET=$(date -d "$OFFSET days" +%Y-%m-%d)
fi
TARGET_FILE="$DAILY_DIR/$TARGET.md"

# Don't overwrite if already exists
if [[ -f "$TARGET_FILE" ]]; then
  echo "→ $TARGET already exists, opening it."
  $EDITOR "$TARGET_FILE" "$BRAIN_DIR/inbox.md"
  exit 0
fi

# Create from template
cp "$TEMPLATE" "$TARGET_FILE"

# Replace placeholder
if [[ "$(uname)" == "Darwin" ]]; then
  sed -i '' "s/{{DATE}}/$TARGET/g" "$TARGET_FILE"
else
  sed -i "s/{{DATE}}/$TARGET/g" "$TARGET_FILE"
fi

# Find previous daily file (look back up to 7 days from target)
PREV_FILE=""
for i in $(seq 1 7); do
  if [[ "$(uname)" == "Darwin" ]]; then
    PREV_DATE=$(date -v+"${OFFSET}d" -v-"${i}d" +%Y-%m-%d)
  else
    PREV_DATE=$(date -d "$OFFSET days - $i days" +%Y-%m-%d)
  fi
  if [[ -f "$DAILY_DIR/$PREV_DATE.md" ]]; then
    PREV_FILE="$DAILY_DIR/$PREV_DATE.md"
    break
  fi
done

# Roll over unchecked items
if [[ -n "$PREV_FILE" ]]; then
  UNCHECKED=$(grep -E '^\s*- \[ \]' "$PREV_FILE" || true)
  if [[ -n "$UNCHECKED" ]]; then
    echo "" >> "$TARGET_FILE"
    echo "## rollover" >> "$TARGET_FILE"
    echo "$UNCHECKED" >> "$TARGET_FILE"
    COUNT=$(echo "$UNCHECKED" | wc -l | tr -d ' ')
    echo "→ Rolled over $COUNT unchecked item(s) from $(basename "$PREV_FILE")"
  fi
fi

# Remind about inbox
if [[ -f "$BRAIN_DIR/inbox.md" ]]; then
  INBOX_LINES=$(grep -cE '^\s*-' "$BRAIN_DIR/inbox.md" 2>/dev/null || echo "0")
  if [[ "$INBOX_LINES" -gt 0 ]]; then
    echo "→ inbox.md has $INBOX_LINES item(s) to process"
  fi
fi

echo "→ Created $TARGET_FILE"
$EDITOR "$TARGET_FILE" "$BRAIN_DIR/inbox.md"
