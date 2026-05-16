---
name: safe-merge
description: Use BEFORE any git commit, push, or merge action when the current branch is `main` (or any protected default branch). Auto-creates a feature branch named from what the user did, moves staged/committed work onto it, pushes the branch, and opens a pull request. Keeps `main` always-clean and PR-reviewable. Trigger keywords from user: "commit", "push", "push this", "ship it", "merge", "land it", "send PR".
---

# safe-merge — Auto-branch + PR for any mutation on main

## When this fires

Claude must invoke this skill via the Skill tool **before running any of these commands while `git rev-parse --abbrev-ref HEAD` returns `main`**:

- `git commit` (any form)
- `git push`
- `git merge`
- `gh pr create` from `main`

Trigger user phrases (non-exhaustive): "commit it", "push", "push this", "push it", "ship it", "ship this", "merge this", "land it", "send PR", "make a PR", "save this".

If the current branch is already a feature branch (anything except `main`), this skill exits early and the normal commit/push flow runs as-is.

## Why

`main` is the protected, deploy-target branch. Direct commits on `main` bypass CI gates, PR review, and the reversibility tier policy in `CLAUDE.md` § "Working rules". Recent project history (PRs #16–#20) all merged via PR — this skill encodes that pattern so a new contributor cannot accidentally land work directly on `main`.

## Procedure

Run these steps in order. Stop if any step errors and report the error to the user.

### 1. Detect branch

```bash
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
```

If `$CURRENT_BRANCH` is not `main`, **skip the rest of this skill** — the user is already on a feature branch, normal flow is fine.

### 2. Inspect what the user wants to commit

Run `git status --short` and `git diff --stat` (cached + unstaged). Summarize in one sentence: what files changed, what kind of work (feature/fix/docs/test/chore).

### 3. Name the branch from the work

Use the change set to pick a kebab-case branch name with this convention:

```
<type>/<scope>-<short-slug>
```

Where `<type>` is one of: `feat`, `fix`, `docs`, `test`, `chore`, `refactor`, `ci`. `<scope>` is the top-level dir or feature touched (`auth`, `posts`, `eco`, `ci`, `claude`, etc.). `<short-slug>` is 2–5 words describing the work.

Examples:
- Touched `lib/features/auth/` adding a login screen → `feat/auth-login-screen`
- Edited `firestore.rules` → `chore/firestore-rules-tighten`
- Added tests under `test/features/posts/` → `test/posts-feed-coverage`
- Edited `CLAUDE.md` only → `docs/claude-md-update`

Prefix the branch name with `claude/` if the work was Claude-driven (matches recent convention from `claude/ecc-import`). Final form: `claude/<type>-<short-slug>`. Optional — drop the `claude/` if the user explicitly asks for a non-Claude branch name.

### 4. Move the work onto the new branch

If commits are already on local `main` ahead of `origin/main`:

```bash
git branch <new-branch>                        # create branch at current HEAD
git update-ref refs/heads/main <upstream-sha>  # rewind main pointer to origin/main
git checkout <new-branch>
```

`<upstream-sha>` is `git rev-parse origin/main` (or the closest ancestor that exists on the remote).

If work is uncommitted (staged or unstaged):

```bash
git checkout -b <new-branch>
git add -A   # only if user already approved staging; otherwise let them stage
# commit happens in the next step
```

### 5. Commit (if not already committed)

Use a Conventional Commits message matching the branch type. Same hygiene as the rest of the project (see commit style in `git log`). Include the `Co-Authored-By: Claude` trailer.

### 6. Push the branch

```bash
git push -u origin <new-branch>
```

### 7. Open the PR

```bash
gh pr create --title "<conventional-commit-style title>" --body "$(cat <<'EOF'
## Summary
- ...

## Test plan
- [ ] flutter analyze clean
- [ ] flutter test green
- [ ] ...

🤖 Generated with [Claude Code](https://claude.com/claude-code)
EOF
)"
```

Title comes from the type + scope + slug. Body lists what changed (2–4 bullets) and a test plan checkbox list.

### 8. Report

Print to the user:

```
Branch: <new-branch>
PR:     <URL returned by gh pr create>
Main:   clean (no commits ahead of origin/main)
```

## Edge cases

- **User explicitly says "force push to main" or "commit directly to main"** → R0 reversibility tier. Stop. Quote the rule from CLAUDE.md "Reversibility tiers" and ask for explicit override. Never bypass silently.
- **There is already a feature branch checked out but the user typed "push" while it's behind `origin/<branch>`** → Not in scope. Just run `git pull --rebase` then `git push`.
- **The work is a hotfix that genuinely needs to skip PR (e.g. broken main blocking everyone)** → Out of scope for this skill. User must override explicitly.
- **Auto-mode classifier blocks `git push` to `main`** → Already the safety net in this project. This skill is the human-readable companion to that classifier — they reinforce each other.
- **`gh` CLI not available or not authenticated** → Stop after push. Print the PR URL hint from `git push` output (the remote prints a "Create a pull request" link).

## Why a skill not a hook

A hook would intercept every `git` command and could block legitimate flows (e.g. `git status`, `git log`) or fight with the user's own muscle memory. A skill plus the existing classifier is the right layering: classifier blocks the destructive action, skill explains the safe alternative and executes it for the user.

## Related

- CLAUDE.md § "Working rules" → Reversibility tiers
- CLAUDE.md § "Friend bootstrap"
- `/smoke` — run before opening a PR to confirm the branch is green
