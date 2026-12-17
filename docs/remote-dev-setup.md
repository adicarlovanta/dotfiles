# Remote dev setup: Pi + Ona (Gitpod) environments

Synthesized from the Pi sessions of 2026-12-16/17 (dotfiles sync, creating the `risk-codeowners-pi` env, driving Pi on it, connecting via the `bencalabrese-personal` SSH extension, and creating `Table Test thread 2`).

Items marked **[inferred]** were not directly verified in a session.

## Mental model

- **Local Mac**: your interactive Pi. Config comes from `~/dotfiles` via `pi-link.sh` (local only).
- **Ona env**: an ephemeral Linux box (user `vscode`, repo at `/workspaces/obsidian`) built from the Obsidian *project*. Config comes from `~/dotfiles/install.sh` (ephemeral only).
- **One settings file**: `.pi/agent/settings.json` is shared. `install.sh` copies it onto envs, and `pi-link.sh` symlinks it on this Mac. Env-only keys are injected by `install.sh` (currently `skills`), not stored in the file. The old `settings.local.json` is retired. Your old local edits are in `git stash` ("local pi config changes").
- **No MCP adapter**: `pi-mcp-adapter` was removed, so Pi's built-in MCP is used and no `-builtin:mcp` override is needed.
- **Two ways to drive an env**:
  1. `ona environment exec|ssh` from a local Pi (scripted, no persistent session).
  2. The `bencalabrese-personal` Pi package, which adds `remote_read/write/edit/bash` tools that run on the env named by `PI_SSH_WORKSPACE`.

## Blockers hit

### A. Dotfiles / Pi config sync

| # | Blocker | Symptom | Fix / workaround |
|---|---|---|---|
| 1 | Local vs ephemeral config conflict | `git push` rejected (remote ahead). Remote `settings.json` has `github-copilot`/`gemini-4-neon` and a `/workspaces/obsidian/...` skills path. Symlinking it locally would clobber ephemeral config. | **Resolved:** local and envs now share one `settings.json` (`pi-link.sh` symlinks it). Previously there were two files, and package adds drifted between them. Pi writes runtime keys (e.g. `lastChangelogVersion`) into the symlinked file, so expect noise in `git status`. |
| 2 | `install.sh` appends, not idempotent | `cat >>` duplicates content on rerun. | Run once per fresh env only. |
| 3 | macOS BSD `sed -i` | `sed: 1: ".pi/agent/settings.json": invalid command code .` | Use `sed -i ''`, or better the edit tool / `python3`. |
| 4 | `timeout` missing on macOS | `/bin/bash: timeout: command not found` | Use the tool `timeout` param, or `brew install coreutils` (`gtimeout`). |
| 5 | Package added but not loaded | After adding the SSH extension package, "connect to the Ona env" fell back to the `ona` CLI. `~/.pi/agent/extensions` only listed `clear.ts`/`exit.ts`, and MCP showed 0 servers. | Package extensions are not under `extensions/`. They live at `~/.pi/agent/git/github.com/VantaInc/bencalabrese-personal` (`package.json` → `pi.extensions: ./pi/extensions/ssh/ssh.ts`). The package must be in the **active** settings file (the cause when there were two files), be fetched (`pi update --extensions`), and Pi must be restarted. Verify by checking that `remote_bash` exists, not by listing `extensions/`. |
| 6 | pi-mcp-adapter vs built-in MCP | `Extension ... registers command /mcp, so built-in extension mcp was not loaded` | **Resolved:** `pi-mcp-adapter` removed from `settings.json`. Built-in MCP is used. If you re-add the adapter, also add `"extensions": ["-builtin:mcp"]`. |
| 7 | MCP project server blocked on env | `MCP: Project servers blocked: chrome-devtools (project server approval required)` | In non-interactive (`-p`) runs, set user-global `projectServers` to `"allow"`, or ignore if you don't need the MCP server. May behave differently now that the built-in MCP is used. **[inferred]** |
| 8 | Stale skills path | `skills` pointed at `/workspaces/obsidian/.claude/plugins/issue-management/skills`. That dir does not exist (the plugin ships no `skills/`), and the path leaked into the local config. | **Partly resolved:** the key moved out of `settings.json` into `install.sh`, which injects it on envs only. The path is unchanged and still points at the nonexistent dir. See blocker 17. The working location is the KB clone `/workspaces/issue-management-knowledge-base/.claude/skills`. |

### B. Creating and reaching the env (`ona` CLI)

| # | Blocker | Symptom | Fix / workaround |
|---|---|---|---|
| 9 | GitHub not linked in Ona | `ona env create ...` → `failed_precondition: missing authentication token for github.com` | Log into GitHub from the Ona web UI first (done in session). |
| 10 | Env class required | `Error: environment class is required` | `ona environment list-classes`. Class used: `01a18409-e58b-7c32-ab27-e91d5a0e812b`. Pass `--class-id`. |
| 11 | Repo URL not allowed | `creation of environments can only be done from a project as per your organization's policy` (hit in two sessions) | Create from a **project ID**, not a URL. Obsidian project: `01992fca-c2a8-74d0-92dc-c356e45266ce`. Find others with `ona project list`. |
| 12 | Can't create on a branch | `could not find branch for https://github.com/VantaInc/obsidian/tree/<branch>` | The branch isn't on origin (see blocker 21). Project envs start on `main`. Fetch/checkout the branch after creation. |
| 13 | `exec` arg syntax | `ona env exec -e $E "cmd"` → `no command specified` | Use `ona env exec <id> -- <cmd>`. |
| 14 | `exec` mangles quoting and stdin | `bash -lc "mkdir -p ~/..."` → `mkdir: missing operand`. Piping a file over stdin or `< file` created **0-byte** files. | Pass the command as **one string** after `--`. To ship a file, base64 it into that string: `ona env exec $E -- "echo $B | base64 -d > /path; chmod +x /path"`. Avoid `~`/`$HOME` expanding locally. Use absolute `/home/vscode/...`. |
| 15 | Slow start | Phase `starting` for ~90+ s | Poll `ona env get <id> | grep Phase`, or create with `--dont-wait` and loop. |
| 16 | `ona` CLI outdated | `new version available` warning | `brew upgrade ona`. |
| 17 | Issue-management plugin/skills missing | `create-pr`, `work-thread` etc. not found anywhere. `hooks/setup-kb.sh` → `fatal: not a git repository`. | The plugin is a *Claude* plugin in the repo and only clones the KB repo when run from inside it. `cd /workspaces/obsidian && bash .claude/plugins/issue-management/hooks/setup-kb.sh` (or `scripts/sync-kb.sh --repo-root /workspaces/obsidian`). Skills then live in `/workspaces/issue-management-knowledge-base/.claude/skills`. Launch Pi with `-e /workspaces/obsidian/.claude/plugins/issue-management/pi/issue-management.ts --skill /workspaces/issue-management-knowledge-base/.claude/skills`. `/work-thread` is not a slash command in a bare Pi. Follow `SKILL.md`/`references/loop.md`, or load the plugin as above. |

### C. Running Pi on the env

| # | Blocker | Symptom | Fix / workaround |
|---|---|---|---|
| 18 | `pi`/`node` not on PATH in exec shell | `which pi node npm git` printed nothing | `export PATH=/usr/local/share/nvm/versions/node/v24.23.0/bin:$PATH` (nvm path may change with the base image). |
| 19 | No model credentials on env | No `~/.pi/agent/auth.json`, no `ANTHROPIC_*`/`OPENAI_*` | Copy `~/.pi/agent/auth.json` (mode 600) via the base64 trick (blocker 14), with explicit approval each time. |
| 20 | Long Pi run, no visible output | `ona env exec` blocks and times out (CLI default 30 s) | Run detached: `(nohup /tmp/run.sh >/dev/null 2>&1 &)`, with `pi -p "$(cat /tmp/prompt.txt)" > /tmp/pi.log 2>&1; echo EXIT $? >> /tmp/pi.log`. Poll `tail /tmp/pi.log` and `grep EXIT`. Runs took ~10-15 min. |
| 21 | Work stranded on a dead/other env | New env is on `main`. The branch `adicarlovanta/enum-extract-cutover-vendor` and 3 "prepared" unit commits existed only in the old env. `git ls-remote` showed nothing. | Push the branch (and preservation branches) **before** tearing an env down or moving threads between envs. Always check `git log --branches --not --remotes` before deleting. |
| 22 | Pre-push hook fails on fresh env | Missing `@vanta/graphql-shared-custom-fields` | Run `just post-pull` once after the env starts. Don't bypass hooks. |
| 23 | `$BRANCH_PREFIX` unset | Pi fell back to `$GITHUB_USER` for branch names | Export `BRANCH_PREFIX=adicarlovanta` in the env shell profile (via `install.sh`/`template.bashrc`). |

### D. GitHub auth on the env

| # | Blocker | Symptom | Fix / workaround |
|---|---|---|---|
| 24 | `gh` not logged in (hit on **both** envs) | Branch pushes fine (git credential `oauth2` exists), but `gh pr create` / `gh api` fail: `To get started with GitHub CLI, please run: gh auth login`. No `GH_TOKEN`. | Per env: `nohup gh auth login --hostname github.com --git-protocol https --web --skip-ssh-key > /tmp/gh.log 2>&1 &`, read the one-time code from `/tmp/gh.log`, open https://github.com/login/device, authorize with VantaInc SSO. The clipboard warning (`No clipboard utilities available`) is harmless. Token is stored in plaintext in `~/.config/gh/hosts.yml`. Don't repurpose the git credential as `GH_TOKEN` without approving it. |
| 25 | Secret leak in logs | Pi ran `env | grep token` and printed an OpenAI-style auth JSON (`access_token`, `id_token`, `refresh_token`) from an env var | Never grep env for `token`/`key` unfiltered. Redact with `sed 's/=.*/=<set>/'`. **Rotate those tokens** (flagged, not confirmed rotated). |

### E. SSH extension (`remote_*` tools)

| # | Blocker | Symptom | Fix / workaround |
|---|---|---|---|
| 26 | Workspace fixed at launch | After creating a new env, `remote_*` still pointed at the old one | `PI_SSH_WORKSPACE=<env-id>.ona.environment pi`. Relaunch Pi per env. There is no in-session switching. |
| 27 | `<id>.ona.environment` host resolution | First direct `ssh` run added a known_hosts entry for `<id>.ona-runner-us-west-2.ilmalabs.dev:443` | **[inferred]** Needs `ona environment ssh-config` run once locally (per the CLI help) so `ssh <id>.ona.environment` resolves. |
| 28 | Teardown is ambiguous | `ona environment delete <id>` printed `Error: environment has unexpectedly stopped` while stopping | Confirm with `ona environment get <id>` / `ona env list`. Remote tools stop working after delete. Check for unpushed work first (blocker 21). |

## Setup guide

### One-time, local Mac

1. `brew install ona` (or `brew upgrade ona`), then `ona login`; check with `ona whoami` (org `vanta.com`).
2. Link the GitHub account inside Ona (web UI) so env creation can clone private repos (blocker 9).
3. `~/dotfiles/pi-link.sh` to symlink `settings.json`, `AGENTS.md`, extensions.
4. Confirm `settings.json` has the `git:github.com/VantaInc/bencalabrese-personal@main` package. Run `pi update --extensions`, then restart Pi.
5. `ona environment ssh-config` **[inferred]**.
6. Sanity check: `remote_bash hostname` works only when `PI_SSH_WORKSPACE` is set.

### Per env

```bash
# 1. create (project, class, name)
ona env create 01992fca-c2a8-74d0-92dc-c356e45266ce \
  --class-id 01a18409-e58b-7c32-ab27-e91d5a0e812b --name <name> --dont-wait
ona env get <name> | grep Phase          # wait for: running

# 2. first-boot fixups (single-string commands after `--`)
E=<env-id>
ona env exec $E -- "cd /workspaces/obsidian && just post-pull"
ona env exec $E -- "cd /workspaces/obsidian && bash .claude/plugins/issue-management/scripts/sync-kb.sh --repo-root /workspaces/obsidian"

# 3. GitHub auth (interactive, needs you in a browser)
ona env exec $E -- "(nohup gh auth login --hostname github.com --git-protocol https --web --skip-ssh-key > /tmp/gh.log 2>&1 < /dev/null &); sleep 8; cat /tmp/gh.log"
# open https://github.com/login/device, enter the code, authorize SSO, then:
ona env exec $E -- "gh auth status"

# 4. Pi credentials (only with explicit approval)
B=$(base64 < ~/.pi/agent/auth.json | tr -d '\n')
ona env exec $E -- "mkdir -p /home/vscode/.pi/agent; echo $B | base64 -d > /home/vscode/.pi/agent/auth.json; chmod 600 /home/vscode/.pi/agent/auth.json"

# 5. Either drive it with the SSH extension...
PI_SSH_WORKSPACE=$E.ona.environment pi
# ...or run Pi detached on the env (see blocker 20), with:
#   export PATH=/usr/local/share/nvm/versions/node/v24.23.0/bin:$PATH
#   pi -e /workspaces/obsidian/.claude/plugins/issue-management/pi/issue-management.ts \
#      --skill /workspaces/issue-management-knowledge-base/.claude/skills -p "$(cat /tmp/prompt.txt)"
```

### Before teardown

```bash
ona env ssh <id> -- "cd /workspaces/obsidian && git status -sb && git stash list && git log --branches --not --remotes --oneline"
# push anything listed, then:
ona env delete <id>; ona env list      # verify it is gone
```

## Suggested dotfiles follow-ups

- Point the env-only `skills` path in `install.sh` at the KB clone, or drop it (blocker 8). Consider a `projectServers` setting (blocker 7).
- Export `BRANCH_PREFIX` in `template.bashrc` (blocker 23).
- Delete `settings.local.json` and drop the stash once you're sure you don't need those edits (blocker 1).
- Make `install.sh` idempotent (`cat >>` duplicates on rerun).
- Add a small `ona-new.sh` helper wrapping the per-env steps above (blockers 10-15, 17, 22). `gh auth login` and the `auth.json` copy stay manual.

## Open items

- Slack webhook for thread notifications was not located (`references/notifying.md`).
- Whether the leaked tokens in blocker 25 were rotated.
- Whether `Table Test thread 2` (`01a28181-69d6-747a-a29e-b8758cd71985`) still has the 3 unpushed "prepared" unit branches reachable. They may only exist in old env `01a1efba-273b-7957-82df-c5bd5132c129`.
- Delete of `risk-codeowners-pi` (`01a280f9-292f-7235-a3ff-4f007bb99828`) was issued but not confirmed (blocker 28).
