# Task brief for Antigravity (headless, via run-agy.sh) — RESUME

Goal: finish Cloud M1 Slice 3 (quota + usage recording + SSRF guard) on
branch `cloud/m1-slice3-quota-ssrf`. The implementation is ~90% done in
the working tree but the suite is currently RED — get it green and verify
the Slice 3 acceptance matrix. Do NOT commit, merge, push, or tag; the
orchestrator merges after independent review.

Scope: touch ONLY the Slice 3 files below. DO NOT touch any other file,
no new dependencies, no reformatting outside the diff. The one exception
to "do not modify tests": fix the stale call site in
internal/backend/backend_test.go:1031 (signature mismatch only — see
Current state). Do not change any test expectation.

Context: @internal/gateway/gateway.go @internal/gateway/cloud.go
@internal/gateway/usage.go @internal/cloud/ssrf.go
@internal/cloud/store.go @internal/backend/backend.go
@internal/gateway/usage_test.go @internal/gateway/cloud_usage_test.go
@internal/cloud/ssrf_test.go @internal/backend/backend_test.go

## Current state (verified from the working tree, 2026-12-07 14:20 CT)

Already implemented — do not rebuild, only verify:
- Quota check in the cloud branch of handleMCP
  (internal/gateway/gateway.go:1069-1076): after auth + owner, before
  the shared rate limit; over quota -> HTTP 429, error code -32002,
  message "quota exceeded". tools/list is checked but never consumes
  quota. Free tier is 10,000 tools/call/user/calendar-month
  (internal/cloud/store.go: FreeTierMonthlyQuota).
- Usage recording on the request path (gateway.go:1371) via
  usageRecorder (internal/gateway/usage.go): buffers rows, flushes to
  the store every 10s or 1,000 calls, flush failure is logged not
  fatal, quota state lives in the store so restarts do not reset it.
  QuotaForUser month semantics + UsageDay read-back on the Store
  interface and both backends (SQLite + memstore).
- SSRF guard (internal/cloud/ssrf.go): NewSSRFResolver(lookup,
  allowLoopback); refresh-time ValidateURL rejects non-public hosts
  with skip-with-warning (one bad server must not break other
  tenants); dial-time DialContext resolves the hostname and dials the
  resolved public IP directly (backend transport honors
  cfg.DialContext; OSS YAML backends never set it). Loopback is off by
  default; the demo echo backend stays localhost-only.
- Gateway package tests currently PASS. New tests exist:
  internal/gateway/usage_test.go, cloud_usage_test.go,
  internal/cloud/ssrf_test.go, store_test.go UsageDay cases.

What is left:
1. Fix the build: internal/backend/backend_test.go:1031 calls
   cloud.NewSSRFResolver(nil) with the OLD 1-arg signature; the new
   signature is (cloud.LookupFunc, bool). Fix the call site only.
   Diagnose the internal/cloud test build failure too (it also
   reports build failed — find the cause, do not assume it is the
   same line).
2. Get the FULL suite green: go test ./... -count=1, go vet ./...,
   gofmt clean, go test -race for internal/gateway + internal/cloud.
3. Verify the Slice 3 matrix (run the existing tests; add a test only
   where a case is genuinely missing): over-quota -> 429/-32002;
   tools/list never counts toward quota; month rollover resets;
   flush aggregation + restart survival; SSRF rejection matrix
   (localhost, 127.0.0.0/8, 10/8, 172.16/12, 192.168/16,
   169.254/16, ::1, and a hostname resolving to a private IP);
   public URL accepted; one bad server does not break other tenants.
4. Confirm no key values or user ids appear in Prometheus labels,
   and the OSS path + echo backend are unaffected.

Tests first: the failing tests already exist in the working tree —
make them pass. Do not modify tests except the stale call site above.
Minimum code to pass. Run: go test ./... -count=1

Acceptance criteria:
1. `go test ./... -count=1` passes for all packages (was: cloud and
   backend build-failed, gateway ok).
2. `go vet ./...` clean, `gofmt -l .` empty, `go test -race`
   clean for internal/gateway and internal/cloud.
3. Every Slice 3 matrix case in item 3 above has a passing test;
   list any case you could not cover and why.
4. `git diff --stat` + untracked files show ONLY Slice 3 files
   (the 11 modified + 5 new files already in the tree); nothing else
   changed.

Output: end with the structured report (files_changed,
tests_run{command, passed, failed}, summary, risks, unresolved).
Do not claim tests pass unless the command output shows it.
If the scope is unclear or a test fails twice, stop and report —
do not retry blindly, do not guess, mark unverified facts as unverified.
