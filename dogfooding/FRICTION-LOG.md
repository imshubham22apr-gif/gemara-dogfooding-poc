# Gemara Dogfooding Newcomer Friction Log

**Date:** 2026-12-14  
**Tester:** Aashish Pandit (`imshubham22apr-gif`)

| # | Step | Expected | Actual | Severity | Status |
|---|---|---|---|---|---|
| 1 | Authoring `GuidanceCatalog` and `ControlCatalog` | `families` / `family` field works | Schema uses `groups` / `group` and requires top-level `title` and `type` on `GuidanceCatalog`. | Low | Fixed in example |
| 2 | Authoring `Policy` RACI contacts | `contacts.responsible` accepts display names | `contacts.responsible`/`accountable` must reference `stakeholders.roles[].id`, and accountable roles must be in `stakeholders.assignments[].party-ids`. | Medium | Fixed in example |
| 3 | Schema version check | `VERSION` file matches `go-gemara` `SchemaVersion` | Root `gemara/VERSION` is `v0.17.0-dev` while `go-gemara/version.go` `SchemaVersion` is `v1.5.0`. | Low | Documented |
