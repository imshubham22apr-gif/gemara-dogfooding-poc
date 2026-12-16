# Visual Evidence & Organizational Value — Gemara Dogfooding POC

> **Disclaimer:** This is a personal POC, not an official Gemara assessment or maintainer-approved standard. The YAML artifacts in `out/` and `examples/gemara-dogfooding/` and the raw logs in `out/raw/` are the source of truth.

## 1. Map of the Gemara Artifacts

This diagram maps the relationships in this POC rather than implying every project must follow one fixed sequence. The pinned repositories and CI commands represent **Layer 4 activity** being assessed (Gemara describes Layer 4 but does not define a schema for it).

```mermaid
flowchart LR
  subgraph L12["Layers 1–2: Objectives, Capabilities & Risks"]
    G["Guidance Catalog"]
    C["Capability Catalog"]
    T["Threat Catalog"]
  end
  subgraph L3["Layer 3: Controls & Policy"]
    CTL["Control Catalog\n(5 controls)"]
    POL["Policy\n(PLAN-1..PLAN-5)"]
  end
  subgraph L4["Layer 4: Assessed Activity (No Gemara Schema)"]
    REPO["gemara (879a71c) & go-gemara (3ef3eef)\nvia scripts/verify.ps1"]
  end
  subgraph L56["Evaluation & Audit Records"]
    EVAL["out/evaluation-log.yaml\n(tool-produced)"]
    AUD["out/audit-log.yaml\n(demo record for review)"]
  end

  G & C & T --> CTL
  CTL --> POL
  POL --> REPO
  REPO --> EVAL
  EVAL --> AUD
```

## 2. Real Runner Summary (2026-12-14)

- **Command:** `.\scripts\verify.ps1` (Windows 11, `cue v0.17.1`, `go1.27.4`)
- **Pinned refs:** `gemara` `879a71c11046acd87db13dc9e98db5a1d29d06fd`, `go-gemara` `3ef3eef13de6d2a2ebd5c4a24bb95cb88f1c668a`
- **Observed summary (exit `1`):**
  ```text
  Summary: CTL-CUE-FMT.1=Failed, CTL-GEMARA-TEST.1=Passed, CTL-SDK-UNIT-TEST.1=Passed, CTL-SDK-LOAD-CHECK.1=Passed, CTL-POC-SCHEMA.1=Passed
  ```
  The runner preserves the honest mix (1 failed check, 4 passing checks) and exits non-zero rather than turning a failure into a green result.

## 3. Evaluation Log Beside Audit Log

> **Caption:** The Evaluation Log records the runner's observed result. The linked Audit Log is a demonstration record for review; it is not an independent audit.

Both logs reference the same control (`CTL-CUE-FMT` / `CTL-CUE-FMT.1`) and agree on the outcome (`result: Failed` in `out/evaluation-log.yaml` and `type: Gap` in `out/audit-log.yaml`).

## 4. POC Requirement-to-Check Traceability (Current Mapping)

*Note: This table reflects this POC's current mapping, not a maintainer-approved Gemara standard.*

| POC Requirement | Control | Check or Evidence | Result |
|---|---|---|---|
| Check CUE formatting | `CTL-CUE-FMT.1` | `cue fmt --check --files .` | `Failed` / `Gap` |
| Check Gemara tests | `CTL-GEMARA-TEST.1` | `go test -count=1 ./...` (`gemara/test`) | `Passed` |
| Check SDK tests and loading | `CTL-SDK-UNIT-TEST.1`, `CTL-SDK-LOAD-CHECK.1` | `go test` and typed-load check (`go-gemara`) | `Passed` |
| Validate the POC control catalog | `CTL-POC-SCHEMA.1` | `cue vet -c . control-catalog.yaml -d "#ControlCatalog"` | `Passed` |
