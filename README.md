# agy-run — script-invoked Antigravity

Repo: https://github.com/sunwen1983/agy-run

Decision (Dec 7, 2026): Google's FAQ/staff answers say `agy -p` is for
direct scripting/CI; wrapping it inside a third-party AI agent on a
consumer Pro plan is unsupported and can trigger suspension. So Mila
never calls `agy` directly as a tool anymore. New shape:

1. Mila writes the task brief (see `brief-template.md`) into `briefs/`.
2. Someone runs `run-agy.sh <brief.md> [workdir] [model]`.
3. Mila verifies afterwards WITHOUT invoking agy: re-runs the tests,
   reads the diff, reviews, merges. Verification is independent —
   the agent's claimed test evidence is a claim, not evidence.

## Files

- `run-agy.sh` — the runner. Flags before `-p`; `--output-format json`
  + `--json-schema report-schema.json`; gate is status SUCCESS *and*
  zero failed tests; never merges/pushes/tags.
  `--dangerously-skip-permissions` is REQUIRED on this VM: `--mode
  auto` is unavailable (AppArmor blocks unprivileged user
  namespaces), so headless falls back to default mode where the first
  Bash call is auto-denied and the run yields zero output (verified
  Dec 7; scoped `permissions.allow` does not cover the agent's shell
  use). No `--sandbox` for the same AppArmor reason. The flag is
  limited to repo-local runs driven by a scoped brief.
- `report-schema.json` — structured output schema the gate checks.
- `brief-template.md` — brief format (Goal / Scope / Context / Tests
  first / Acceptance criteria / Output).
- `briefs/` — task briefs, one file per run.
- `runs/` — raw JSON log per run (`<date>-<brief>.json`).

## Settings enforced

`~/.gemini/antigravity-cli/settings.json` has `useG1Credits: false`
(AI Credit Overages = Never — enforces the standing "不要加钱" rule)
plus scoped `permissions.allow` for git and go/pytest commands only.

## Who runs the script — decided Dec 7 (user: "你发话我就跑")

- [x] Mila runs it only when the user explicitly says so in chat — each
  run is user-commanded; he can do it from his phone. (Grey zone
  remains, but the call goes through a user-owned script and only on
  his word.)
- [ ] The user runs it himself (cleanest; needs him at a keyboard).
- [ ] A scheduled job runs it when a brief is ready (CI-like).

## Paused work (Dec 7)

Cloud M1 Slice 3 (quota + usage + SSRF) was stopped mid-flight when
this switch was decided. Branch `cloud/m1-slice3-quota-ssrf` (off
main b46d2eb) holds uncommitted modifications in 10 files
(backend, cloud store, config, gateway). To resume: write the brief
from the current state (what is done, what is left, what failed) and
run it through this script — do not lose the uncommitted work.
