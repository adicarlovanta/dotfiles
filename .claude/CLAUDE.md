# Personal instructions

## Merging into a PR branch

Before merging, rebasing, or pushing anything onto an existing PR's branch, find the PR's actual base branch and merge that, not `main`:

1. `gh pr view <pr> --json baseRefName,headRefName,state` — base is often a stacked or trunk branch such as `dev-trunk-strict/*`, not `main`.
2. Fetch the base and merge `origin/<baseRefName>`.
3. Before every push, run `git diff --stat origin/<baseRefName>...HEAD` and confirm it contains only the PR's intended files. If it includes unrelated changes, stop and fix it; do not push.

Never assume `main`. Pushing a wrong merge to an open PR notifies reviewers and CODEOWNERS and cannot be undone quietly.
