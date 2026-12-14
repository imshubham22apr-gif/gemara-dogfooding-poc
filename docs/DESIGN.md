# Design Note — Gemara Dogfooding POC

> **Disclaimer:** This is a personal proof-of-concept (POC) for Aashish Pandit's OpenSSF mentorship application. It is **not** an official Gemara assessment and does **not** imply maintainer approval.

## 1. Artifact Version & Upstream Refs

| Component | Repository | Pinned Commit | Schema / SDK Version |
|---|---|---|---|
| Gemara Specification | `https://github.com/gemaraproj/gemara` | `879a71c11046acd87db13dc9e98db5a1d29d06fd` | Schema `v1.5.0` |
| Gemara Go SDK | `https://github.com/gemaraproj/go-gemara` | `3ef3eef13de6d2a2ebd5c4a24bb95cb88f1c668a` | SDK `v1.5.0` (`SchemaVersion = "v1.5.0"`) |

**Version reconciliation:** Current Gemara documentation may reference `v1.6.0`, whereas the pinned `go-gemara` SDK (`3ef3eef13de6d2a2ebd5c4a24bb95cb88f1c668a`) targets `v1.5.0`. All POC YAML artifacts declare `gemara-version: 1.5.0` so the CUE schemas and Go SDK agree on one consistent version.

## 2. Repository Scope

- **In scope:**
  - `gemaraproj/gemara`: CUE formatting (`cue fmt --check --files .`), CUE evaluation (`cue eval . --all-errors --verbose`), and Go tests in `gemara/test` (`go test -count=1 ./...`).
  - `gemaraproj/go-gemara`: Go SDK unit tests (`go test -count=1 ./...`) and typed loading of supported POC YAML artifacts (`gemara.Load` with `fetcher.File`).
  - POC artifacts in `examples/gemara-dogfooding/`: Guidance, Capability, Threat, Control, Policy, Evaluation Log, and Audit Log.
- **Out of scope:**
  - `gemara-mcp` server checks and `gemara_website` checks (excluded from this bounded slice).
  - `make lintinsights` (fetches external security-insights schema over network) and `make breaking-check` (requires base comparison + GitHub token).

## 3. Runner Inputs & Outputs

- **Entry point:** `scripts/verify.ps1`
- **Inputs:**
  - `-GemaraPath` (optional): Path to local `gemara` checkout. If omitted, clones pinned commit into a temporary directory.
  - `-GoGemaraPath` (optional): Path to local `go-gemara` checkout. If omitted, clones pinned commit into a temporary directory.
  - `-OutDir` (optional, default `.\out`): Directory for generated `evaluation-log.yaml`, `audit-log.yaml`, and `raw/` command logs.
  - `-AllowRefMismatch` (switch): Allow running against checkouts whose `HEAD` differs from `pinned-sources.json`.
- **Outputs:**
  - `<OutDir>/evaluation-log.yaml`: Generated atomically after all checks complete.
  - `<OutDir>/audit-log.yaml`: Generated atomically after `evaluation-log.yaml`.
  - `<OutDir>/raw/*.log`: Raw stdout/stderr and metadata for each check.
