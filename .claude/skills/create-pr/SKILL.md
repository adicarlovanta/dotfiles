---
name: create-pr
description: Commit the current work, run Greptile review, fix findings until clean, then push and open a draft PR. Use when the user asks to create a PR, ship, or open a PR for the current changes.
---

# Create PR

Invoking this skill is the user's agreement to send the committed branch diff to
Greptile, as `greptile-code-review` requires.

## Steps

1. **Prepare.** Work on a branch named `$BRANCH_PREFIX/<name>` (fallback: `gh api user --jq .login`). Never commit on or push to the default branch. Format changed code files with `pnpm oxfmt --write`, run `pnpm eslint` on them, and run scoped `turbo typecheck`/tests per `AGENTS.md`.
2. **Commit.** Stage intentionally (`git status`, `git diff --staged`). Invoke the `caveman:caveman-commit` skill for the message. Add the `Co-Authored-By` agent trailer from the session's attribution instructions. Greptile reviews committed patches only, so nothing may stay uncommitted.
3. **Review.** Invoke the `greptile-code-review` skill. Use `--base <parent branch>` if the branch is stacked.
4. **Fix.** For each finding, verify it against the code. Fix valid findings. Do not fix a finding that is wrong: note it with a one-line reason and exclude it from the loop. Re-run the checks from step 1, then commit the fixes with `caveman:caveman-commit`.
5. **Repeat** steps 3-4 until Greptile reports no valid findings. Stop after 5 review rounds, or when a round returns the same findings that were already fixed or rejected, and report what remains to the user instead of pushing.
6. **Push and open PR.** Follow the `commit-and-pr` skill: plain `git push -u origin HEAD`, create the PR as a **draft**, fill every section of `.github/pull_request_template.md`, add a `security-risk-*` label, end the description with the PR attribution line. Mention in the description any rejected Greptile findings.
7. **Report.** Give the PR URL, the number of review rounds, and any rejected findings.

## Guardrails

- If Greptile reports an authorization issue, stop and tell the user: "Please reach out to the AI DX team in the `#ai-coding-tools` channel on Slack."
- Never use `--admin`, never bypass hooks, never mark the PR ready for review or merge it.
- Do not suppress lint, typecheck, or test failures to get clean.
