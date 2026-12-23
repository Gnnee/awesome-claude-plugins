# handoff

Let Claude Code and Codex (ChatGPT) share one project: switch from one to the other when usage runs out, or run both at once without conflicts.

[الشرح بالعربي](./README.ar.md)

```
/plugin marketplace add Gnnee/awesome-claude-plugins
/plugin install handoff@awesome-claude-plugins
```

## Use

| Command | What it does |
| :- | :- |
| `/handoff:init` | Sets up the project. Run once per project. |
| `/handoff:switch` | Saves the task and gives you one line to paste into Codex. |
| `/handoff:parallel` | Gives Codex its own task, branch and folder. |
| `/handoff:status` | Shows which agent is doing what. |

If Claude stops before you can run `/handoff:switch`, open the same folder in Codex and write "continue". The same works in the other direction.

## How it works

- **`AGENTS.md`** holds the rules for both agents. Codex reads it by itself. Claude Code skips it when a `CLAUDE.md` exists, so `init` adds an `@AGENTS.md` line there. Existing text is never replaced.
- **`.handoff/<branch>.md`** is the note for one task: goal, done, next step, warnings. There is one per branch instead of one shared file, because two agents editing a single file would conflict on every merge.
- **Hooks** keep the note fresh, since a usage limit gives no warning. Claude is asked for a note at its first file edit, reminded every 8 edits (`HANDOFF_REMIND_AFTER`), and asked once more if it finishes with the note out of date. If a limit does cut it off, a line saying so is added to the note.

The hooks do nothing in projects without a `.handoff` folder.

## Limits

- Notes carry the state of the work, not the conversation. To move the conversation too, use `/codex:transfer` from OpenAI's [codex-plugin-cc](https://github.com/openai/codex-plugin-cc).
- The hooks run in Claude Code only. Codex follows the written rules in `AGENTS.md`.
- The rules are instructions, not a lock. Keep each agent in its own folder when both are running.
- Needs git. On Windows, install [Git for Windows](https://git-scm.com/downloads/win).

## Test

```
bash handoff/tests/run.sh
```
