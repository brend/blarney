# Definition Schema (v1)

This document defines the JSON schema currently supported by Blarney's implementation.

It reflects the code in:

- `Sources/NESTextCore/Definitions/GameDefinition.swift`
- `Sources/NESTextCore/Text/TableLoader.swift`
- `Sources/NESTextDefinitions/DefinitionService.swift`

## Scope

This is the v1 contract for:

- game definition JSON (`GameDefinition`)
- text table JSON (`TextTable`)

The format is definition-driven and intentionally constrained for Milestone 1.

## Game Definition JSON

Top-level object:

```json
{
  "id": "string",
  "title": "string",
  "romFingerprint": { ... } | null,
  "textTables": [ ... ],
  "textRegions": [ ... ],
  "pointerTables": [ ... ],
  "extractionPlans": [ ... ],
  "reinsertionPlans": [ ... ],
  "fontDefinition": { ... } | null
}
```

## `romFingerprint`

```json
{
  "prgCrc32": 1234567890,
  "fullSha256": "hex string",
  "expectedMapper": 0,
  "expectedPRGSize": 16384
}
```

All fields are optional.

Matching behavior:

- if a field is present, it must match
- if absent, it is ignored

## `textTables[]`

```json
{
  "id": "main-table",
  "type": "json",
  "resource": "example-main-table.json"
}
```

Constraints:

- `type` must be `"json"` in v1
- `resource` must resolve to a bundled resource under `Resources/Tables`

## `textRegions[]`

```json
{
  "id": "dialogue-region",
  "name": "Dialogue",
  "bank": 0,
  "offsetStart": 256,
  "offsetEnd": 4096,
  "terminationMode": {
    "type": "terminated",
    "byte": "FF"
  },
  "pointerTableID": "dialogue-pointers"
}
```

Rules:

- `offsetStart` and `offsetEnd` are PRG ROM offsets
- `bank` is optional in schema, but required for some pointer bank modes
- `pointerTableID` is required for pointer-driven extraction in v1

### `terminationMode`

Supported forms:

```json
{ "type": "fixedLength", "length": 16 }
```

```json
{ "type": "terminated", "byte": "FF" }
```

```json
{ "type": "bitmaskTerminated", "mask": "C0", "value": "C0" }
```

```json
{ "type": "custom" }
```

Notes:

- `byte` accepts integer `0..255` or hex string (`"FF"`, `"0xFF"`, `"$FF"`)
- `mask`/`value` accept integer `0..255` or hex string forms
- `bitmaskTerminated` ends an entry when `(byte & mask) == value`
- `custom` parses but is not executable in v1 extraction/reinsertion

## `pointerTables[]`

```json
{
  "id": "dialogue-pointers",
  "locationStart": 0,
  "locationEnd": 8,
  "pointerSize": 2,
  "baseAddress": 32768,
  "bankMode": {
    "type": "fixed",
    "bank": 0
  },
  "entryCount": 4
}
```

### `bankMode`

Supported forms:

```json
{ "type": "fixed", "bank": 0 }
```

```json
{ "type": "sameAsRegion" }
```

```json
{ "type": "explicit", "banks": [0, 0, 1, 1] }
```

v1 execution constraints:

- `pointerSize` must be `2`
- extraction mode is pointer-driven only

## `extractionPlans[]`

```json
{
  "id": "main-dialogue",
  "regionID": "dialogue-region",
  "tableID": "main-table",
  "mode": "pointer-driven"
}
```

Constraints:

- `mode` must be `"pointer-driven"` in v1
- `regionID` and `tableID` must resolve

## `reinsertionPlans[]`

```json
{
  "id": "main-dialogue-writeback",
  "regionID": "dialogue-region",
  "strategy": "fixedLength"
}
```

Supported `strategy` enum values:

- `fixedLength`
- `repackRegion`
- `repointToFreeSpace`

v1 execution constraint:

- only `fixedLength` is implemented

## `fontDefinition`

Currently informational only.

```json
{
  "id": "font-id",
  "resource": "font-resource"
}
```

## Text Table JSON

Top-level object:

```json
{
  "id": "main-table",
  "terminator": "FF",
  "mappings": [ ... ],
  "controlCodes": [ ... ]
}
```

## `terminator`

Accepted forms:

- integer `0..255`
- hex string (`"FF"`, `"0xFF"`, `"$FF"`)

## `mappings[]`

```json
{
  "bytes": ["41"],
  "value": "A"
}
```

Constraints:

- `bytes` is one or more bytes
- each byte accepts integer `0..255` or hex string
- `value` is the display glyph/string for decode

Notes:

- multi-byte mappings are supported by the codec
- duplicate `value` entries can make reverse encoding ambiguous and should be avoided

## `controlCodes[]`

```json
{
  "name": "PAUSE",
  "bytes": ["FD"],
  "parameterLength": 1
}
```

Fields:

- `name`: string identifier used in escape syntax
- `bytes`: one or more bytes that identify the control code
- `parameterLength`: integer `>= 0` (defaults to `0` if omitted)

## Runtime Validation

In addition to decoding, the app applies schema/reference checks:

- extraction plan references must resolve (`regionID`, `tableID`)
- region pointer table references must resolve (`pointerTableID`)
- reinsertion plan region references must resolve (`regionID`)

At extraction/reinsertion time, additional runtime checks apply:

- pointer resolution must stay in bounds
- pointer targets must remain within declared region range
- terminated strings must find terminator before region end
- fixed-length reinsertion must fit source slot

## Minimal Valid Example

```json
{
  "id": "example.game.mapper0",
  "title": "Example Game (Mapper 0)",
  "romFingerprint": {
    "expectedMapper": 0,
    "expectedPRGSize": 16384
  },
  "textTables": [
    { "id": "main-table", "type": "json", "resource": "example-main-table.json" }
  ],
  "pointerTables": [
    {
      "id": "dialogue-pointers",
      "locationStart": 0,
      "locationEnd": 8,
      "pointerSize": 2,
      "baseAddress": 32768,
      "bankMode": { "type": "fixed", "bank": 0 },
      "entryCount": 4
    }
  ],
  "textRegions": [
    {
      "id": "dialogue-region",
      "name": "Dialogue",
      "bank": 0,
      "offsetStart": 256,
      "offsetEnd": 4096,
      "terminationMode": { "type": "terminated", "byte": "FF" },
      "pointerTableID": "dialogue-pointers"
    }
  ],
  "extractionPlans": [
    { "id": "main-dialogue", "regionID": "dialogue-region", "tableID": "main-table", "mode": "pointer-driven" }
  ],
  "reinsertionPlans": [
    { "id": "main-dialogue-writeback", "regionID": "dialogue-region", "strategy": "fixedLength" }
  ],
  "fontDefinition": null
}
```

## Compatibility Guidance

When extending schema in future milestones:

- prefer additive fields
- keep existing enum values stable
- keep current byte parsing flexibility (int and hex string)
- gate new execution features behind explicit plan/strategy modes
