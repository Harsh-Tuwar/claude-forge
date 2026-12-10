#!/bin/sh
# Install the skill diet for Claude Code on this machine. Safe to re-run.
set -e
REPO="$(cd "$(dirname "$0")" && pwd)"
C="$HOME/.claude"
mkdir -p "$C/scripts"
B="$C/scripts/build-skills-index.py"
[ -f "$B" ] && [ ! -L "$B" ] && mv "$B" "$B.bak-forge"
ln -sf "$REPO/build-skills-index.py" "$B"                 # git pull updates it
touch "$C/CLAUDE.md"                                        # rules via @import; drop imports from an old path
grep -v '^@.*/SKILLDIET\.md$' "$C/CLAUDE.md" > "$C/CLAUDE.md.tmp" || true
mv "$C/CLAUDE.md.tmp" "$C/CLAUDE.md"
printf '%s\n' "@$REPO/SKILLDIET.md" >> "$C/CLAUDE.md"
python3 - "$C/settings.json" "$REPO" "$B" <<'PY'
import json, os, sys
p, repo, b = sys.argv[1:]
s = json.load(open(p)) if os.path.exists(p) else {}
before = json.dumps(s, sort_keys=True)
lines = lambda f: [l.strip() for l in open(os.path.join(repo, f)) if l.strip() and not l.startswith("#")]
ov = s.setdefault("skillOverrides", {})
for n in lines("hidden-skills.txt"):
    ov.setdefault(n, "user-invocable-only")              # never overrides a choice made on this machine
ep = s.setdefault("enabledPlugins", {})
for n in lines("plugins-off.txt"):
    ep.setdefault(n, False)
cmd = f"python3 -I {b} >/dev/null 2>&1"
arr = s.setdefault("hooks", {}).setdefault("SessionStart", [])
if not any(h.get("command") == cmd for a in arr for h in a.get("hooks", [])):
    arr.append({"hooks": [{"type": "command", "command": cmd, "timeout": 10}]})
if json.dumps(s, sort_keys=True) != before:
    if os.path.exists(p):
        os.replace(p, p + ".bak-skilldiet-install")
    json.dump(s, open(p, "w"), indent=2)
PY
python3 -I "$B" --test >/dev/null && python3 -I "$B" >/dev/null 2>&1 || echo "note: index build failed (plugins not installed yet?); it retries at every session start"
echo "skill-diet installed. Restart Claude Code."
