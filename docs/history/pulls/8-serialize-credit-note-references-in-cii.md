# Serialize credit note references in CII

Pull request #8

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-07-15T22:19:27Z
- Mise à jour : 2026-07-16T07:26:48Z
- Fermée : 2026-07-16T07:07:49Z
- Fusionnée : 2026-07-16T07:07:49Z
- Fusionnée par : 4e4c52
- Branche : `codex/cii-credit-note-reference` vers `master`
- Commit de fusion : `9f1d07d74044f36694dfa554fd88cfae9dee7218`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/8
- Réactions : 👍 chatgpt-codex-connector

## Description

## What changed

- serialize credit-note preceding invoice provenance as EN 16931 BG-3 in CII D16B
- emit BT-25 (`IssuerAssignedID`) and optional BT-26 (`FormattedIssueDateTime`)
- preserve the legacy automatic note when no explicit note is supplied, while avoiding duplicate notes
- prepare the backward-compatible `0.7.1` patch release

## Why

`einvoicing` 0.7.0 carried the original invoice number/date only in free text. Factur-X consumers need the machine-readable CII reference for credit notes (type 381).

## Validation

- 239 RSpec examples, 0 failures (4 existing Saxon-pending examples)
- bundled Factur-X EN16931 XSD validation
- RuboCop: 48 files, no offenses
- `gem build`: `einvoicing-0.7.1.gem`
- `git diff --check`

## Release note

Do not publish `0.7.1` until this PR is reviewed and merged.
