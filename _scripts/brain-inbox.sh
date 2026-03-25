#!/usr/bin/env bash
set -euo pipefail

BRAIN_DIR="$HOME/brain"
INBOX="$BRAIN_DIR/inbox.md"
MODEL="${BRAIN_MODEL:-mistral}"

if [[ ! -f "$INBOX" ]]; then
  echo "→ No inbox.md found."
  exit 1
fi

ITEM_COUNT=$(grep -cE '^\s*-' "$INBOX" 2>/dev/null || echo "0")

if [[ "$ITEM_COUNT" -eq 0 ]]; then
  echo "→ Inbox is empty. Nothing to process."
  exit 0
fi

echo "→ Found $ITEM_COUNT item(s) in inbox. Analyzing with $MODEL..."

INBOX_CONTENT=$(cat "$INBOX")

PROMPT="You are a productivity assistant. I'm a tech lead and software engineer.

My ~/brain folder has this structure:
- 01-daily/YYYY-MM-DD.md — daily tasks split into must/should/could
- 02-storms/ — brainstorming notes, ideas, project explorations
- 03-useful/ — bookmarks, snippets, tools, reusable references
- 04-archive/ — completed/retired items

Below is my inbox.md — a list of items I dumped quickly throughout the day. For EACH item, tell me:
1. Where it should go (today's daily must/should/could, a storm, useful, or delete)
2. A one-line reason why

Output format — one block per item, no extra text:

- \"<item text>\"
  → <destination> — <reason>

Be concise. Use the same language as the item (English or Italian).

---
INBOX:
$INBOX_CONTENT"

echo "$PROMPT" | ollama run "$MODEL"

echo ""
echo "→ Review above, then move items manually and clear inbox.md"
