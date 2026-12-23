#!/usr/bin/env bash
# Shared logic for the handoff plugin. Needs only git and the tools that ship
# with it (Git for Windows includes bash, awk, sed and grep).
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REMIND_AFTER="${HANDOFF_REMIND_AFTER:-8}" # file edits without a note update

die() { echo "handoff: $*" >&2; exit 1; }

enter_repo() {
  root="$(git rev-parse --show-toplevel 2>/dev/null)" && [ -n "$root" ] && cd "$root"
}

slug() { printf '%s' "$1" | tr '/' '-'; }

current_branch() {
  git symbolic-ref --quiet --short HEAD 2>/dev/null || echo detached
}

note_path() { echo ".handoff/$(slug "$(current_branch)").md"; }

# Bookkeeping lives inside the git folder: per worktree, never committed.
state_dir() {
  local d
  d="$(git rev-parse --absolute-git-dir)/handoff"
  mkdir -p "$d" && echo "$d"
}

# Identifies the state of the code, leaving the notes themselves out.
fingerprint() {
  {
    git log -1 --format=%H -- . ':(exclude).handoff' 2>/dev/null
    git status --porcelain -- . ':(exclude).handoff'
    git diff HEAD -- . ':(exclude).handoff' 2>/dev/null
  } | git hash-object --stdin
}

field() { sed -n "s/^- $1:[[:space:]]*//p" | tr -d '\r' | head -1; }

summary() { # note text on stdin
  local text
  text="$(cat)"
  printf '%s / %s / updated %s / files: %s\n    task: %s\n' \
    "$(field Owner <<<"$text")" "$(field Status <<<"$text")" \
    "$(field Updated <<<"$text")" "$(field Files <<<"$text")" \
    "$(sed -n 's/^# //p' <<<"$text" | tr -d '\r' | head -1)"
}

ends_with_newline() { [ ! -s "$1" ] || [ -z "$(tail -c1 "$1")" ]; }

# --- commands ---------------------------------------------------------------

cmd_init() {
  enter_repo || die "this folder is not a git project yet. Run 'git init' first."
  local block="$here/templates/agents-block.md" begins ends tmp

  mkdir -p .handoff
  if [ -e .handoff/README.md ]; then
    echo "kept     .handoff/README.md"
  else
    cp "$here/templates/notes-readme.md" .handoff/README.md
    echo "created  .handoff/README.md"
  fi

  if [ ! -e AGENTS.md ]; then
    { printf '# Project instructions\n\n'; cat "$block"; } > AGENTS.md
    echo "created  AGENTS.md"
  else
    begins="$(grep -c '^<!-- handoff:begin' AGENTS.md)"
    ends="$(grep -c '^<!-- handoff:end' AGENTS.md)"
    if [ "$begins" = 0 ] && [ "$ends" = 0 ]; then
      ends_with_newline AGENTS.md || echo >> AGENTS.md
      { echo; cat "$block"; } >> AGENTS.md
      echo "added    our section at the end of AGENTS.md (your text is unchanged)"
    elif [ "$begins" = 1 ] && [ "$ends" = 1 ] &&
      awk '/^<!-- handoff:begin/{b=NR} /^<!-- handoff:end/{e=NR} END{exit !(b<e)}' AGENTS.md; then
      tmp="$(mktemp)"
      awk -v block="$block" '
        /^<!-- handoff:begin/ { while ((getline line < block) > 0) print line; skip=1 }
        !skip { print }
        /^<!-- handoff:end/ { skip=0 }' AGENTS.md > "$tmp"
      if cmp -s "$tmp" AGENTS.md; then
        echo "kept     AGENTS.md (already up to date)"
      else
        cat "$tmp" > AGENTS.md
        echo "updated  our section in AGENTS.md (your text is unchanged)"
      fi
      rm -f "$tmp"
    else
      die "the handoff markers in AGENTS.md are damaged, so nothing in it was changed. Fix or remove them, then run this again."
    fi
  fi

  # Claude Code skips AGENTS.md when any CLAUDE.md applies, so import it.
  local claude=CLAUDE.md import=@AGENTS.md
  if [ ! -e CLAUDE.md ] && [ -e .claude/CLAUDE.md ]; then
    claude=.claude/CLAUDE.md import=@../AGENTS.md
  fi
  if [ ! -e "$claude" ]; then
    echo "$import" > "$claude"
    echo "created  $claude (loads AGENTS.md)"
  elif [ "$claude" -ef AGENTS.md ]; then
    echo "kept     $claude (it is the same file as AGENTS.md)"
  elif grep -qE '(^|[[:space:]])@(\./|\.\./)?AGENTS\.md([[:space:]]|$)' "$claude"; then
    echo "kept     $claude (already loads AGENTS.md)"
  else
    ends_with_newline "$claude" || echo >> "$claude"
    printf '\n%s\n' "$import" >> "$claude"
    echo "added    one line to $claude that loads AGENTS.md (your text is unchanged)"
  fi

  [ ! -e AGENTS.override.md ] ||
    echo "warning  AGENTS.override.md exists, and Codex reads it instead of AGENTS.md. Copy our section there too."
  [ "$(wc -c < AGENTS.md)" -le 32768 ] ||
    echo "warning  AGENTS.md is over 32 KB, and Codex may cut off the end, where our section is."
  [ -z "$(git check-ignore .handoff/README.md AGENTS.md "$claude")" ] ||
    echo "warning  .gitignore hides some of these files, so they will not reach other folders or computers."
  echo "note for this branch: $(note_path)"
}

cmd_status() {
  enter_repo || die "not a git project."
  local here_now wt="" branch="" line ref short note text shown=" "
  here_now="$(git rev-parse --show-toplevel)"
  echo "Folders:"
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) wt="${line#worktree }"; branch=detached ;;
      "branch "*) branch="${line#branch refs/heads/}" ;;
      "")
        [ -n "$wt" ] || continue
        note="$wt/.handoff/$(slug "$branch").md"
        printf -- '- %s  [%s]%s\n' "$wt" "$branch" "$([ "$wt" = "$here_now" ] && echo '  <- here')"
        if [ -f "$note" ]; then printf '    '; summary < "$note"; else echo "    no note"; fi
        shown="$shown$branch "
        wt=""
        ;;
    esac
  done < <(git worktree list --porcelain; echo)

  # Branches with a note but no folder here, such as work pushed from elsewhere.
  while IFS= read -r ref; do
    case "$ref" in
      refs/heads/*) short="${ref#refs/heads/}" ;;
      *) short="${ref#refs/remotes/*/}" ;;
    esac
    case "$shown" in *" $short "*) continue ;; esac
    text="$(git show "$ref:.handoff/$(slug "$short").md" 2>/dev/null)" || continue
    shown="$shown$short "
    printf -- '- branch only: %s\n    ' "$short"
    summary <<<"$text"
  done < <(git for-each-ref --sort=-committerdate --count=40 --format='%(refname)' refs/heads refs/remotes)
}

cmd_parallel() { # <agent> <task>
  enter_repo || die "not a git project."
  local agent="${1:-}" task="${2:-}" main branch dir
  case "$agent" in claude | codex) ;; *) die "usage: parallel <claude|codex> <task-name>" ;; esac
  [[ "$task" =~ ^[a-z0-9][a-z0-9-]{0,40}$ ]] || die "the task name must be short: a-z, 0-9 and '-' only."
  git cat-file -e HEAD:.handoff/README.md 2>/dev/null && git cat-file -e HEAD:AGENTS.md 2>/dev/null ||
    die "commit AGENTS.md, CLAUDE.md and .handoff first, or the new folder will not have the rules."
  branch="$agent/$task"
  main="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"
  dir="$(dirname "$main")/$(basename "$main")-$agent-$task"
  [ ! -e "$dir" ] || die "$dir already exists."
  ! git show-ref --verify --quiet "refs/heads/$branch" || die "branch $branch already exists."
  git worktree add -q -b "$branch" "$dir" || die "could not create the folder."
  [ -z "$(git status --porcelain)" ] ||
    echo "warning  this folder has uncommitted changes, and the new one does not include them."
  echo "folder: $dir"
  echo "branch: $branch"
  echo "note:   $dir/.handoff/$(slug "$branch").md"
}

# --- hooks: silent unless the project opted in ------------------------------

hook_guard() { enter_repo && [ -d .handoff ] || exit 0; state="$(state_dir)" || exit 0; note="$(note_path)"; }

hook_session_start() {
  local input
  input="$(cat)"
  hook_guard
  # After compaction we are mid-task, so keep counting from the old baseline.
  if ! grep -q '"source": *"compact"' <<<"$input"; then
    fingerprint > "$state/baseline"
    rm -f "$state/edits"
  fi
  echo "This project is shared between Claude Code and Codex. Follow 'Working with another agent' in AGENTS.md. Note for this branch: $note"
  if [ -f "$note" ]; then
    echo "It was last written by an agent and may be behind the code; check git status and git diff. Contents:"
    echo "---"
    head -c 6000 "$note"
    echo
    echo "---"
  else
    echo "It does not exist yet. Create it before the first file change, in the format of .handoff/README.md."
  fi
  cmd_status | head -c 3000
}

hook_edit() {
  local input count
  input="$(cat)"
  hook_guard
  # Editing a note counts as an update, not as work.
  if grep -qE '"(file_path|filePath)": *"[^"]*\.handoff[/\\]' <<<"$input"; then
    rm -f "$state/edits"
    exit 0
  fi
  if [ -f "$note" ] && [ "$note" -nt "$state/edits" ]; then rm -f "$state/edits"; fi
  echo x >> "$state/edits"
  count="$(wc -l < "$state/edits" | tr -d ' ')"
  if [ ! -f "$note" ] && [ "$count" = 1 ]; then
    context "There is no handoff note for this branch yet. Write it now, in the format of .handoff/README.md, so Codex can continue if you are cut off. The file is named after the branch, as AGENTS.md describes."
  elif [ $((count % REMIND_AFTER)) = 0 ]; then
    context "You have made $count file edits since the handoff note was updated. Update this branch's note now (Done, Next, Files), then carry on. A usage limit can cut you off without warning."
  fi
}

# Text passed here must not contain quotes, backslashes or newlines.
context() {
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$1"
}

hook_stop() {
  local input now
  input="$(cat)"
  hook_guard
  now="$(fingerprint)"
  if [ ! -f "$state/baseline" ]; then echo "$now" > "$state/baseline"; exit 0; fi
  [ "$now" != "$(cat "$state/baseline")" ] || exit 0
  if { [ -f "$note" ] && [ "$note" -nt "$state/baseline" ]; } ||
    grep -q '"stop_hook_active": *true' <<<"$input"; then
    echo "$now" > "$state/baseline"
    exit 0
  fi
  # Ask once. The next stop is let through either way.
  echo '{"decision":"block","reason":"The code changed but the handoff note for this branch did not. Update it (Status, Updated, Files, Done, Next) so Codex can continue from here, then finish. If the task is finished and you removed the note on purpose, leave it removed. Do not mention this to the user unless they ask."}'
}

hook_limit() {
  cat > /dev/null
  hook_guard
  [ -f "$note" ] || exit 0
  ! tail -n 1 "$note" | grep -q 'Claude was cut off here' || exit 0 # already marked
  ends_with_newline "$note" || echo >> "$note"
  printf '\n> %s: Claude was cut off here by a usage limit. The note may be behind the code: check git status and git diff, then continue. Remove this line once you have.\n' \
    "$(date '+%Y-%m-%d %H:%M')" >> "$note"
}

case "${1:-}" in
  init) cmd_init ;;
  status) cmd_status ;;
  parallel) shift; cmd_parallel "$@" ;;
  note-path) enter_repo || die "not a git project."; note_path ;;
  hook-session-start) hook_session_start ;;
  hook-edit) hook_edit ;;
  hook-stop) hook_stop ;;
  hook-limit) hook_limit ;;
  *) die "usage: handoff.sh init | status | parallel <claude|codex> <task> | note-path" ;;
esac
