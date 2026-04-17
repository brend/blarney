# Roadmap

## Status Summary

- Milestone 1: implemented
- Milestone 2: planned
- Milestone 3: planned
- Milestone 4: planned

## Milestone 1 (Done)

Goal: one known definition, end-to-end ROM text edit pipeline.

Delivered:

- ROM header parse/load
- table decode/encode codec
- pointer-driven extraction
- token-based editing model
- validation for encoding and fixed-length constraints
- fixed-length write-back
- modified ROM export
- IPS patch export
- minimal macOS SwiftUI editing workflow
- unit tests for core pipeline

## Milestone 2 (Next)

Goal: stronger editor workflow and project ergonomics.

Planned:

- richer `.nestextproj` usage and persistence flows
- search/filter over script entries
- notes editing UX per entry
- better validation navigation/reporting
- script import/export (JSON/CSV)
- support more than one text region in practical workflows

Exit criteria:

- translators can save/reopen active work and continue reliably
- filtering/searching large entry sets is practical
- issues are actionable from the UI

## Milestone 3

Goal: break fixed-slot limitation safely.

Planned:

- region repacking strategy
- pointer table rewrite support
- overflow detection and precise diagnostics
- reinsertion plans with clearer per-region behavior

Exit criteria:

- text block rebuild works on at least one real definition
- pointer rewrite is deterministic and test-covered

## Milestone 4

Goal: advanced ROM-hacking features.

Planned:

- free-space management
- repoint-to-free-space strategies
- optional ROM expansion workflows
- advanced inspection tooling (hex/pointer/scan)
- optional tile/font preview paths

## Cross-Cutting Work

These tracks run across milestones:

- expand definition schema incrementally without breaking v1 definitions
- increase mapper coverage
- improve test fixtures and round-trip validation depth
- keep strict module boundaries and avoid UI logic leakage into core

## Immediate Backlog

1. Add search/filter UI + query state in `ScriptBrowserViewModel`.
2. Implement notes editing and persistence in `ProjectController` + inspector UI.
3. Add script JSON/CSV export/import service interfaces and first implementation.
4. Add reinsertion preflight report view in UI before save/export.
