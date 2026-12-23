#!/usr/bin/env bash
# Runs the plugin script against throwaway git projects.
set -u
script="$(cd "$(dirname "$0")/.." && pwd)/scripts/handoff.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
unset HANDOFF_REMIND_AFTER
fails=0 n=0

ok() { # description, command...
  local what="$1"; shift; n=$((n + 1))
  if "$@" > /dev/null 2>&1; then echo "ok   $what"; else echo "FAIL $what"; fails=$((fails + 1)); fi
}
no() { ! "$@"; }
has() { grep -qF -- "$2" <<<"$1"; }
empty() { [ -z "$1" ]; }
json() { python3 -m json.tool <<<"$1" || node -e 'JSON.parse(process.argv[1])' "$1"; }
h() { bash "$script" "$@"; }
new() { mkdir -p "$work/$1" && cd "$work/$1" && git init -q -b main . && echo a > a.txt && git add -A && git commit -qm first; }
edit() { h hook-edit <<<"{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$1\"}}"; }
stop() { h hook-stop <<<"{\"stop_hook_active\":${1:-false}}"; }
start() { h hook-session-start <<<"{\"source\":\"${1:-startup}\"}"; }

echo "# init"
new "with space"
h init > /dev/null
ok "creates the three files" test -f AGENTS.md -a -f CLAUDE.md -a -f .handoff/README.md
ok "CLAUDE.md loads AGENTS.md" grep -qx '@AGENTS.md' CLAUDE.md
git add -A; git commit -qm setup; h init > /dev/null
ok "a second run changes nothing" test -z "$(git status --porcelain)"

new existing
printf 'my agents rules' > AGENTS.md; printf 'my claude rules' > CLAUDE.md
h init > /dev/null
ok "keeps AGENTS.md text" test "$(head -1 AGENTS.md)" = "my agents rules"
ok "keeps CLAUDE.md text" test "$(head -1 CLAUDE.md)" = "my claude rules"
ok "adds the import" grep -qx '@AGENTS.md' CLAUDE.md
sed -i.bak 's/^## Working with another agent/## Old title/' AGENTS.md; echo "text after" >> AGENTS.md
h init > /dev/null
ok "refreshes only our section" test "$(grep -c 'Old title' AGENTS.md)" = 0 -a "$(tail -1 AGENTS.md)" = "text after" -a "$(head -1 AGENTS.md)" = "my agents rules"
sed -i.bak '/handoff:end/d' AGENTS.md; before="$(cat AGENTS.md)"
ok "refuses damaged markers" no h init
ok "and leaves the file alone" test "$before" = "$(cat AGENTS.md)"

new dotclaude
mkdir .claude; echo rules > .claude/CLAUDE.md; h init > /dev/null
ok "uses .claude/CLAUDE.md when that is the one" test ! -e CLAUDE.md -a "$(tail -1 .claude/CLAUDE.md)" = "@../AGENTS.md"
new ignored
echo '.*' > .gitignore
ok "warns when .gitignore hides the notes" has "$(h init 2>&1)" "warning  .gitignore"
new linked
echo rules > AGENTS.md
if ln -s AGENTS.md CLAUDE.md && [ -L CLAUDE.md ]; then
  h init > /dev/null
  ok "does not import a file into itself" no grep -qx '@AGENTS.md' AGENTS.md
fi

echo "# hooks"
new quiet
ok "silent without .handoff" empty "$(start; edit a.txt; echo b > a.txt; stop; h hook-limit <<<'{}')"
ok "and creates nothing" test ! -e .handoff

new hooks
h init > /dev/null; git add -A; git commit -qm setup; git checkout -qb claude/login
out="$(start)"; ok "session start names the note" has "$out" ".handoff/claude-login.md"
ok "no changes, no nagging" empty "$(stop)"
out="$(edit a.txt)"; ok "first edit asks for a note" has "$out" "no handoff note"; ok "as valid JSON" json "$out"
echo change > a.txt
out="$(stop)"; ok "stop asks for the note" has "$out" '"block"'; ok "as valid JSON" json "$out"
ok "but only once" empty "$(stop true)"
ok "and stays quiet afterwards" empty "$(stop)"
sleep 1; echo change2 > a.txt
printf '# Login page\n\n- Owner: Claude\n- Status: working\n- Updated: now\n- Files: a.txt\n' > .handoff/claude-login.md
ok "note edit is not counted" empty "$(edit "C:\\\\x\\\\.handoff\\\\claude-login.md")"
ok "a fresh note lets it stop" empty "$(stop)"
out=""; for i in 1 2 3 4 5 6 7; do out="$out$(edit a.txt)"; done
ok "quiet for 7 edits" empty "$out"
ok "reminds at the 8th" has "$(edit a.txt)" "8 file edits"
start compact > /dev/null; echo change3 > a.txt
ok "compaction does not hide stale work" has "$(stop)" '"block"'
h hook-limit <<<'{}'; h hook-limit <<<'{}'
ok "a usage limit is marked once" test "$(grep -c 'cut off here' .handoff/claude-login.md)" = 1
ok "next session sees it" has "$(start)" "cut off here"

echo "# parallel"
new par
h init > /dev/null
ok "refuses before the setup is committed" no h parallel codex search
git add -A; git commit -qm setup
ok "refuses unsafe names" no h parallel codex '../x'
ok "creates the folder" h parallel codex search
ok "with the rules in it" test -f ../par-codex-search/AGENTS.md
printf '# Search\n\n- Owner: Codex\n- Status: working\n- Files: s.txt\n' > ../par-codex-search/.handoff/codex-search.md
git checkout -qb claude/login
printf '# Login\n\n- Owner: Claude\n- Status: working\n- Files: a.txt\n' > .handoff/claude-login.md
out="$(h status)"
ok "status shows both" has "$out" "task: Search"; ok "status shows both (2)" has "$out" "task: Login"
echo l >> a.txt; git add -A; git commit -qm login
(cd ../par-codex-search && echo s > s.txt && git add -A && git commit -qm search)
ok "both branches merge cleanly" git -c advice.detachedHead=false merge -q --no-edit codex/search
git checkout -q main; git worktree remove --force ../par-codex-search
ok "status finds work with no folder" has "$(h status)" "branch only: codex/search"

echo; echo "$((n - fails)) of $n passed"
[ "$fails" = 0 ]
