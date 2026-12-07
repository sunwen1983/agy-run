# Task brief for Antigravity (headless, via run-agy.sh)

Goal: <one user-visible outcome>

Scope: <exact files/dirs to touch> — DO NOT touch <files/dirs/APIs>.
No new dependencies. No reformatting outside the diff.

Context: @<path> @<path> (paths only — the agent reads them when needed)

Tests first: <failing tests already written, or "write ONE failing test,
show it failing, then implement">. Do not modify tests. Minimum code
to pass. Run: go test ./... (or: uv run pytest <file>)

Acceptance criteria:
1. <checkable; include exact command + expected result>
2. <...>

Output: end with the structured report (files_changed,
tests_run{command, passed, failed}, summary, risks, unresolved).
Do not claim tests pass unless the command output shows it.
If the scope is unclear or a test fails twice, stop and report —
do not retry blindly, do not guess, mark unverified facts as unverified.
