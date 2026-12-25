---
type: Guide
title: Owner direct sync
description: Keep the owner's local checkout and GitHub branch synchronized without pull requests.
tags: [git, owner, workflow]
status: draft
stale_after: 2027-01-28
resource: https://git-scm.com/docs/githooks
---

# Owner direct sync

This optional workflow is only for the project owner's trusted checkout. It
keeps a local commit and the matching branch at the configured Git remote in
sync without a pull request. It is disabled by default; contributors continue
to use branches and pull requests as described in
[CONTRIBUTING](../CONTRIBUTING.md).

## Enable it in this checkout

From the repository root, run:

```bash
./scripts/enable-owner-direct-sync.sh
```

The command creates a local `post-commit` hook and records its settings in
this checkout's `.git/config`. It uses the `origin` remote by default. Select
another existing remote only when intended:

```bash
./scripts/enable-owner-direct-sync.sh --remote origin
```

Every later successful commit pushes its current named branch to the matching
branch at that remote. A normal `git clone` checks out the remote's default
branch, normally `main`; commit directly on `main` when clone users must see
the new revision immediately.

## Safety and recovery

Direct sync never creates a commit, stages files, changes a remote URL,
force-pushes, merges branches, bypasses commit checks, or overwrites a remote
branch. GitHub/network failures do not cancel or discard a local commit. The
hook records only the timestamp, branch, remote name, and success/failure in:

```text
.git/aap-demo-owner-direct-sync.log
```

After reconnecting, push the retained local commit normally:

```bash
git push origin "HEAD:refs/heads/$(git branch --show-current)"
```

Disable the workflow in the current checkout with:

```bash
./scripts/enable-owner-direct-sync.sh --disable
```

## Edit history

- `2026-12-25T19:26:55Z` — Requested by: user — Change: automatically synchronize owner commits to
  the local checkout and configured Git remote — Synopsis: Documented the opt-in, no-PR owner
  workflow and its non-force-push, fail-open recovery boundary.
