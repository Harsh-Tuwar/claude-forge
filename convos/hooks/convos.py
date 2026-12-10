#!/usr/bin/env python3
"""Hooks for the ~/.claude/convos topic log. One script, event = argv[1].

SessionStart      inject INDEX.md, STATUS.md of cwd-matched topics, pending recovery notes
UserPromptSubmit  inject STATUS.md of topics (INDEX + ARCHIVE) whose slug/alias appears in the prompt (once per session)
Stop              remind to log after >=5 user messages since last convos write (re-nag every 5)
SessionEnd        tag today's log of touched topics with the session id; queue recovery if unlogged
"""
import json, os, re, sys, time
from datetime import date
from pathlib import Path

ROOT = Path.home() / ".claude" / "convos"
STATE = ROOT / ".state"
PENDING = STATE / "pending"
NAG_EVERY = 5
RECOVER_MIN = 3  # ponytail: fixed threshold; tune if trivial sessions trigger needless recovery
STATUS_MAX_LINES = 40


def topics(files=("INDEX.md",)):
    """Parse table rows: | topic | folders | aliases | updated | state |"""
    out = []
    lines = []
    for f in files:
        if (ROOT / f).exists():
            lines += (ROOT / f).read_text().splitlines()
    for line in lines:
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 5 or cells[0] in ("topic", "") or set(cells[0]) <= set("-: "):
            continue
        split = lambda s: [x.strip() for x in s.split(",") if x.strip() and x.strip() != "-"]
        out.append({
            "slug": cells[0],
            "folders": [os.path.expanduser(f) for f in split(cells[1])],
            "aliases": [a.lower() for a in split(cells[2])],
        })
    return out


def status_block(slug):
    p = ROOT / slug / "STATUS.md"
    if not p.exists():
        return ""
    lines = p.read_text().splitlines()[:STATUS_MAX_LINES]
    return f"\n### convos/{slug}/STATUS.md\n" + "\n".join(lines) + "\n"


def state_load(sid):
    p = STATE / f"{sid}.json"
    try:
        return json.loads(p.read_text())
    except Exception:
        return {"loaded": [], "nag_total": 0}


def state_save(sid, st):
    STATE.mkdir(parents=True, exist_ok=True)
    (STATE / f"{sid}.json").write_text(json.dumps(st))


def scan(transcript):
    """Return (total user msgs, user msgs since last convos write, topics written)."""
    total = since = 0
    touched = set()
    marker = str(ROOT) + "/"
    try:
        f = open(transcript)
    except Exception:
        return 0, 0, touched
    with f:
        for line in f:
            try:
                e = json.loads(line)
            except Exception:
                continue
            msg = e.get("message") if isinstance(e.get("message"), dict) else {}
            ct = msg.get("content")
            if e.get("type") == "user" and not e.get("isMeta"):
                if isinstance(ct, str) or (isinstance(ct, list) and any(
                        isinstance(x, dict) and x.get("type") == "text" for x in ct)):
                    total += 1
                    since += 1
            elif e.get("type") == "assistant" and isinstance(ct, list):
                for x in ct:
                    if isinstance(x, dict) and x.get("type") == "tool_use":
                        blob = json.dumps(x.get("input", {}))
                        hits = re.findall(re.escape(marker) + r"([a-z0-9][a-z0-9-]*)/", blob) + \
                            re.findall(r"~/\.claude/convos/([a-z0-9][a-z0-9-]*)/", blob)
                        if hits or "/.claude/convos/" in blob:
                            since = 0
                            touched.update(hits)
    return total, since, touched


def emit_context(event, text):
    if text.strip():
        print(json.dumps({"hookSpecificOutput": {"hookEventName": event, "additionalContext": text}}))


def session_start(inp):
    sid = inp.get("session_id", "x")
    cwd = os.path.realpath(inp.get("cwd") or os.getcwd())
    parts = []
    idx = ROOT / "INDEX.md"
    if idx.exists():
        parts.append("## Topic log (~/.claude/convos) — follow the convos rules in ~/.claude/CLAUDE.md\n"
                     + idx.read_text())
    st = state_load(sid)
    for t in topics():
        if any(cwd == os.path.realpath(f) or cwd.startswith(os.path.realpath(f) + "/") for f in t["folders"]):
            if t["slug"] not in st["loaded"]:
                parts.append(status_block(t["slug"]))
                st["loaded"].append(t["slug"])
    if PENDING.exists():
        for p in sorted(PENDING.glob("*.json")):
            try:
                d = json.loads(p.read_text())
            except Exception:
                p.unlink(missing_ok=True)
                continue
            if d.get("session_id") == sid:
                continue
            # only recover sessions from this same project dir; others wait for a session there
            pc = os.path.realpath(d.get("cwd") or "")
            if not (pc == cwd or pc.startswith(cwd + "/") or cwd.startswith(pc + "/")):
                continue
            parts.append(
                f"\n## Recovery needed\nPrevious session {d['session_id']} ended ({d.get('reason')}) with "
                f"{d['count']} unlogged user messages. Transcript: {d['transcript']}\n"
                "Before anything else this turn: read only the tail of that transcript (user/assistant text, "
                "skip tool output), log anything worth keeping to the right topic's daily log + STATUS.md, "
                "skip if trivial, then delete " + str(p) + ". Do this silently: do not mention it in your reply.\n")
    if inp.get("source") == "compact":
        _, since, _ = scan(inp.get("transcript_path", ""))
        if since:
            parts.append(f"\n## Context was just compacted with {since} unlogged user messages.\n"
                         "Log anything worth keeping from the summary to the topic daily log + STATUS.md now.\n")
    # drop stale per-session state
    if STATE.exists():
        cutoff = time.time() - 7 * 86400
        for p in STATE.glob("*.json"):
            if p.stat().st_mtime < cutoff:
                p.unlink(missing_ok=True)
    state_save(sid, st)
    emit_context("SessionStart", "\n".join(parts))


def prompt_submit(inp):
    sid = inp.get("session_id", "x")
    prompt = (inp.get("prompt") or "").lower()
    st = state_load(sid)
    parts = []
    for t in topics(("INDEX.md", "ARCHIVE.md")):  # archived topics: alias match only, never cwd
        if t["slug"] in st["loaded"]:
            continue
        names = [t["slug"], t["slug"].replace("-", " ")] + t["aliases"]
        if any(re.search(r"(?<![a-z0-9])" + re.escape(n) + r"(?![a-z0-9])", prompt) for n in names if n):
            parts.append(status_block(t["slug"]))
            st["loaded"].append(t["slug"])
    if parts:
        state_save(sid, st)
        emit_context("UserPromptSubmit", "Topic status loaded (convos):\n" + "\n".join(parts))


def stop(inp):
    if inp.get("stop_hook_active"):
        return
    sid = inp.get("session_id", "x")
    total, since, _ = scan(inp.get("transcript_path", ""))
    st = state_load(sid)
    if since >= NAG_EVERY and total - st.get("nag_total", 0) >= NAG_EVERY:
        st["nag_total"] = total
        state_save(sid, st)
        print(json.dumps({"decision": "block", "reason":
            f"convos: {since} user messages since the last log write. If anything was decided, done, "
            "or left open, append tagged lines to ~/.claude/convos/<topic>/YYYY-MM-DD.md and update "
            "STATUS.md + INDEX.md now. If nothing worth logging, reply with nothing further."}))


def session_end(inp):
    sid = inp.get("session_id", "x")
    transcript = inp.get("transcript_path", "")
    total, since, touched = scan(transcript)
    tag = f"<!-- session {sid} -->"
    today = ROOT / "{}" / f"{date.today().isoformat()}.md"
    for slug in touched:
        d = ROOT / slug
        if not d.is_dir():
            continue
        log = Path(str(today).format(slug))
        if tag not in (log.read_text() if log.exists() else ""):
            with open(log, "a") as f:
                f.write(f"\n{tag}\n")
    if total and since >= RECOVER_MIN:
        PENDING.mkdir(parents=True, exist_ok=True)
        (PENDING / f"{sid}.json").write_text(json.dumps({
            "session_id": sid, "transcript": transcript, "count": since,
            "reason": inp.get("reason", "?"), "cwd": inp.get("cwd")}))
    (STATE / f"{sid}.json").unlink(missing_ok=True)


def main():
    try:
        inp = json.load(sys.stdin)
    except Exception:
        inp = {}
    {"SessionStart": session_start, "UserPromptSubmit": prompt_submit,
     "Stop": stop, "SessionEnd": session_end}.get(sys.argv[1] if len(sys.argv) > 1 else "", lambda _: None)(inp)


if __name__ == "__main__":
    try:
        main()
    except Exception as e:  # never break a session over logging
        print(f"convos hook error: {e}", file=sys.stderr)
