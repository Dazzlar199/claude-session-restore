#!/bin/zsh
# claude-session-restore: reopen a *named* Claude Code session in the same conversation.
# 이름 붙은 Claude Code 세션을 같은 대화로 다시 여는 스크립트.
#
# Usage (run from the project root, usually via .vscode/tasks.json "runOn": "folderOpen"):
#   role_terminal.sh <name> [model|-] [effort|-]
#
# - The session ID is pinned in <project>/.claude/role_sessions/<name>.uuid.
#   If a transcript for that ID exists, `claude --resume <id>`; otherwise start a new session with that ID.
# - If the same session is already running, do nothing (no duplicate terminals).
# - After a reboot many sessions start at once; a shared lock spaces session starts GAP seconds apart.
NAME=$1; MODEL=${2:--}; EFFORT=${3:--}
[ -z "$NAME" ] && { echo "usage: $0 <name> [model|-] [effort|-]"; exit 2; }
GAP=${CLAUDE_RESTORE_GAP:-15}
UUID_FILE=".claude/role_sessions/$NAME.uuid"
mkdir -p .claude/role_sessions
[ -f "$UUID_FILE" ] || uuidgen | tr 'A-Z' 'a-z' > "$UUID_FILE"
SID=$(cat "$UUID_FILE")

alive_sid() {
  # running with the ID on its command line
  pgrep -f "claude.*$SID" >/dev/null && return 0
  # or started as plain `claude` and later resumed: check ~/.claude/sessions/<pid>.json
  for f in ~/.claude/sessions/*.json(N); do
    grep -q "\"sessionId\": *\"$SID\"" "$f" && kill -0 "${${f:t}%.json}" 2>/dev/null && return 0
  done
  return 1
}
if alive_sid; then
  echo "$NAME ($SID) is already running in another terminal. Not opening again."; exit 0
fi

# Stagger: wait until the shared "next start allowed" time.
SLOT=${TMPDIR:-/tmp}/claude_role_slot
LOCK=$SLOT.lock
while ! mkdir "$LOCK" 2>/dev/null; do sleep 0.3; done
now=$(date +%s); next=$(cat "$SLOT" 2>/dev/null || echo 0); [ "$next" -lt "$now" ] && next=$now
echo $((next + GAP)) > "$SLOT"; rmdir "$LOCK"
wait=$((next - now)); [ $wait -gt 0 ] && { echo "$NAME: starting in ${wait}s to spread load."; sleep $wait; }

ARGS=(-n "$NAME")
[ "$MODEL" != "-" ] && ARGS+=(--model "$MODEL")
[ "$EFFORT" != "-" ] && ARGS+=(--effort "$EFFORT")
# Claude Code stores transcripts in ~/.claude/projects/<cwd with non-alphanumerics replaced by '-'>/<id>.jsonl
PROJ_DIR="$HOME/.claude/projects/$(pwd | sed 's#[^A-Za-z0-9]#-#g')"
if [ -f "$PROJ_DIR/$SID.jsonl" ]; then
  exec claude --resume "$SID" "${ARGS[@]}"
else
  exec claude --session-id "$SID" "${ARGS[@]}"
fi
