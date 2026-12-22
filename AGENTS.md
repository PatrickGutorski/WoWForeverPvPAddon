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

Whenever the addon version changes, update `CHANGELOG.md` with the changes for
that version and rebuild `ForeverPvP.zip` from the completed addon files. Verify
that the archive matches the version and includes all required addon assets.
After pushing the changes to `main`, create a GitHub release tagged `v<version>`
at that commit and attach the latest `ForeverPvP.zip` so users can install it
directly. Include concise release notes and verify that the release is published
and the ZIP is available to download. The user has authorized this release workflow;
do not ask for confirmation for routine version releases.

Keep unrelated or unfinished changes out of the commit. If verification, committing,
or pushing is blocked, report the blocker and the local and remote state accurately.
