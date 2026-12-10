# statusline

    Opus 5.5 medium · claude-forge (main) · ━━━━────── 145k 36% · 5h 7% · 7d 34%

Calm by default, for long sessions:
- Default text color for what you read (model, folder); gray (256-color 243, 4.5:1 on white) for the rest.
- Color only as a warning: amber at 50%, red at 70%, on the context bar and the 5-hour / 7-day plan limits.
- Thin line bar, no bold, no emoji. Left-aligned, so nothing wraps on resize.
- Mode badges appear only when not the default: `ultracave`, `megacave`, `caveman off`, `ponytail lite`, `ponytail ultra`.

Shows: model, effort (+ `fast`), folder and git branch (read from `.git/HEAD`, worktrees ok, no `git` call), context bar + tokens + %, plan usage limits.

Fast: bash builtins only, no `jq`/`sed`/`awk`/`git` and no subprocesses (~8 ms a redraw), bash 3.2 (macOS) safe. Flag files are read safely: symlinks refused, contents whitelisted.

Install: `./install.sh` (symlinks to `~/.claude/hooks/statusline.sh`, sets `statusLine` in `settings.json`; an existing non-symlink script is kept as `statusline.sh.bak-forge`).
