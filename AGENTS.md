# AGENTS.md

This file is the contributor and automation entrypoint for Blarney.

## Mission

Build a native macOS NES text editor with a strict separation between:

- binary/text transformation logic (`NESTextCore`)
- definition and metadata loading (`NESTextDefinitions`)
- UI/orchestration (`NESTextApp`)

The product is definition-driven: ROM support comes from external game definitions, not hardcoded per-game logic in app code.

## Read This First

1. `docs/architecture.md`
2. `docs/roadmap.md`
3. `docs/definition-schema.md`
4. `README.md`

## Hard Rules

- Keep ROM/text logic out of SwiftUI views.
- Keep `NESTextCore` free of UI dependencies.
- Prefer extending definition schema/loaders over adding game-specific code paths.
- Treat token streams (`TextToken`) as source of truth for editable text.
- Reinsertion must fail loudly with explicit errors/warnings.

## Current State

Implemented (Milestone 1 baseline):

- NES header parsing + ROM loading
- mapper-0 PRG address translation
- JSON table loader + codec
- pointer-driven extraction
- escape-syntax editing round-trip
- validation (glyph/control/length)
- fixed-length reinsertion
- IPS export
- SwiftUI macOS app shell
- Xcode project + shared schemes
- unit tests for core extraction/codec/reinsertion/header parsing

## Next Priorities

1. Milestone 2: stronger project workflow (search, notes UX, issue navigation, script import/export).
2. Milestone 3: region repacking + pointer rewriting.
3. Milestone 4: free-space/repointing/advanced ROM tools.

## Quick Commands

SwiftPM tests:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
SWIFTPM_MODULECACHE_OVERRIDE=$PWD/.swift-cache/clang \
CLANG_MODULE_CACHE_PATH=$PWD/.swift-cache/clang \
swift test --scratch-path .swift-cache/swiftpm
```

Generate Xcode project:

```bash
ruby scripts/generate_xcodeproj.rb
```
