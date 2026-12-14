# Visual Evidence & Organizational Value — Gemara Dogfooding POC

> **Note:** The YAML artifacts in `out/` and `examples/gemara-dogfooding/` and the raw logs in `out/raw/` are the source of truth. This page summarizes the flow, before/after traceability, and measured counts from the 2026-12-14 run (`gemara` `879a71c11046acd87db13dc9e98db5a1d29d06fd`, `go-gemara` `3ef3eef13de6d2a2ebd5c4a24bb95cb88f1c668a`, schema `v1.5.0`).

## 1. End-to-End Flow

```mermaid
flowchart LR
  OBJ["Objectives & Risks\n(guidance, capability, threat)"] --> CAT["Control Catalog & Policy\n(5 controls, PLAN-1..PLAN-5)"]
  CAT --> G["gemaraproj/gemara\n879a71c (In Scope)"]
  CAT --> S["gemaraproj/go-gemara\n3ef3eef (In Scope)"]
  CAT -. "Out of Scope" .-> OOS["gemara-mcp & website\nmake lintinsights / breaking-check"]
  G --> RUN["scripts/verify.ps1"]
  S --> RUN
  RUN --> EVAL["out/evaluation-log.yaml\n+ out/raw/*.log"]
  EVAL --> AUD["out/audit-log.yaml\n(Gap / Observation)"]
```

## 2. Organizational Value (Before / After)

| Dimension | Before (Separate Upstream Checks) | After (Gemara Dogfooding POC) |
|---|---|---|
| Check execution | `cue fmt --check` and `go test` run as separate ad-hoc commands | `scripts/verify.ps1` runs 5 scoped controls against pinned SHAs |
| Failure visibility | Single bundled control could hide individual failures | Each control (`CTL-CUE-FMT.1` .. `CTL-POC-SCHEMA.1`) has its own result & raw log |
| Auditability | No machine-readable link from policy to command output | `out/audit-log.yaml` references `PLAN-1..5` and `out/evaluation-log.yaml` |

## 3. Measured Status Coverage (2026-12-14 Run)

Generated from `out/evaluation-log.yaml` (`scripts/verify.ps1`, Windows 11, `cue v0.17.1`, `go` not installed):

```mermaid
xychart-beta
  title "Controls Attempted (5 Total) — 2026-12-14"
  x-axis ["Passed", "Failed", "Unknown (go missing)"]
  y-axis "Count" 0 --> 5
  bar [1, 1, 3]
```

> This chart demonstrates **traceability and visibility** across the 5 declared controls, not a measured reduction in Gemara's risk.

## 4. Claim-to-Evidence Table

| Claim | Source / Artifact | Reproduction Command | Visual / Diagram | Run / Data Mode | Limitation |
|---|---|---|---|---|---|
| POC artifacts are internally consistent | [control-catalog.yaml](../../examples/gemara-dogfooding/control-catalog.yaml), [policy.yaml](../../examples/gemara-dogfooding/policy.yaml) | `.\dogfooding\verify-poc.ps1` | End-to-End Flow (above) | Offline | Checks ID/plan alignment, not full CUE semantics |
| Runner handles pass & failure-continuation | [scripts/verify.Tests.ps1](../../scripts/verify.Tests.ps1) | `.\scripts\verify.Tests.ps1` | Before/After Table (above) | Offline fixture | Uses injected `CommandRunner` |
| `control-catalog.yaml` validates against pinned `gemara` CUE schema | [out/evaluation-log.yaml](../../out/evaluation-log.yaml) | `.\scripts\verify.ps1` | Measured Status Coverage (`Passed: 1`) | Pinned clone + local `cue` | `go` checks recorded `Unknown` (no `go` binary) |
| Upstream `gemara` CUE formatting failure is preserved honestly as `Gap` | [out/audit-log.yaml](../../out/audit-log.yaml) | `.\scripts\verify.ps1` | Measured Status Coverage (`Failed: 1`) | Pinned clone + local `cue` | Unchanged upstream `gemara` files fail `cue fmt --check` |
