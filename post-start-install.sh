#!/bin/bash
# Ona post-start hook (runs after obsidian's post-start.sh, including the EFS mount).
# Having this file replaces obsidian's default EFS hook, so run that first, then
# persist Pi login credentials on EFS.
set -uo pipefail

[[ -n "${EFS_MOUNT_POINT:-}" ]] || { echo "EFS_MOUNT_POINT not set; skipping EFS setup"; exit 0; }
mountpoint -q "$EFS_MOUNT_POINT" || { echo "$EFS_MOUNT_POINT not mounted; skipping EFS setup"; exit 0; }

default_hook=/workspaces/obsidian/.devcontainer/bin/default-post-install-efs-hook
if [[ -x "$default_hook" ]]; then
  "$default_hook" || echo "WARNING: default EFS hook exited $?"
fi

# Only auth.json is shared, not all of ~/.pi: the rest holds per-instance state
# (sessions, settings, packages) that concurrent environments should not share.
efs_pi="$EFS_MOUNT_POINT/.pi/agent"
mkdir -p "$efs_pi" "$HOME/.pi/agent"
# A real local auth.json is the freshest login; move it to EFS unless EFS already has one.
if [[ -f "$HOME/.pi/agent/auth.json" && ! -L "$HOME/.pi/agent/auth.json" ]]; then
  mv -n "$HOME/.pi/agent/auth.json" "$efs_pi/auth.json"
  rm -f "$HOME/.pi/agent/auth.json"
fi
[[ -e "$efs_pi/auth.json" ]] || echo "{}" > "$efs_pi/auth.json"
chmod 600 "$efs_pi/auth.json"
ln -sfn "$efs_pi/auth.json" "$HOME/.pi/agent/auth.json"
echo "Pi auth.json -> $efs_pi/auth.json"
