# Gemara Dogfooding POC

> **Disclaimer:** This is a personal proof-of-concept (POC) for Aashish Pandit's OpenSSF mentorship application. It is **not** an official Gemara assessment and does **not** imply maintainer approval.

This repository demonstrates applying Gemara's own logical model, CUE schemas (`v1.5.0`), and Go SDK (`v1.5.0`) to a bounded slice of Gemara itself (`gemaraproj/gemara` and `gemaraproj/go-gemara`). It is written for reviewers and maintainers who want to clone one standalone repository, run a deterministic verification script, and inspect the resulting Evaluation Log and Audit Log.

## Scope & Design Question

- **Design question:** Can Gemara's own `Guidance -> Capability -> Threat -> Control -> Policy -> EvaluationLog -> AuditLog` chain describe and verify a bounded slice of `gemara` and `go-gemara` reproducibly?
- **In scope:** `gemaraproj/gemara` (`879a71c11046acd87db13dc9e98db5a1d29d06fd`) and `gemaraproj/go-gemara` (`3ef3eef13de6d2a2ebd5c4a24bb95cb88f1c668a`).
- **Out of scope:** `gemara-mcp`, `gemara_website`, `make lintinsights` (network schema fetch), and `make breaking-check` (requires base comparison + GitHub token).
- **Version reconciliation:** Current Gemara docs may reference `v1.6.0`, while the pinned `go-gemara` SDK targets `v1.5.0`. All POC artifacts declare `gemara-version: 1.5.0` so CUE schemas and Go SDK align.

## Architecture

```mermaid
flowchart LR
  G["gemara (pinned)"] --> C1["CTL-CUE-FMT.1: cue fmt --check"]
  G --> C2["CTL-GEMARA-TEST.1: go test ./test/..."]
  G --> C5["CTL-POC-SCHEMA.1: cue vet control-catalog.yaml"]
  S["go-gemara (pinned)"] --> C3["CTL-SDK-UNIT-TEST.1: go test ./..."]
  S --> C4["CTL-SDK-LOAD-CHECK.1: gemara.Load"]
  C1 & C2 & C3 & C4 & C5 --> R["scripts/verify.ps1"]
  R --> E["out/evaluation-log.yaml"]
  R --> RAW["out/raw/*.log"]
  E --> A["out/audit-log.yaml (Observation or Gap)"]
```

## Repository Tree

- `README.md` — Newcomer and maintainer guide.
- `docs/DESIGN.md` — Short design note (versions, scope, inputs/outputs).
- `docs/evidence/visuals.md` — Flow diagram, before/after traceability, and claim-to-evidence table.
- `pinned-sources.json` — Pinned upstream repository URLs, commit SHAs, and tool versions.
- `scripts/verify.ps1` — Main clean-clone runner (clones pinned refs or uses `-GemaraPath`/`-GoGemaraPath`, runs 5 independent checks, writes `out/`).
- `scripts/verify.Tests.ps1` — Deterministic fixture tests for `verify.ps1` (all-pass with spaces in path, failure continuation + `Gap`).
- `dogfooding/verify-poc.ps1` — Offline consistency checker for `control-catalog.yaml`, `policy.yaml`, and `pinned-sources.json`.
- `examples/gemara-dogfooding/` — Gemara artifact chain (`guidance-catalog.yaml`, `capability-catalog.yaml`, `threat-catalog.yaml`, `control-catalog.yaml`, `policy.yaml`, `evaluation-log.yaml`, `audit-log.yaml`).
- `.github/workflows/ci.yml` — Read-only CI running `dogfooding/verify-poc.ps1`.

## Prerequisites

- `git` (tested: `2.51.0.windows.1`)
- `cue` (`v0.17.1`, <https://cuelang.org/docs/introduction/installation/>)
- `go` (`go1.26.5`, <https://go.dev/dl/>) — required for Go test and SDK load checks; if missing, those checks are recorded as `Unknown`.

## Quick Start (Clean Clone)

```powershell
# 1. Offline POC consistency check (no network or upstream clones required)
.\dogfooding\verify-poc.ps1

# 2. Runner fixture tests (no network or Go required)
.\scripts\verify.Tests.ps1

# 3. Full verification (clones pinned gemara and go-gemara into temp dirs, writes to .\out\)
.\scripts\verify.ps1
```

To use existing local checkouts and a custom output directory:

```powershell
.\scripts\verify.ps1 -GemaraPath ..\gemara -GoGemaraPath ..\go-gemara -OutDir ".\my out"
```

## Control-to-Command Mapping

| Requirement ID | Command | Working Directory |
|---|---|---|
| `CTL-CUE-FMT.1` | `cue fmt --check --files .` | `<gemara>` |
| `CTL-GEMARA-TEST.1` | `go test -count=1 ./...` | `<gemara>/test` |
| `CTL-SDK-UNIT-TEST.1` | `go test -count=1 ./...` | `<go-gemara>` |
| `CTL-SDK-LOAD-CHECK.1` | `go-gemara` typed load check | `<go-gemara>` |
| `CTL-POC-SCHEMA.1` | `cue vet -c . control-catalog.yaml -d "#ControlCatalog"` | `<gemara>` |

## Measured Results (2026-12-14, Windows 11, `cue v0.17.1`, `go` not installed)

- `.\dogfooding\verify-poc.ps1` → exit `0` (`POC offline consistency check passed (5 controls/plans verified, pinned-sources.json valid).`)
- `.\scripts\verify.Tests.ps1` → exit `0` (`Fixture tests passed (all-pass with spaces in path, failure-continuation + Gap).`)
- `.\scripts\verify.ps1` → exit `1` (honest `Gap` recorded in `out/audit-log.yaml`):
  - `CTL-CUE-FMT.1`: `Failed` (upstream `gemara` CUE files at pinned commit fail `cue fmt --check --files .` under `cue v0.17.1`)
  - `CTL-GEMARA-TEST.1`: `Unknown` (`go` binary not found on `PATH`)
  - `CTL-SDK-UNIT-TEST.1`: `Unknown` (`go` binary not found on `PATH`)
  - `CTL-SDK-LOAD-CHECK.1`: `Unknown` (`go` binary not found on `PATH`)
  - `CTL-POC-SCHEMA.1`: `Passed` (`control-catalog.yaml` validated against `#ControlCatalog` in pinned `gemara`)

## Troubleshooting & Maintainer Notes

- **CUE formatting failure:** Do not run `cue fmt` on upstream `gemara` files to manufacture a green run; `verify.ps1` preserves upstream failures honestly.
- **Ref mismatch:** `verify.ps1` rejects local checkouts whose `HEAD` differs from `pinned-sources.json` unless `-AllowRefMismatch` is passed.
- **Updating pins:** Update `pinned-sources.json`, re-run `.\scripts\verify.ps1`, and inspect `out/evaluation-log.yaml` and `out/audit-log.yaml`.
