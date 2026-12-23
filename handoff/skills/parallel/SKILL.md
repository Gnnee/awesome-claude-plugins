---
name: parallel
description: Run Claude Code and Codex at the same time on one project without conflicts, each on its own task, branch and folder. Use when the user wants both agents working at once or wants to give Codex a separate task.
allowed-tools: Bash(bash *handoff.sh*)
---

# Work side by side

1. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/handoff.sh" status` to see what is already in progress.
2. Split the work so the two tasks change different files. If they cannot be separated, say so and suggest doing them one after the other. Shared files such as lock files, database migrations and central config belong to one task only.
3. Run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/handoff.sh" parallel codex <task-name>`. It creates a branch and a folder next to this one. If it says to commit the setup files first, ask the user, commit, and run it again.
4. Write the note at the printed path: the goal, the files the task may change, and the first step. Set Owner to Codex and Status to `ready to hand over`. Commit it in that folder.
5. The new folder has no ignored files, such as `.env` or installed packages. Tell the user what has to be copied or installed; do not print secrets.
6. Tell the user, in their language, the folder to open in Codex and the line to paste: "Continue the task in <note path>. Read AGENTS.md first."
7. Carry on with your own task here, on your own branch.

When a task is done, merge it through a pull request, one at a time, and bring the other branch up to date before it continues.
