# agent-hop

> When Dario rate-limits you into oblivion, you hop.

Switch between Claude Code, OpenAI Codex, and Antigravity CLI (`agy`) without burning your entire token budget in the process.

---

## The Real Problem

You're deep into a session. Claude Code hits its 5-hour limit. You open Codex and paste your project context. Codex tries to be helpful — it reads your entire Claude Code conversation history, processes every turn, and 20 minutes later you've burned Codex's whole quota just getting it oriented.

You switched to avoid losing progress. You lost it anyway.

**The root cause:** these agents are trained to consume context. If you give them a transcript, they read the transcript. A 3-hour Claude Code session generates enough tokens to exhaust Codex before it writes a single line of code.

**The fix:** don't give them the transcript. Give them a structured summary — what was being built, what's done, what's next, any blockers. That's 200-400 tokens, not 80,000.

That's what `agent-hop` does.

---

## How it works

```
hop to codex
```

That one command:

1. Asks your current agent (Claude Code) to write its own compact handoff — it knows what it was doing better than any script does
2. Writes a structured `HANDOFF.md` to your project directory (typically 200-400 tokens)
3. Launches Codex with **only that handoff** as its starting context, not the conversation history
4. Codex reads 400 tokens, understands the state, and starts contributing in under a minute

Same thing in reverse: `hop to claude`, or hop to Antigravity CLI with `hop to agy` (alias: `hop to antigravity`).

---

## Install

```bash
git clone https://github.com/mitosis-jared/agent-hop
cd agent-hop
chmod +x hop

# Put it somewhere on your PATH, or just call it from your project:
sudo cp hop /usr/local/bin/hop
# or
export PATH="$PATH:$(pwd)"
```

**Requirements:**
- bash (macOS, Linux, WSL)
- At least one of: [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) (`npm i -g @anthropic-ai/claude-code`), [Codex CLI](https://github.com/openai/codex) (`npm i -g @openai/codex`), or Antigravity CLI (`agy`)
- git (for context snapshot)

---

## Usage

```bash
# Switching from Claude Code to Codex
hop to codex

# Switching from Codex to Claude Code
hop to claude

# Switching to Antigravity CLI (alias: antigravity)
hop to agy
hop to antigravity

# Just write the handoff without switching (useful if you want to review it first)
hop capture
hop capture agy

# See what was captured
hop status

# Load a specific handoff into your next session
hop load path/to/HANDOFF.md
```

### Flags

```
--dir <path>      project directory (default: cwd)
--dry-run         show what would happen, don't do it
--no-launch       write the handoff but don't start the new agent
--model <name>    override the default model for the target agent
--no-ask          don't try to query the outgoing agent, just use git state
```

---

## What's in the handoff

`HANDOFF.md` looks like this (written by the outgoing agent, or by `--no-ask` git fallback):

```markdown
# Agent Handoff — 2026-09-21 14:32

## From
Claude Code (rate limit hit)

## Project
/Users/you/myproject

## What was in progress
Refactoring auth to use JWT. About 60% done.

## What's done
- Removed session-based auth from src/auth.py
- JWT signing implemented in src/auth/jwt.py
- Middleware updated to validate JWT on requests

## What's next
- Update tests in tests/test_auth.py (still reference old session API)
- Fix /logout endpoint (currently a no-op)
- Wire token refresh in src/auth/refresh.py

## Notes
- SECRET_KEY env var needs to be set before tests pass
- Skip key rotation for now (TODO in jwt.py:47)

## Git state
M  src/auth.py
A  src/auth/jwt.py
M  src/middleware.py
?? src/auth/refresh.py
```

That's it. No conversation history. No tool call logs. No thinking tokens. The incoming agent reads ~350 tokens and starts working.

---

## Token budget comparison

| Approach | Tokens consumed by receiving agent before first useful output |
|----------|--------------------------------------------------------------|
| Paste full transcript | 40,000 – 200,000+ (burns hours of quota) |
| Paste git diff | 5,000 – 30,000 (still wasteful for large changes) |
| agent-hop handoff | **200 – 500** |

The difference is roughly 100-400x. On a 5-hour Codex limit, that's the difference between having 10 minutes left and having 4 hours and 55 minutes left.

---

## The "ask the agent" mode

By default, `hop capture` asks the outgoing agent to write the handoff itself using a non-interactive one-shot query:

```bash
# Claude Code
claude -p "Write a compact handoff for a coding agent that will continue this session.
Format: what was being built, what's done, what's next, any blockers or important notes.
Max 400 tokens. No conversation history. Just the facts." --continue --max-turns 1

# Codex
codex exec "Write a compact handoff summary: what we were building, what's done,
what's next, any blockers. Max 400 tokens."

# Antigravity CLI (agy)
agy -p "Write a compact handoff summary: what we were building, what's done,
what's next, any blockers. Max 400 tokens."
```

This is better than parsing git diffs because the agent knows its own context — what decisions were made, what was deliberately skipped, what the current approach is.

If the agent session has already expired and can't be queried, `hop` falls back to git state automatically.

Use `--no-ask` to always use the git fallback.

---

## Hermes Agent integration

If you use [Hermes Agent](https://github.com/NousResearch/hermes-agent) as your orchestration layer, the repo includes two skills that teach Hermes how to do this natively:

```bash
# Install the skills
cp -r skills/* ~/.hermes/skills/

# Or (once published to the skill hub)
hermes skills install claude-code-for-codex
hermes skills install codex-for-claude
```

The skills give Hermes the same handoff discipline — compact context, no transcript replay — when it's orchestrating agent switches on your behalf.

---

## FAQ

**Why not just use `/compact` in Claude Code before switching?**

`/compact` reduces the in-session context but doesn't export it in a format the other agent can use. You'd still be pasting something big and hoping for the best.

**Why not use the `--continue` flag to resume the same session later?**

`--continue` only works within the same agent. It doesn't cross the Claude/Codex boundary. And it requires the session to still be accessible, which it isn't if the limit has fully reset on a new day.

**What if both agents are rate-limited at the same time?**

Skill issue. Set your alarm for 5am.

**Does this work with other agents (Gemini CLI, OpenCode, etc.)?**

The handoff format is plain markdown and works with anything that reads text. The `to` command launches Claude Code, Codex, and Antigravity CLI (`agy` / `antigravity`) automatically, and the `hop capture` + `hop load` workflow works manually with any agent.

**Will the handoff ever be wrong?**

The outgoing agent summarizes its own context, so it can omit things it didn't explicitly know. In practice, it's much more accurate than a human trying to reconstruct state from memory. If you have time before the session ends, add notes to the `HANDOFF_NOTES` section of HANDOFF.md before running `hop`.

---

## Philosophy

Context is the product. When you're deep in a session with a coding agent, the shared understanding you've built is worth more than the code that was written. The problem is that understanding lives in a format (conversation history) that's catastrophically expensive to transfer between agents.

`agent-hop` converts that understanding into a format that's cheap to transfer: a plain text summary, written by the outgoing agent, consumed as a first message by the incoming agent. No history replay. No token waste. Just continuity.

---

## Contributing

PRs welcome. Most wanted:
- Support for other agents (Gemini CLI, OpenCode, etc.)
- Better handoff quality via structured prompts tuned per-agent
- VS Code / Cursor extension
- Windows/PowerShell support

---

## License

MIT
