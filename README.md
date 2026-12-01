# claude-session-restore

Reopen your named Claude Code sessions — same name, same conversation — automatically after a reboot.

If you run several long-lived Claude Code sessions per project (e.g. `PM`, `OPS`, `QA`), a reboot normally leaves you with empty terminals and lost context. This kit pins each session to a fixed ID and lets your IDE reopen them when the folder opens.

재부팅한 뒤에도 프로젝트별로 이름 붙인 Claude Code 세션(PM, OPS 등)을 **같은 이름·같은 대화**로 자동으로 다시 엽니다.

## What it does

- Pins each named session to an ID stored in `<project>/.claude/role_sessions/<name>.uuid`.
- On folder open, runs `claude --resume <id> -n <name>` (or starts a new session with that ID the first time).
- Skips sessions that are already running, so you never get duplicates.
- Spaces session starts 15 s apart (shared lock), so ten sessions don't hit your CPU and memory at the same moment after boot.

## Install

```sh
mkdir -p ~/.claude/bin
cp role_terminal.sh ~/.claude/bin/
chmod +x ~/.claude/bin/role_terminal.sh
```

1. Copy `examples/tasks.json` to `<project>/.vscode/tasks.json` and edit the session names.
   Arguments: `role_terminal.sh <name> [model|-] [effort|-]`.
2. In VS Code (or a VS Code–based IDE) settings, set `"task.allowAutomaticTasks": "on"`.
3. Optional: make the IDE open at login so it restores its windows — see `examples/com.example.open-ide-at-login.plist`.

Add `.claude/role_sessions/` to your project's `.gitignore` if you don't want to commit session IDs.

## Tips / 알아 둘 점

- **Don't use `presentation.group`** in tasks.json. Tasks with the same group open as split panes inside one terminal instead of separate tabs.
- If you start a fresh conversation under a session name, update its `.uuid` file, or the old conversation will be restored.
- Change the spacing with `CLAUDE_RESTORE_GAP=30`.
- Tested on macOS with zsh. It relies on `uuidgen`, `pgrep`, and Claude Code's `--resume`, `--session-id`, `-n` flags.

## Limits

- The transcript path check assumes Claude Code's current layout: `~/.claude/projects/<cwd with non-alphanumerics replaced by '-'>/<id>.jsonl`. If that changes, the script cannot find the transcript and will try to start a new session with the same ID (which Claude Code may refuse). Update `PROJ_DIR` in the script if needed.
- Not affiliated with Anthropic.

## License

MIT
