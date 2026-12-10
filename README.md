# claude-forge

My Claude Code setup, portable across machines. Each folder is a module with its own `install.sh`.

## Install everything

    git clone git@github.com:<you>/claude-forge.git ~/source/claude-forge
    ~/source/claude-forge/install.sh

Then restart Claude Code. `git pull` picks up changes; re-run `install.sh` when a module is added.

## Modules

| module | what it does |
|---|---|
| [convos](convos/) | Cross-session topic log: INDEX of topics, short STATUS per topic, daily logs, hooks that load context and nag to log |
| [statusline](statusline/) | Calm, zero-subprocess status line: model, effort, folder + branch, context bar, plan limits |
