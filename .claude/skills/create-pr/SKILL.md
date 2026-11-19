---
name: create-pr
description: Commit the current work, run Greptile review, fix findings until clean, then push and open a draft PR. Use when the user asks to create a PR, ship, or open a PR for the current changes.
---

# Create PR

Invoking this skill is the user's agreement to send the committed branch diff to
Greptile, as `greptile-code-review` requires.

## Steps

1. **Commit, review, push.** Invoke the `commit-greptile-push` skill and follow it fully. If it stops without pushing (review cap, repeated findings, authorization issue), stop here and report instead of opening a PR.
2. **Open PR.** Follow the `commit-and-pr` skill: create the PR as a **draft**, fill every section of `.github/pull_request_template.md`, add a `security-risk-*` label, end the description with the PR attribution line. Mention in the description any Greptile findings rejected during step 1.
3. **Report.** Give the PR URL, the number of review rounds, and any rejected findings.

## Guardrails

- Never use `--admin`, never bypass hooks, never mark the PR ready for review or merge it.
