---
name: hermes-agent-hop
description: "Orchestrate Claude Code / Codex switches via agent-hop without burning token budgets."
version: 1.0.0
author: agent-hop
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Coding-Agent, handoff, context-switch, claude-code, codex]
    related_skills: [claude-code, codex]
---

# agent-hop — Hermes Integration

This skill teaches Hermes how to switch between Claude Code and Codex while
preserving context without burning token budgets.

**Install agent-hop first:**
```bash
git clone https://github.com/mitosis-jared/agent-hop
sudo cp agent-hop/hop /usr/local/bin/hop
```

## The problem (and why it matters)

When a coding agent hits its rate limit and you switch to another agent, the
naive approach — pasting the conversation history — consumes 40k-200k tokens
before the new agent writes a single line of code. That can exhaust a 5-hour
Codex or Claude Code quota just on orientation.

`agent-hop` fixes this by asking the outgoing agent to summarize its own
context into a 300-500 token handoff. The incoming agent reads a summary,
not a transcript.

## When to use this skill

Load this skill when the user:
- Hits a Claude Code rate limit and wants to switch to Codex
- Hits a Codex rate limit and wants to switch to Claude Code
- Wants to save context before ending a coding session
- Asks about "hopping", "switching agents", or "picking up where I left off"

## How to execute the switch

### If agent-hop is installed:

```bash
# Switch from Claude Code to Codex
hop to codex --dir /path/to/project

# Switch from Codex to Claude Code
hop to claude --dir /path/to/project

# Just capture the handoff without launching
hop capture --no-launch --dir /path/to/project
```

### If agent-hop is NOT installed (manual fallback):

1. Query the outgoing agent for a compact summary (use a one-shot call, not the full session):

For Claude Code:
```bash
cd /path/to/project
claude -p "Write a compact agent handoff: what was being built, what's done, what's next, any blockers. Max 400 tokens. No code. Specific file paths ok." --continue --max-turns 1
```

For Codex:
```bash
cd /path/to/project
codex exec "Write a compact handoff summary: task, what's done, what's next, blockers. Max 400 tokens."
```

2. Save the output as `HANDOFF.md` in the project directory.

3. Launch the new agent with ONLY the handoff as its starting prompt:
```bash
# To Claude Code
claude --dangerously-skip-permissions "$(cat HANDOFF.md)"

# To Codex
codex --full-auto "$(cat HANDOFF.md)"
```

## Token discipline — the rule

**Never pass conversation history to the incoming agent.**

The handoff must be:
- A summary, not a transcript
- Max 500 tokens (aim for 300-400)
- Specific about what files were changed and what's next
- Silent about implementation details the next agent can discover from git

If the user asks you to "give Codex the full context", explain why that
burns their quota and do the compact handoff instead.

## Verifying the handoff is compact

After generating HANDOFF.md, estimate token count:
```bash
wc -c HANDOFF.md  # chars / 4 ≈ tokens
```

If it's over 2000 characters (~500 tokens), trim it. The key information
is: task, done, next, blockers. Everything else is noise the new agent
can discover from the codebase.

## What to tell the user

When performing a switch:
1. Tell them the handoff was written and its approximate token size
2. Tell them the new agent is being launched with only the handoff (not the history)
3. After the switch, confirm the new agent understood the context by checking its first response
