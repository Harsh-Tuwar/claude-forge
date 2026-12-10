# claude-forge

Portable Claude Code setup. Each top-level folder is a module with its own `install.sh`. Everything installs into `~/.claude/` (or `$HOME/.claude`), is safe to re-run, and backs up anything it replaces.

## Modules

| module | what it does |
|---|---|
| [convos](convos/) | Cross-session topic log: INDEX of topics, short STATUS per topic, daily logs, hooks that load context and nag to log |
| [statusline](statusline/) | Calm, zero-subprocess status line: model, effort, folder + branch, context bar, plan limits |
| [skill-diet](skill-diet/) | Hides rarely used skills from Claude's list to save context; a generated index lets Claude still find and use them |

## For agents: set this up on a new machine

Follow these steps in order. Do not skip the verification.

**1. Requirements.** Check each; stop and tell the user if one is missing.

    command -v git bash python3

macOS or Linux. Claude Code must already be installed (`~/.claude/` exists, or will be created).

**2. Clone** to `~/source/claude-forge`. The install creates symlinks into this folder, so it must stay where it is cloned.

    git clone <this repo's URL> ~/source/claude-forge

If the folder already exists, `git -C ~/source/claude-forge pull` instead.

**3. Install all modules.**

    ~/source/claude-forge/install.sh

It prints `== <module>` and `<module> installed.` for each. Any other output or a non-zero exit is a failure: stop and report it.

**4. Verify.** Every line must print as described.

    ls -l ~/.claude/hooks/convos.py ~/.claude/hooks/statusline.sh ~/.claude/scripts/build-skills-index.py   # all: symlinks into ~/source/claude-forge
    python3 -I ~/.claude/scripts/build-skills-index.py --test && grep -c '^## ' ~/.claude/skills-index.md   # ok, then a section count > 1
    grep -nE 'claude-forge/(convos/CONVOS|skill-diet/SKILLDIET).md' ~/.claude/CLAUDE.md   # exactly two @import lines
    python3 -c "import json,os;s=json.load(open(os.path.expanduser('~/.claude/settings.json')));print(s['statusLine']['command']);print(sorted(e for e,a in s['hooks'].items() if any('convos.py' in h['command'] for x in a for h in x['hooks'])))"
                                                                     # bash .../statusline.sh, then [SessionEnd, SessionStart, Stop, UserPromptSubmit]
    echo '{"model":{"display_name":"Test"}}' | bash ~/.claude/hooks/statusline.sh; echo   # prints "Test · <folder> ..."

**5. Tell the user** to restart Claude Code. Report which modules installed and any backups created.

### What the install changes

| file | change | backup |
|---|---|---|
| `~/.claude/hooks/convos.py`, `~/.claude/hooks/statusline.sh` | symlinks into this repo | an existing real `statusline.sh` -> `statusline.sh.bak-forge` |
| `~/.claude/CLAUDE.md` | appends `@<repo>/convos/CONVOS.md` (rules), replacing any older import of `CONVOS.md` | none (one line) |
| `~/.claude/settings.json` | adds 4 convos hooks, sets `statusLine` | `settings.json.bak-convos-install`, `settings.json.bak-statusline-install` |
| `~/.claude/scripts/build-skills-index.py` | symlink into this repo; writes `~/.claude/skills-index.md` at session start | existing real file -> `.bak-forge` |
| `~/.claude/CLAUDE.md` (skill-diet) | appends `@<repo>/skill-diet/SKILLDIET.md` | none |
| `~/.claude/settings.json` (skill-diet) | adds `skillOverrides` + plugins-off entries (never overrides existing), SessionStart index hook | `settings.json.bak-skilldiet-install` |
| `~/.claude/convos/INDEX.md` | created empty if missing; never overwritten | - |

Existing settings, hooks and CLAUDE.md content are kept. Re-running adds no duplicates.

### Undo

Restore `~/.claude/settings.json` from the oldest `.bak-*-install` file, delete the `@.../claude-forge/...` lines from `~/.claude/CLAUDE.md`, remove the symlinks in `~/.claude/hooks/` and `~/.claude/scripts/`, and rename any `*.bak-forge` file back.

## Updating

    git -C ~/source/claude-forge pull

Hooks, rules and status line update immediately (symlinks + @import). Re-run `install.sh` only when a new module was added.

## Adding a module

1. Create `<module>/` with an `install.sh` that is idempotent, symlinks files into `~/.claude/` rather than copying, and backs up anything it replaces.
2. Add a `<module>/README.md` and a row to the Modules table above, and extend the Verify step.
3. Never commit personal data: no logs, memory, API keys, emails, or machine-specific paths. Check before pushing:

        grep -rniE '/Users/|/home/|@[a-z0-9.-]+\.(com|ca|io|app)|api[_-]?key|token|secret' --exclude-dir=.git .
