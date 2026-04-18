# Architecture

## Overview

Blarney is a definition-driven NES text editor for macOS.

The architecture is intentionally layered so binary correctness is isolated from UI concerns.

## Layers

1. ROM/cartridge layer
2. text extraction and reinsertion layer
3. game-definition/project layer
4. app services layer
5. SwiftUI macOS UI layer

## Module Map

## `NESTextCore`

Pure Swift domain engine.

Responsibilities:

- NES header parsing and ROM loading
- PRG address translation (mapper 0 and 1 in v1)
- table parsing + text codec
- pointer-driven text extraction
- token-based script model
- validation
- fixed-length reinsertion
- patch export (IPS)

Primary directories:

- `Sources/NESTextCore/ROM`
- `Sources/NESTextCore/Text`
- `Sources/NESTextCore/Extraction`
- `Sources/NESTextCore/Validation`
- `Sources/NESTextCore/Reinsertion`
- `Sources/NESTextCore/Patch`
- `Sources/NESTextCore/Definitions`
- `Sources/NESTextCore/Project`

## `NESTextDefinitions`

Definition loader and bundled metadata resources.

Responsibilities:

- load bundled JSON game definitions
- validate cross-references in definitions
- match ROMs by fingerprint/expected mapper-size constraints
- load text tables from bundled resources

Primary files:

- `Sources/NESTextDefinitions/DefinitionService.swift`
- `Sources/NESTextDefinitions/Resources/Definitions/*`
- `Sources/NESTextDefinitions/Resources/Tables/*`

## `NESTextApp`

SwiftUI macOS shell + orchestration.

Responsibilities:

- window/layout and editor workflow
- file dialogs for ROM/project/export
- view models and state management
- orchestration of core services

Primary files:

- `Sources/NESTextApp/ViewModels/ProjectController.swift`
- `Sources/NESTextApp/Services/ApplicationServices.swift`
- `Sources/NESTextApp/Views/*`

## Data Flow

1. User opens ROM.
2. `ROMImportService` loads `NESRom`.
3. `DefinitionService` selects and validates a `GameDefinition`.
4. `ExtractionService` resolves pointers and decodes tokens into `ExtractedScript`.
5. UI edits convert escape text (`[BR]`, `[PAUSE(01)]`) to token streams.
6. `ValidationService` runs per-entry and global checks.
7. `ReinsertionService` performs fixed-length overwrite.
8. App writes modified ROM and optional IPS patch.

## Core Domain Choices

- Editable truth model is `[TextToken]`, not plain `String`.
- Control codes are explicit token values with parameters.
- Definition metadata controls regions, pointers, plans, and table resources.
- Reinsertion reports include warnings/errors and never fail silently.

## v1 Constraints (Intentional)

- mapper support: mapper 0 and mapper 1
- extraction: pointer-driven only
- pointer width: 16-bit only
- reinsertion strategy: fixed-length only
- BPS export: not implemented yet

## Testing Strategy

Core tests cover:

- header parsing
- table/codec behavior
- pointer-driven extraction
- reinsertion overflow/success behavior

Fixtures are synthetic and lightweight to avoid requiring copyrighted ROMs.
