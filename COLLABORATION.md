# Collaboration Guide — Retail Suite

Same working model as Frappe Work.

## Branching
- One branch per task, named `feature/<short-slug>`, `fix/<short-slug>`, or `chore/<short-slug>`.
- Claude never merges into `main`/`develop` — Ahmed reviews and merges after review.
- Each branch's HANDOFF.md entry says what changed and why, so review doesn't require re-reading every diff from scratch.

## Commits
- Small, focused commits. Message format: `<type>: <summary>` (feat, fix, chore, docs, refactor, test).
- No unrelated changes bundled into a task branch.

## PR Review
- Claude opens a PR from the task branch back to the target branch and describes: what it does, why, what's NOT done yet, and any open questions.
- Ahmed reviews, requests changes or approves + merges.
- BACKLOG.md items referenced in the PR move from Planned → In Progress → Completed as work lands.

## Sessions / Continuity
- HANDOFF.md is the running session log — read it first at the start of any new chat before touching code.
- BACKLOG.md is the single place new ideas/requests get logged before they become active work.
