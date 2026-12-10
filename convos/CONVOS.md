## Convos (cross-session topic log)

Store: `~/.claude/convos/`
- `INDEX.md`: one row per topic: `| topic | folders | aliases | updated | state |`. Hooks read it (session start + topic matching on each prompt). Keep `state` ≤ ~10 words.
- `ARCHIVE.md`: same columns, for stale/done topics. Not injected at session start; its aliases still load STATUS on a prompt match. Move a row here when a topic goes quiet ~2 weeks or is done; move it back if it revives.
- Index hygiene: folders must be specific project dirs (never `/Users`, `~`, or a shared parent like `~/source/general`; use `-` when there is none). Aliases must be distinctive words, never common ones (resume, hooks, reels, metrics).
- `<topic>/STATUS.md`: ≤40 lines, OVERWRITTEN (not appended). Sections: Decisions (current truth), Open, Next, Key IDs/links.
- `<topic>/YYYY-MM-DD.md`: daily log, APPENDED.

Rules:
- Topic decides, not cwd. Log to the topic a discussion belongs to, wherever the session runs. No topic fits → create one (kebab-case slug), add an INDEX.md row with its folders and aliases, and tell the user in one line: "new topic: <slug>". Ambiguous → closest existing topic.
- Log as you go, during the session, not only at the end.
- Daily log format: one line per item, `- [decision|done|open|fact|user-pref] ...`. Add the "why" only on decisions. When a decision replaces an older one, note `(was X)`.
- Skip logging when nothing was decided, changed or left open (one-off questions, lookups).
- Whenever a topic's state changes: overwrite its STATUS.md and refresh its INDEX.md `updated` + `state`.
- STATUS.md `Next` is a handoff: the exact next action, what blocks it, and who owns it (user or Claude).
- Read the daily logs only when STATUS.md isn't enough.
- Hooks (`~/.claude/hooks/convos.py`) may inject a "Recovery needed" note (an earlier session ended or was /cleared with unlogged messages) or a "Context was just compacted" note. Handle that first: read only the tail of the named transcript, log what's worth keeping, delete the pending file.
- The SessionEnd hook adds `<!-- session <id> -->` to the daily log; `claude --resume <id>` reopens the full conversation.

