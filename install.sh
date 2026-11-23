#!/usr/bin/env bash
# Sets up this machine from AugustDG/dotfiles: installs the dot CLI
# (github.com/AugustDG/dot) and runs `dot init` against this repo.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/AugustDG/dotfiles/master/install.sh | bash

set -euo pipefail

curl -fsSL https://raw.githubusercontent.com/AugustDG/dot/main/install.sh |
  bash -s -- AugustDG/dotfiles --dir "$HOME/projects/dotfiles"
