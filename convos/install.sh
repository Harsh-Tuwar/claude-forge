#!/bin/sh
# Install the convos topic log for Claude Code on this machine. Safe to re-run.
set -e
REPO="$(cd "$(dirname "$0")" && pwd)"
C="$HOME/.claude"
mkdir -p "$C/hooks" "$C/convos"
ln -sf "$REPO/hooks/convos.py" "$C/hooks/convos.py"   # git pull updates the hook
[ -f "$C/convos/INDEX.md" ] || printf '# Convos index\nRules: ~/.claude/CLAUDE.md "Convos". Open <topic>/STATUS.md when a topic comes up; daily logs only when STATUS is not enough.\n\n| topic | folders | aliases | updated | state |\n|---|---|---|---|---|\n' > "$C/convos/INDEX.md"
LINE="@$REPO/CONVOS.md"                                # CLAUDE.md import: git pull updates the rules
touch "$C/CLAUDE.md"
# drop imports of CONVOS.md from an old repo path, then add the current one
grep -v '^@.*/CONVOS\.md$' "$C/CLAUDE.md" > "$C/CLAUDE.md.tmp" || true
mv "$C/CLAUDE.md.tmp" "$C/CLAUDE.md"
printf '%s\n' "$LINE" >> "$C/CLAUDE.md"
python3 - "$C/settings.json" <<'PY'
import json, os, sys
p = sys.argv[1]
s = json.load(open(p)) if os.path.exists(p) else {}
hooks = s.setdefault("hooks", {})
for ev in ("SessionStart", "UserPromptSubmit", "Stop", "SessionEnd"):
    cmd = f"python3 -I {os.path.expanduser('~')}/.claude/hooks/convos.py {ev}"
    arr = hooks.setdefault(ev, [])
    if not any(h.get("command") == cmd for a in arr for h in a.get("hooks", [])):
        arr.append({"hooks": [{"type": "command", "command": cmd, "timeout": 10}]})
if os.path.exists(p):
    os.replace(p, p + ".bak-convos-install")
json.dump(s, open(p, "w"), indent=2)
PY
echo "convos installed. Restart Claude Code."
