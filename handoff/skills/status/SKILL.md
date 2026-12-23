---
name: status
description: Show what Claude Code and Codex are each doing in this project. Use when the user asks who is working on what, or before starting work that might overlap with the other agent.
allowed-tools: Bash(bash *handoff.sh*)
---

# Who is doing what

Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/handoff.sh" status`. To include work pushed from another computer, run `git fetch` first.

Tell the user, in their language: each task, which agent owns it, its state, and what comes next (read the notes for that). Point out any file listed by two active tasks. A "working" note that has not changed for a long time may belong to an agent that was cut off; say so rather than assume it is still running.
