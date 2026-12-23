---
name: switch
description: Hand the current task to Codex (ChatGPT) now. Use when the user says they are switching to Codex or ChatGPT, or that Claude usage is about to run out.
allowed-tools: Bash(bash *handoff.sh*)
---

# Hand over to Codex

Usage may be nearly gone, so do these in order and keep each one short.

1. Write the note first. `bash "${CLAUDE_PLUGIN_ROOT}/scripts/handoff.sh" note-path` prints its path; the format is in `.handoff/README.md`. Set Status to `ready to hand over`. Make **Next** specific enough to start without asking, and put failed attempts and decisions under **Watch out**. If the project is not set up yet, run the same script with `init` first.
2. Commit the work and the note on the current branch. If the work is half done, start the message with `WIP:`. On the default branch, ask before committing.
3. Do not start anything new.
4. Tell the user, in their language, the folder to open in Codex and the one line to paste:

   > Continue the task in <note path>. Read AGENTS.md first.

If Codex will run in the cloud or on another computer, the branch has to be pushed; ask before pushing. If the official Codex plugin is installed, mention that `/codex:transfer` also carries this conversation across.
