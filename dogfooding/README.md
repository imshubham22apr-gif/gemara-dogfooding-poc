# POC 1 — Gemara Dogfooding Chain

## Purpose
Apply Gemara to a bounded slice of Gemara itself (`gemaraproj/gemara` + `gemaraproj/go-gemara`) to produce schema-valid catalogs, policy, deterministic CI evaluation evidence, and an auditable log.

## Pinned Refs & Versions
- `gemaraproj/gemara`: `879a71c11046acd87db13dc9e98db5a1d29d06fd`
- `gemaraproj/go-gemara`: `3ef3eef13de6d2a2ebd5c4a24bb95cb88f1c668a` (`SchemaVersion = "v1.5.0"`)
- `cue`: `v0.17.1`
- `go`: `go1.26.5 windows/amd64`

## Demo Command
From `gemara/`:
```powershell
.\dogfooding\run-dogfooding.ps1
```

## Validation
- `cue fmt --check --files .`
- `cd test && go test -count=1 ./...`
- `go test -count=1 ./...` (in `go-gemara`)

## Limits
- Covers 2 automated controls (`CTL-CUE-FMT-TEST.1`, `CTL-SDK-LOAD-CHECK.1`); does not include `gemara-mcp` live server checks.
