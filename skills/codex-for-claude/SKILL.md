---
name: codex-for-claude
description: "Guidance for Claude Code sessions picking up from a Codex handoff."
version: 1.0.0
author: agent-hop
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Coding-Agent, claude-code, handoff, context-switch]
    related_skills: [claude-code, claude-code-for-codex, codex]
---

# Codex → Claude Code Handoff Guide

You are a Claude Code session that has received context from a Codex session
that hit a rate limit or ended. This skill tells you how to orient yourself
and continue the work effectively.

## First 60 seconds

When you receive a handoff from Codex, do these in order:

1. **Read HANDOFF.md** if it exists:
   ```
   cat HANDOFF.md
   ```

2. **Check git status**:
   ```
   git status
   git diff --stat
   ```

3. **Scan diffs**:
   ```
   git diff HEAD
   ```

4. **Look for TODO markers** from the previous session:
   ```
   grep -rn "TODO\|FIXME\|HANDOFF\|CONTINUE\|NEXT:" --include="*.py" --include="*.ts" --include="*.js" . | head -30
   ```

5. **Announce your understanding** before writing any code. Describe: what was in progress, what Codex completed, what you're going to do next. Surface misunderstandings early.

## Key differences from Codex

You are Claude Code, not Codex. A few things to be aware of:

- **Codex task files** may be at `CODEX_TASK.md` or in `.codex/` — read them for context
- **Codex tends to work in smaller, more explicit steps** — its handoffs may be more granular than Claude Code typically produces
- **Codex's sandbox** (`--full-auto`, `--yolo`) may have left files in temp directories — check if anything was staged but not committed
- **Your memory** (`CLAUDE.md`, `~/.claude/CLAUDE.md`) persists across sessions — use it to remember project conventions you discover during the session

## Continuing the work

1. **Don't redo completed work** — check the git log before assuming something isn't done
2. **Continue from the handoff notes exactly** — if Codex left a TODO list, that's your queue
3. **Use `/compact`** when context gets large — you have a 200K context window but quality degrades above 70% usage
4. **Set up your memory** — if you learn something about this project that future sessions should know:
   ```
   # Use 2-space indentation for YAML files
   ```
   (Prefix with `#` in interactive mode to save to CLAUDE.md)

5. **Commit checkpoints** when you reach stable states:
   ```bash
   git add -p
   git commit -m "checkpoint: [state description]"
   ```

## If the handoff is incomplete

If Codex was cut off before writing a proper handoff:

1. `git log --oneline -10` — last intentional commits
2. `git diff HEAD` — changes since then
3. `git stash list` — any stashed changes
4. `find . -newer . -not -path './.git/*' -type f | head -20` — recently touched files

Reconstruct state from those signals, then continue.

## Your advantages over Codex in this context

Now that you're running, lean into what you do well:

- **Longer context window** — you can hold more of the codebase in mind at once
- **Better at architectural reasoning** — if Codex left structural decisions open, this is where to close them
- **CLAUDE.md** — if this project has one, you have accumulated project knowledge that Codex didn't
- **`/review`** — use this to review what Codex wrote before extending it

## Handing off back to Codex

If your limits hit before you're done:

1. Write a clean handoff:
   ```bash
   # Option A: use agent-hop if installed
   hop capture claude

   # Option B: manual
   cat > HANDOFF.md << 'EOF'
   # Handoff from Claude Code — [date]
   ## What I did
   [...]
   ## What's done
   [...]
   ## What's next
   [...]
   ## Notes
   [...]
   EOF
   ```

2. Commit a checkpoint: `git add -p && git commit -m "checkpoint: [state]"`
3. Tell the developer what you finished, what's left, and any gotchas

A good handoff document is the difference between the next agent picking up in 60 seconds vs 40 minutes.
