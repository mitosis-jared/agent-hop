# agent-hop

> When Dario rate-limits you into oblivion, you hop.

Switch between Claude Code and OpenAI Codex without losing your mind (or your context) mid-session.

---

## The Problem

You're deep into a refactor. Three hours in. Claude Code has read half your codebase, built a mental model of your architecture, drafted a plan, written 60% of the code. Then:

```
Claude AI usage limit reached. Your limit will reset at 5:00 AM.
```

Congrats. You can either stare at the ceiling until 5am, or you can **hop**.

The same thing happens in reverse. Codex runs out of API quota. Claude's limits reset. You want to pick up where you left off without pasting your entire transcript into a new session like it's 2022.

This repo gives you tools to do that cleanly.

---

## What's in here

```
agent-hop/
  hop           # CLI: capture context from one agent, hand it to another
  skills/
    claude-code-for-codex/SKILL.md   # Hermes skill — use in Codex sessions
    codex-for-claude/SKILL.md        # Hermes skill — use in Claude Code sessions
  README.md
```

### `hop` — the CLI

```bash
# Capture current session context and switch to Codex
./hop to codex

# Capture and switch to Claude Code
./hop to claude

# Just capture context (no switch)
./hop capture

# Show what was captured last
./hop status
```

The script:
1. Finds your active session (Claude Code or Codex)
2. Extracts a compact handoff summary: what was being worked on, what's done, what's next, any blockers
3. Writes a `HANDOFF.md` into your working directory
4. Optionally launches the target agent with the handoff pre-loaded

### Hermes Skills

If you use [Hermes Agent](https://github.com/NousResearch/hermes-agent), drop the skills into `~/.hermes/skills/` and Hermes will automatically load the right one depending on which agent you're running.

Install:
```bash
# From the repo root
cp -r skills/claude-code-for-codex ~/.hermes/skills/
cp -r skills/codex-for-claude ~/.hermes/skills/
```

Or install via the Hermes skill hub (once published):
```
hermes skills install claude-code-for-codex
hermes skills install codex-for-claude
```

---

## Quickstart

```bash
git clone https://github.com/your-org/agent-hop
cd agent-hop
chmod +x hop

# While in a project directory mid-session:
./hop to codex
```

That's it. Codex launches with a pre-loaded handoff prompt.

---

## How the handoff works

`agent-hop` generates a `HANDOFF.md` that looks like this:

```markdown
# Agent Handoff — [timestamp]

## From
Claude Code (session hit rate limit)

## Project
/Users/you/myproject

## What was happening
Refactoring the auth module to use JWT. About 60% done.

## What's done
- Removed session-based auth from src/auth.py
- Added JWT signing in src/auth/jwt.py
- Updated middleware to validate JWT on incoming requests

## What's next
- Update tests in tests/test_auth.py (they still reference the old session API)
- Update the /logout endpoint (currently a no-op)
- Wire up token refresh logic in src/auth/refresh.py

## Blockers / notes
- The SECRET_KEY env var needs to be set before tests pass
- There's a TODO in jwt.py line 47 about key rotation — skip for now

## Git status at handoff
M  src/auth.py
A  src/auth/jwt.py
M  src/middleware.py
?? src/auth/refresh.py
```

The receiving agent loads this file as its first message and picks up from there.

---

## CLI usage

```
hop [command] [options]

Commands:
  to <agent>      Switch to agent (claude or codex)
  capture         Capture context without switching
  status          Show last captured handoff
  load <file>     Load a specific handoff file into the target agent

Options:
  --dir <path>    Project directory (default: current)
  --dry-run       Show what would happen without doing it
  --no-launch     Capture context but don't launch the new agent
  --model <name>  Override the default model for the target agent
```

---

## Requirements

- bash (macOS, Linux, WSL)
- At least one of: [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) or [Codex CLI](https://github.com/openai/codex)
- git (for the status snapshot in handoffs)

Optional but nice:
- [Hermes Agent](https://github.com/NousResearch/hermes-agent) — if you want the skills and orchestration layer
- tmux — for session management when both agents are running

---

## Why this exists

Claude Code is excellent. Codex is excellent. They hit rate limits. The limits are per-subscription, staggered differently, and often they won't both be exhausted at the same time.

If you work for more than a few hours on a non-trivial task, you will hit a limit. When that happens, the current workflow is:
1. Stare at the error
2. Open a new session with the other agent
3. Try to reconstruct what you were doing from memory or by re-reading the codebase
4. Lose 20-40 minutes of productive context re-establishment
5. Make different decisions the second agent wouldn't have made with full context

This fixes that. The handoff is explicit, structured, and complete enough that the receiving agent can start contributing in under a minute.

---

## Philosophy

Context is the product. When you're deep in a session with a coding agent, the shared understanding you've built is worth more than the code that was written. That understanding lives in the conversation history. `agent-hop` extracts the signal and preserves it across the agent boundary.

Neither Anthropic nor OpenAI makes this easy on purpose — their incentive is to get you to wait for their limits to reset rather than switch. This tool is a polite refusal to do that.

---

## Contributing

PRs welcome. Particularly interested in:
- Support for other agents (Gemini CLI, OpenCode, etc.)
- Smarter context summarization (currently a simple template; could use the outgoing agent's own summarization)
- IDE integrations (VS Code command palette, etc.)
- Windows/PowerShell support

---

## License

MIT
