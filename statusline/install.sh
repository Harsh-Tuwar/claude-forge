#!/bin/sh
# Install the status line for Claude Code on this machine. Safe to re-run.
set -e
REPO="$(cd "$(dirname "$0")" && pwd)"
C="$HOME/.claude"
mkdir -p "$C/hooks"
T="$C/hooks/statusline.sh"
[ -f "$T" ] && [ ! -L "$T" ] && mv "$T" "$T.bak-forge"   # keep a hand-made one
ln -sf "$REPO/statusline.sh" "$T"                          # git pull updates it
python3 - "$C/settings.json" "$T" <<'PY'
import json, os, sys
p, t = sys.argv[1], sys.argv[2]
s = json.load(open(p)) if os.path.exists(p) else {}
want = {"type": "command", "command": f"bash {t}", "padding": 0}
if s.get("statusLine") != want:
    if os.path.exists(p):
        os.replace(p, p + ".bak-statusline-install")
    s["statusLine"] = want
    json.dump(s, open(p, "w"), indent=2)
PY
echo "statusline installed. Restart Claude Code."
