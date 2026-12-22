# Project instructions

After completing and verifying work on this project, commit the completed changes
and push them to this repository's configured GitHub remote. The user has authorized
this workflow; do not ask for confirmation for routine commits and pushes.

Use a separate branch for each thread working on this project. Use an isolated
worktree when needed to keep concurrent threads' changes separate.

Before each commit on a thread's branch, fetch the remote's latest `main` and
rebase the thread's branch onto it. Preserve any uncommitted work safely during
the rebase and resolve conflicts before committing.

Push completed, verified changes from the thread's branch to the remote `main`
branch using a normal fast-forward push (for example, `git push origin HEAD:main`).
If `main` advances before the push, fetch and rebase onto it again, verify the
result, and retry. Never force-push `main`.

Keep unrelated or unfinished changes out of the commit. If verification, committing,
or pushing is blocked, report the blocker and the local and remote state accurately.
