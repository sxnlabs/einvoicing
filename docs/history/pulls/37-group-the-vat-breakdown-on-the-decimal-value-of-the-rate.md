# Group the VAT breakdown on the decimal value of the rate

Pull request #37

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-12-28T19:16:05Z
- Mise à jour : 2026-12-28T19:21:12Z
- Fermée : 2026-12-28T19:21:10Z
- Fusionnée : 2026-12-28T19:21:10Z
- Fusionnée par : 4e4c52
- Branche : `fix/tax-breakdown-rate-key` vers `master`
- Commit de fusion : `1f25290e78ed5512bba5d993103b7cc3290f4c3c`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/37

## Description

## Why

The VAT breakdown grouped items on the Ruby object passed as `vat_rate`. A `Float` `0.20` allowance on a `BigDecimal("0.20")` line produced two 20 % breakdowns, the second one negative, while EN 16931 BR-S-08 expects one per category and rate.

## What changes

The grouping key is the decimal value of the rate. `Tax#rate` still carries the rate as the first item of the group gave it, so documents that use a single type are unaffected. A `nil` rate keeps billing zero.

## Test evidence

- New spec mixing `Float`, `BigDecimal` and `String` rates, seen failing before the fix
- `bundle exec rspec`: 391 examples, 0 failures
- `bundle exec rubocop`: no offenses

Merging this and #36 will conflict in `CHANGELOG.md` (both add under Unreleased): keep both entries.
