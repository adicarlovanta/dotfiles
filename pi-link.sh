#!/bin/bash
# Local-only: symlink pi config into this repo. Not used by install.sh (ephemeral envs).
set -e
repo_dir=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$HOME/.pi/agent/extensions"
ln -sf "$repo_dir/.pi/agent/settings.json" "$HOME/.pi/agent/settings.json"
ln -sf "$repo_dir/.pi/agent/AGENTS.md" "$HOME/.pi/agent/AGENTS.md"
ln -sf "$repo_dir/.pi/agent/mcp.json" "$HOME/.pi/agent/mcp.json"
for ext in "$repo_dir"/.pi/agent/extensions/*.ts; do
    [ -e "$ext" ] || continue
    ln -sfn "$ext" "$HOME/.pi/agent/extensions/$(basename "$ext")"
done
echo "Linked pi config."
