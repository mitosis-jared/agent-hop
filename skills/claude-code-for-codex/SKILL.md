---
name: claude-code-for-codex
description: "Guidance for Codex sessions picking up from a Claude Code handoff."
version: 1.0.0
author: agent-hop
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Coding-Agent, Codex, handoff, context-switch]
    related_skills: [codex, codex-for-claude, claude-code]
---

# Claude Code → Codex Handoff Guide

You are a Codex session that has received context from a Claude Code session
that hit a rate limit or ended unexpectedly. This skill tells you how to
orient yourself and continue the work effectively.

## First 60 seconds

When you receive a handoff from Claude Code, do these in order:

1. **Read HANDOFF.md** in the project root if it exists:
   ```
   cat HANDOFF.md
   ```

2. **Check git status** — understand what files were touched:
   ```
   git status
   git diff --stat
   ```

3. **Scan recent changes** — skim the actual diffs:
   ```
   git diff HEAD
   ```

4. **Look for continuation markers** — any TODOs or notes left by the previous session:
   ```
   grep -rn "TODO\|FIXME\|HANDOFF\|CONTINUE\|NEXT:" --include="*.py" --include="*.ts" --include="*.js" . 2>/dev/null | head -30
   ```

5. **Announce your understanding** — before writing a single line of code, tell the user what you understand is in progress, what's done, and what you're about to do next. This surfaces any misunderstandings before they compound.

## Key differences from Claude Code

You are Codex, not Claude Code. A few things to know:

- **You use `codex exec`** for one-shot tasks and are interactive by default
- **Claude Code's `/compact` is not your command** — if context gets large, start a new Codex session with a fresh handoff
- **CLAUDE.md files** in the project may contain Claude-specific instructions — read them for project context but ignore the Claude-specific formatting notes
- **Session files** at `.claude/` are Claude Code's storage — they're useful to read for context but you don't write to them

## Continuing the work

Once you understand the state:

1. **Don't redo work** that's already done and visible in the diff
2. **Pick up exactly where the handoff notes say** — if there's a TODO list in HANDOFF.md, start from the top of it
3. **Run tests before and after** changes to make sure you haven't broken anything the previous session set up
4. **Commit checkpoint** when you reach a stable state, so the next handoff (if any) has a clean baseline:
   ```
   git add -p  # review before committing
   git commit -m "checkpoint: [brief description of state]"
   ```

## If the handoff is incomplete

Sometimes Claude Code gets cut off before it could write a proper handoff.
In that case:

1. `git log --oneline -10` — what was the last intentional commit
2. `git diff HEAD` — what changed since then
3. `git stash list` — any stashed work
4. Check for temp files: `ls /tmp/ | grep -E "claude|codex|task|handoff"`
5. Look at the most recently modified files: `find . -newer . -not -path './.git/*' -type f | head -20`

From that, reconstruct what was in progress and continue.

## Handing off back to Claude Code

When Claude Code's limits reset and the developer wants to switch back:

1. Write a clean handoff yourself:
   ```
   hop capture codex
   ```
   Or manually:
   ```bash
   cat > HANDOFF.md << 'EOF'
   # Handoff from Codex
   [what you did, what's done, what's next]
   EOF
   ```

2. Commit your work to a checkpoint branch so nothing is lost
3. Tell the developer what you finished and what still needs to be done

## Why this matters

A good handoff costs 2 minutes. A bad handoff costs 20-40 minutes of re-orientation by the next agent.
Write the one you'd want to receive.
