# dotfiles

My dotfiles for macOS (Apple Silicon and Intel) and Linux. Each top-level
directory is a stow module managed by [dot](https://github.com/AugustDG/dot).

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/AugustDG/dotfiles/master/install.sh | bash
```

This installs `dot` and runs `dot init AugustDG/dotfiles --dir ~/projects/dotfiles`.
Init installs Homebrew and the packages in `dot.toml`, logs in to GitHub, sets
zsh as the login shell, backs up conflicting files, then opens the module
picker.

See the [dot README](https://github.com/AugustDG/dot#commands) for every
command.

## Modules

```
zsh/       → ~/.zshenv, ~/.zprofile, ~/.zshrc, ~/.zsh/completions
git/       → ~/.gitconfig
agents/    → ~/.agents, ~/.claude, ~/.codex, ~/AGENTS.md, ~/CODING.md
pi/        → ~/.pi/agent/{settings, keybindings, themes, mcp config, extensions}
atuin/     → ~/.config/atuin
nvim/      → ~/.config/nvim      (submodule AugustDG/nvim-config)
tmux/      → ~/.config/tmux      (submodule AugustDG/tmux-config)
yazi/      → ~/.config/yazi      (submodule AugustDG/yazi-config)
zed/       → ~/.config/zed       (submodule AugustDG/zed-config)
ws/        → ~/.config/ws        (installs the ws binary from AugustDG/ws; projects/ is private submodule AugustDG/ws-projects)
alacritty/ → ~/.config/alacritty (macOS only)
i3/        → ~/.i3, ~/.config/dunst   (submodule AugustDG/i3-config, Linux only)
```

## Machine-local secrets

Two untracked files hold what differs per machine. The zsh module's hook
creates them on first link:

- `~/.zprofile.local`, sourced from `.zprofile`: exports and secrets (e.g.
  `CLOUD_PAT`).
- `~/.zshrc.local`, sourced from `.zshrc`: aliases and functions.

The `pi` module tracks portable settings and extension sources. It leaves out
`auth.json`, sessions, session-message runtime data, model caches, and
extension `node_modules`.
