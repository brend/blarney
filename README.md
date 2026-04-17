# Blarney (Milestone 1)

Native macOS NES text editor scaffold with strict core/UI separation.

## Documentation

- [AGENTS.md](/Users/waldrumpus/code/blarney/AGENTS.md)
- [Architecture](/Users/waldrumpus/code/blarney/docs/architecture.md)
- [Roadmap](/Users/waldrumpus/code/blarney/docs/roadmap.md)
- [Definition Schema](/Users/waldrumpus/code/blarney/docs/definition-schema.md)

## Modules

- `NESTextCore`: ROM parsing, text codec, extraction, validation, reinsertion, IPS patch.
- `NESTextDefinitions`: bundled JSON definitions and tables + loader/matcher.
- `NESTextApp`: SwiftUI macOS app shell with ROM/project open, edit, validate, export.

## Build and Test

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
SWIFTPM_MODULECACHE_OVERRIDE=$PWD/.swift-cache/clang \
CLANG_MODULE_CACHE_PATH=$PWD/.swift-cache/clang \
swift test --scratch-path .swift-cache/swiftpm
```

## Run App

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
SWIFTPM_MODULECACHE_OVERRIDE=$PWD/.swift-cache/clang \
CLANG_MODULE_CACHE_PATH=$PWD/.swift-cache/clang \
swift run --scratch-path .swift-cache/swiftpm NESTextApp
```

## Generate Xcode Project

```bash
ruby scripts/generate_xcodeproj.rb
```

This generates [Blarney.xcodeproj](/Users/waldrumpus/code/blarney/Blarney.xcodeproj) with shared schemes:

- `NESTextApp`
- `NESTextCoreTests`
