#!/bin/bash


# Get the directory in which this script lives.
script_dir=$(dirname "$(readlink -f "$0")")

write_files() {

    # Get a list of all files in this directory that start with a dot.
    files=$(find . -maxdepth 1 -type f -name ".*")

    # Add the contents of each dotfile to the corresponding file in the home directory.
    # Use a >> to append the contents rather than overwriting existing files.
    for file in $files; do
        name=$(basename "$file")
        echo "Creating symlink to $name in home directory."
        cat "$script_dir/$name" >> "$HOME/$name"
    done

    ln -sf "$script_dir/.claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
    mkdir -p "$HOME/.claude/skills"
    for skill in "$script_dir"/.claude/skills/*/; do
        ln -sfn "${skill%/}" "$HOME/.claude/skills/$(basename "$skill")"
    done

    mkdir -p "$HOME/.pi/agent/extensions"
    cp "$script_dir/.pi/agent/settings.json" "$HOME/.pi/agent/settings.json"
    # Ephemeral-only: local Mac shares settings.json via pi-link.sh and has no /workspaces/obsidian.
    # The extensions clone the issue-management and FPRM KBs on startup and expose them to Pi.
    # Paths missing from the obsidian checkout are skipped so Pi is not pointed at a missing file.
    python3 - "$HOME/.pi/agent/settings.json" <<'PY'
import json, os, sys
p = sys.argv[1]
plugins = "/workspaces/obsidian/.claude/plugins"
wanted = [
    f"{plugins}/issue-management/pi/issue-management.ts",
    f"{plugins}/first-party-risk-management/pi/first-party-risk-management.ts",
]
d = json.load(open(p))
d.pop("skills", None)
exts = d.setdefault("extensions", [])
for ext in wanted:
    if os.path.exists(ext) and ext not in exts:
        exts.append(ext)
json.dump(d, open(p, "w"), indent=2)
PY
    cp "$script_dir/.pi/agent/trust.json" "$HOME/.pi/agent/trust.json"
    cp "$script_dir/.pi/agent/mcp.json" "$HOME/.pi/agent/mcp.json"
    ln -sf "$script_dir/.pi/agent/AGENTS.md" "$HOME/.pi/agent/AGENTS.md"
    for ext in "$script_dir"/.pi/agent/extensions/*.ts; do
        [ -e "$ext" ] || continue
        ln -sfn "$ext" "$HOME/.pi/agent/extensions/$(basename "$ext")"
    done
}

cat "$script_dir/template.bashrc" >> "$HOME/.bashrc"
cat "$script_dir/.claude/settings.local.json" >> "$HOME/.claude/settings.local.json"
ln -sf "$HOME/.claude/settings.local.json" /workspaces/obsidian/.claude/settings.local.json

write_files

while read -r line; do
    echo "Installing package: $line"
    sudo apt-get install -y "$line"
done < pkglist

wget https://github.com/akinomyoga/ble.sh/releases/download/nightly/ble-nightly.tar.xz 
tar xvf ble-nightly.tar.xz
chmod +x ble-nightly/ble.sh
bash ble-nightly/ble.sh --install "$HOME/.local/share/"

bash "$HOME"/.local/share/blesh/ble.sh --update 

claude plugin marketplace add JuliusBrussee/caveman && claude plugin install caveman@caveman
npm install -g @caveman-ai/cli


just enable-claude-plugin issue-management

mkdir -p "$HOME/.config/caveman"
ln -sfn "$script_dir/.config/caveman/config.json" "$HOME/.config/caveman/config.json"
mkdir -p "$HOME/.config/pi-caveman"
ln -sfn "$script_dir/.config/pi-caveman/config.json" "$HOME/.config/pi-caveman/config.json"
caveman enable pi

if command -v pi >/dev/null 2>&1; then
    pi update --extensions --no-approve
fi
