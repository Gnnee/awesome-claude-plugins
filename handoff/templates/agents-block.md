<!-- handoff:begin (managed by the handoff plugin; edit outside these markers) -->
## Working with another agent

Claude Code and Codex both work on this project, sometimes one after the other and sometimes at the same time. Neither can see the other's chat. The notes in `.handoff/` are how they stay in step.

**Before you change anything**

1. Find your note. It is named after the current git branch with `/` replaced by `-`: branch `codex/login-page` uses `.handoff/codex-login-page.md`.
2. If the note exists, read it, then run `git status` and `git diff`. The other agent may have been cut off mid-task by a usage limit, so where the note and the code disagree, trust the code. Continue from **Next**; do not restart or undo finished work. Set **Owner** to yourself.
3. If there is no note and you are going to change files, create it from the format in `.handoff/README.md`.

**While you work**

- Update the note after each finished step and before any long one, not only at the end. You can be cut off without warning, and anything that is only in your chat is lost.
- Commit small, working steps, and include the note in the commit.
- Never put passwords, keys or tokens in a note.

**When both agents work at the same time**

- One task, one branch, one folder (git worktree), one agent. Name branches `claude/<task>` or `codex/<task>`. Never edit in a folder another agent is using now.
- Before you start, run `git worktree list` and read the note in each listed folder's `.handoff/`. If your task needs a file listed there under **Files**, tell the user before you touch it.
- Edit only your own branch's note.
- Merge through a pull request, one at a time. After one merges, bring the other branch up to date before continuing. Delete your note in the last commit before merging.

If `CLAUDE.md` holds project rules, they apply to every agent: read it too.
<!-- handoff:end -->
