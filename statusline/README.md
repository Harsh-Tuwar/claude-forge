# statusline

    [CAVEMAN] [PONYTAIL]                                   62k/200k (31%)

Badges for the caveman and ponytail plugin modes on the left; context tokens used / window and % on the right, green under 50%, yellow under 80%, red above.

Built for speed: one bash script, builtins only, no `jq`/`sed`/`awk` and no subprocesses on the normal path (~5 ms a redraw). bash 3.2 (macOS) safe. Flag files are read safely: symlinks refused, contents whitelisted, so a flag can't inject terminal escapes.

Install: `./install.sh` (symlinks to `~/.claude/hooks/statusline.sh`, sets `statusLine` in `settings.json`; an existing non-symlink script is kept as `statusline.sh.bak-forge`).
