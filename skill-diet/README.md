# skill-diet

Keeps Claude's skill list small so it doesn't eat context, without losing any skill.

- `hidden-skills.txt`: skills set to `user-invocable-only` in `skillOverrides`. Their files stay, `/name` still works for you, but Claude doesn't get them in its list.
- `plugins-off.txt`: plugins switched off in `enabledPlugins`.
- `build-skills-index.py`: writes `~/.claude/skills-index.md`, every skill (personal + plugin) with a one-line description and its `SKILL.md` path, grouped by domain. Runs at every session start. `--test` self-checks.
- `SKILLDIET.md`: the rule (imported into `~/.claude/CLAUDE.md`) telling Claude to search the index by section when no listed skill fits, then read that `SKILL.md`.

Install: `./install.sh`. Adds entries only: anything already set on this machine (an override, a plugin you turned on) is kept. Backs up `settings.json` to `settings.json.bak-skilldiet-install` when it changes; an existing real builder script is kept as `build-skills-index.py.bak-forge`.

Change the diet: edit `hidden-skills.txt` / `plugins-off.txt`, commit, re-run `install.sh`. Removing a line does not un-hide on machines already installed; delete it from `skillOverrides` there.

Limits: `skillOverrides` doesn't affect plugin skills, and org-provided skill packs can only be removed in claude.ai.
