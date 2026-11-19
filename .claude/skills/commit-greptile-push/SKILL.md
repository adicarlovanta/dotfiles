---
name: commit-greptile-push
description: Commit the current work with caveman-commit, run Greptile on the committed branch, fix findings and recommit until clean, then push. Use when the user asks to commit, greptile and push, or to get a branch Greptile-clean and pushed without opening a PR.
---

# Commit, Greptile, Push

Invoking this skill is the user's agreement to send the committed branch diff to
Greptile, as `greptile-code-review` requires.

## Steps

1. **Prepare.** Work on a non-default branch (new branches: `$BRANCH_PREFIX/<name>`, fallback `gh api user --jq .login`). Never commit on or push to the default branch. Format changed code files with `pnpm oxfmt --write`, run `pnpm eslint` on them, and run scoped `turbo typecheck`/tests per `AGENTS.md`.
2. **Commit.** Stage intentionally (`git status`, `git diff --staged`). Invoke the `caveman:caveman-commit` skill for the message. Add the `Co-Authored-By` agent trailer from the session's attribution instructions. Greptile reviews committed patches only, so nothing may stay uncommitted.
3. **Review.** Invoke the `greptile-code-review` skill. Use `--base <parent branch>` if the branch is stacked.
4. **Fix.** For each finding, verify it against the code. Fix valid findings. Do not fix a finding that is wrong: note it with a one-line reason and exclude it from the loop. Re-run the checks from step 1, then commit the fixes with `caveman:caveman-commit`.
5. **Repeat** steps 3-4 until Greptile reports no valid findings. Stop after 5 review rounds, or when a round returns the same findings that were already fixed or rejected, and report what remains to the user instead of pushing.
6. **Push.** Plain `git push -u origin HEAD`.
7. **Report.** Give the branch, the number of review rounds, and any rejected findings.

## Guardrails

- If Greptile reports an authorization issue, stop and tell the user: "Please reach out to the AI DX team in the `#ai-coding-tools` channel on Slack."
- Never use `--admin`, never bypass hooks, never force-push.
- Do not suppress lint, typecheck, or test failures to get clean.
