# claude-convos

Cross-session topic log for Claude Code: an `INDEX.md` of topics, a short `STATUS.md` per topic, and append-only daily logs, kept in `~/.claude/convos/`. Hooks load the right STATUS at session start (by folder) and on each prompt (by alias), nag to log, and queue recovery for sessions that ended unlogged.

## Install

    git clone git@github.com:<you>/claude-convos.git ~/source/claude-convos
    ~/source/claude-convos/install.sh

The script:
- symlinks `hooks/convos.py` into `~/.claude/hooks/`
- adds `@<repo>/CONVOS.md` to `~/.claude/CLAUDE.md` (the rules)
- registers the four hooks in `~/.claude/settings.json` (backup: `settings.json.bak-convos-install`)
- creates an empty `~/.claude/convos/INDEX.md` if none exists

`git pull` updates the hook and the rules. Your logs (`~/.claude/convos/`) are not in this repo.
