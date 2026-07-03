# Git Workflow

Covers how commits and pushes are made: which branch they land on, where they
branch from, and what actually goes into a commit. Independent failure modes live
here — branching from a stale primary, pushing to a protected branch, and sweeping
unintended changes into a commit.

## Branch From an Up-to-Date Primary

**Before starting implementation, make sure the feature branch is built on the
latest primary.** Branching from a stale local primary (or letting a long-lived
feature branch fall behind) is what produces the painful rebase/merge conflicts at
MR time — caught early it's a clean fast-forward, caught late it's a manual
conflict resolution against work that has since moved.

At the start of any work (and before the first commit), confirm the base is current:

```bash
git fetch origin                         # refresh remote refs first
git switch -c <type>/<desc> origin/<primary>   # branch directly off the fresh remote primary
# — or, if the branch already exists —
git switch <feature-branch>
git rebase origin/<primary>              # replay your work onto the latest primary
```

- Identify the real primary per repo (`master`, `main`, `primary`, …) — don't assume.
  `git remote show origin | grep 'HEAD branch'` reports it.
- Prefer branching off `origin/<primary>` (the fetched remote ref), not a local
  `<primary>` that may be days behind.
- If a branch has drifted, rebase onto `origin/<primary>` **before** layering more
  work on top — resolving a small drift now beats a large one at review time.
- This is about reducing conflict risk, not a mandate to rebase constantly. One
  refresh at the start of the work is the high-value moment.

## Protected Branches — Never Push Directly

**NEVER push directly to a shared/protected branch.** This includes (case-insensitive,
across all repos): `master`, `main`, `primary`, `develop`, `trunk`, `release`, and any
branch the repo treats as its integration/release line.

All feature work, fixes, reverts, and releases land via a **feature branch + merge request**:

```bash
# Correct workflow — ALWAYS
git switch -c <type>/<ticket-or-desc>   # e.g. jira/PROJ-123-foo, noticket/fix-bar
# ... commit work ...
git push -u origin <feature-branch>     # push the FEATURE branch, never the protected one
# then open an MR targeting the protected branch
```

**Hard rules:**
- Before any `git push`, check the current branch: `git branch --show-current`.
  If it is a protected branch, STOP — create a feature branch and move the commits there.
- Never `git push origin <protected-branch>`, never `git push` while checked out on one.
- Never force-push (`--force` / `--force-with-lease`) a protected branch. Force-pushing a
  **feature** branch (e.g. to squash/amend before merge) is fine.
- This applies even to "tiny" or "obviously correct" changes, release bumps, and
  automated/agent workflows. Releases are cut by CI/automation from merged MRs, not by
  pushing to the protected branch yourself.
- If a `git push` succeeds and you realize it landed on a protected branch, surface it
  immediately and do NOT attempt history rewrites without explicit human direction —
  release automation may have already built on the commit.

**Interaction with the Session Completion workflow (AGENTS.md):** the mandate to push
before a session is complete means push your **feature branch** and open an MR. It does
**not** authorize pushing to a protected branch. "Push" = push the feature branch.

## Review the Staged Diff Before Committing

**Never commit a staged set you haven't looked at.** Broad staging commands —
`git add -u`, `git add .`, `git add <dir>/` — and especially any automated commit
flow that assembles its own commit will sweep in **unrelated working-tree
changes** that other tools left behind. Real example: `bd init --stealth`
appends its own `.beads/` lines (and a duplicate
`# Beads / Dolt files (added by bd init)` header) to `.gitignore`; a blind `git add`
rode that uncommitted append into a feature commit it had nothing to do with.

Before every commit:
- Run `git diff --cached --stat` (and `git diff --cached` for anything surprising).
- For each staged file you did **not** intentionally change — `.gitignore`, lockfiles,
  config, tool scratch — decide deliberately: keep it, `git restore --staged` it, or
  clean it up. Do not let tool-generated noise ride along silently.
- `.gitignore` deserves a specific look: confirm you're not committing duplicate entries
  or duplicate section headers a tool appended.

## gitignore Trailing-Slash Patterns Don't Match Symlinks

A gitignore pattern with a **trailing slash** (`path/`) matches **directories only**. Git
treats a **symlink as a non-directory**, so a trailing-slash pattern silently fails to
ignore a symlink of that name — the symlink gets tracked anyway.

This bites per-project scaffold setups where e.g. `.ai/plans` and `.ai/research` are
**symlinks** into a central store dir: a slashed `.ai/plans/` gitignore entry does
not ignore the `plans` symlink itself.

- For a symlinked path, use the **no-slash** form (`.ai/plans`). It matches a
  directory, a file, **and** a symlink of that name.
- Don't keep both forms — the no-slash form subsumes the slashed one. Keeping
  `path` and `path/` together is a redundant duplicate. Replace, don't append.
- Verify with `git check-ignore <path>` after editing — it prints the path if it's
  actually ignored.
