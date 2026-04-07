# ~/brain

A local-first, markdown-based personal productivity system for tech leads and engineers. No apps, no cloud lock-in — just files, shell scripts, and a local LLM.

## Structure

```
~/brain/
├── 00-templates/          # Reusable templates
│   ├── daily.md            # Daily file template (must/should/could + log)
│   └── weekly.md           # Weekly review template
├── 01-daily/              # One file per day
│   ├── 2026-03-25.md
│   ├── 2026-03-24.md
│   └── ...
├── 02-storms/             # Brainstorms, ideas, explorations
│   ├── project-name/
│   └── idea-name.md
├── 03-useful/             # Bookmarks, snippets, tools, references
│   ├── bookmarks.md
│   ├── snippets.md
│   └── ...
├── 04-archive/            # Completed or retired items
├── 05-weekly/             # Weekly review files
│   ├── w13-2026.md
│   └── ...
├── _scripts/              # Automation scripts
│   ├── brain-day.sh
│   ├── brain-weekly.sh
│   ├── brain-inbox.sh
│   └── brain-ask.sh
└── inbox.md               # Quick capture, processed every morning
```

## Daily workflow

**Morning (5 min):**

1. Run `today` — creates daily file from template, rolls over unchecked tasks from the previous day, reminds you if inbox has items
2. Open `inbox.md` (opened automatically alongside daily file) — move each item to today's file, a storm, useful, or delete it
3. Optionally run `inbox` for LLM-powered suggestions on where each item should go

**During the day:**

- Work through `must → should → could` in order
- Dump anything that comes up into `inbox.md` — don't organize, just capture
- Log key events in the `## log` section (meetings, context switches, decisions)

**End of day (optional):**

- Run `tomorrow` — creates tomorrow's daily file, rolls over today's unchecked tasks. Lets you plan the next day while context is fresh

**End of week (or early next week):**

- Run `weekly` — LLM reads all daily files from the week and generates a review with what got done, what didn't, rollover items, and suggested focus for next week
- Forgot to run it on Friday? Run `weekly --last-week` (or `weekly -l`) on Monday/Tuesday to generate the review for the previous week

## Scripts

### `brain-day.sh` (aliases: `today`, `tomorrow`)

Creates a daily file from `00-templates/daily.md` for a given day offset. `today` uses offset 0, `tomorrow` uses offset 1. Replaces the `{{DATE}}` placeholder. Looks back up to 7 days from the target date for the most recent daily file and rolls over any unchecked `- [ ]` items into a `## rollover` section. Warns if `inbox.md` has unprocessed items. Opens both files in the editor. Idempotent — if the target file exists, just opens it.

### `brain-weekly.sh` (alias: `weekly`)

Finds all daily files from Monday to today. Concatenates them and pipes to a local LLM which generates a structured weekly review: completed tasks, incomplete tasks with recommendations (carry forward, delegate, or kill), blockers, rollover items, and top 3 priorities for next week. Saves output to `05-weekly/wNN-YYYY.md` and opens it for editing.

| Flag | Description |
|------|-------------|
| _(none)_ | Generates a review for the **current** week (Monday → today) |
| `--last-week`, `-l` | Generates a review for the **previous** week (Monday → Sunday) — useful when running on Monday or Tuesday after missing the Friday review |

```bash
weekly            # current week
weekly --last-week   # last week
weekly -l            # same, short form
```

### `brain-inbox.sh` (alias: `inbox`)

Reads `inbox.md` and pipes it to a local LLM. For each item, the LLM suggests a destination (daily must/should/could, storms, useful, or delete) with a one-line reason. Does not auto-move anything — you stay in control.

### `brain-ask.sh` (alias: `ask`)

Ask your local LLM anything with your full brain as automatic context. Always loads: last 3 daily files, all of `02-storms/`, `03-useful/`, `04-archive/`, and last 3 weekly recaps. Pass extra files as additional arguments for one-off additions.

```bash
ask "What are the recurring themes in my brainstorms?"
ask "Do I have anything relevant about system design?"
ask "What was I working on last week?"
ask "Summarize this extra doc" ~/some/other/file.md
```

Output goes to stdout. Does not write any files.

## Requirements

- **Ollama** — local LLM runtime. Install: `brew install ollama`, then `ollama pull mistral`
- **Zed** (or any editor) — set via `$EDITOR` env var, defaults to `zed`
- **Bash 4+** — ships with macOS (via Homebrew) and Linux
- **~8GB free RAM** — for running Mistral 7B locally

## Configuration

Override the default LLM model for any script:

```bash
BRAIN_MODEL=llama3:8b weekly
```

## Shell aliases

Add to `~/.zshrc`:

```bash
alias today="~/brain/_scripts/brain-day.sh 0"
alias tomorrow="~/brain/_scripts/brain-day.sh 1"
alias weekly="~/brain/_scripts/brain-weekly.sh"
alias inbox="~/brain/_scripts/brain-inbox.sh"
alias ask="~/brain/_scripts/brain-ask.sh"
```
