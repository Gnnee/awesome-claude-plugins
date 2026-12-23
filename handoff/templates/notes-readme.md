# Handoff notes

One note per branch, so two agents never edit the same note. The file name is the branch name with `/` replaced by `-`. The rules are in `AGENTS.md`.

Copy this format:

```markdown
# <task in one line>

- Owner: Claude | Codex
- Status: working | ready to hand over | blocked | done
- Updated: YYYY-MM-DD HH:MM
- Files: paths this task is changing

## Goal
What the user asked for, in their words, and how we know it is finished.

## Done
What works now, and how it was checked.

## Next
The very next step first, specific enough to start without asking.

## Watch out
Decisions and why, things tried that failed, how to run and test.
```

Keep it under a page. Rewrite it as things change; git keeps the history.
