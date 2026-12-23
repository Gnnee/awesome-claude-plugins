---
name: init
description: Set up a project so Claude Code and Codex (ChatGPT) can share it. Use when the user wants both agents on one project, wants to switch between them when usage runs out, or asks to set up handoff.
allowed-tools: Bash(bash *handoff.sh*)
---

# Set up shared work with Codex

1. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/handoff.sh" init` in the project. It creates or extends `AGENTS.md`, `CLAUDE.md` and `.handoff/README.md`. It only adds; it never replaces the user's text. Relay any `warning` line and fix it with the user's agreement.
2. If `AGENTS.md` was just created and the project has code, add a short section above our markers with what any agent needs: what the project is, and how to install, run and test it. Take commands from the project's own files and do not guess. Skip what `CLAUDE.md` already says.
3. If you are already in the middle of a task, write this branch's note now.
4. Ask the user whether to commit these files. They must be committed before parallel work.
5. Tell the user, in their language and in two or three plain sentences: when Claude runs out, open the same folder in Codex and write "continue".
