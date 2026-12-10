## Skills not listed
Most skills are hidden from the skill list (`skillOverrides` in settings.json) to save context. If no listed skill fits a task (marketing, SEO, blog, ads, video, social, web pages, cloud, payments, infra, engineering, design, docs…):
1. `grep -n '^## ' ~/.claude/skills-index.md` to see the sections, then read only the matching section (e.g. `awk '/^## SEO$/{f=1;next} /^## /{f=0} f' ~/.claude/skills-index.md`). Never read the whole index.
2. Read the chosen skill's `SKILL.md` by path and follow it. Hidden skills can't be called with the Skill tool; `/name` still works for the user.
Applies to subagents too. The index is rebuilt at session start by `~/.claude/scripts/build-skills-index.py`.
