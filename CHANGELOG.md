# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.13.0] - 2026-12-28

### Added
- `FacturX.embed` reads the PDF it wrote back and raises `Einvoicing::Errors::FacturXIdentificationMissing` when its XMP does not declare PDF/A-3 and the requested Factur-X profile, instead of returning an invoice no recipient would recognise

### Fixed
- UBL credit notes had a `CreditNote` root but `Invoice` content, which the UBL 2.1 schema and Peppol BIS refuse. They now write `cbc:CreditNoteTypeCode`, `cac:CreditNoteLine` with `cbc:CreditedQuantity`, and `cac:BillingReference` before the parties. A `CreditNote` has no `cbc:DueDate`: the due date (BT-9) is written as `cac:PaymentMeans/cbc:PaymentDueDate`, with the payment means code `1` (instrument not defined) when the document has none, so `cac:PaymentMeans` now appears on such a credit note. Invoices are unchanged byte for byte
- The VAT breakdown grouped on the Ruby object given as `vat_rate`, so equal rates of different types (a `Float` `0.20` allowance on a `BigDecimal("0.20")` line) made two breakdowns for one rate, which EN 16931 BR-S-08 refuses. Rates are now grouped on their decimal value
- With hexapdf 1.13, `FacturX.embed` and `to_facturx` returned a PDF without its PDF/A-3b and Factur-X identification (`pdfaid:*`, `fx:*`), and raised no error: the XML was still attached, but a validator no longer saw a Factur-X invoice. hexapdf 1.13 regenerates the XMP metadata of every PDF 2.0, and it raises the document to 2.0 while writing. The document is now set to PDF 1.7, as PDF/A-3 requires, before that step. Works with hexapdf 1.12 and 1.13. PDFs produced with 1.13 have to be generated again
- The title, author, subject, keywords, creator and creation date of a source PDF that stated them only in its XMP metadata were lost. They are now copied to the information dictionary, whose own entries win. A creation date without a day, a time or an offset is left out rather than completed. XMP properties written as RDF attributes are not copied. An XMP that cannot be read is ignored and never prevents the invoice from being produced
- A source PDF whose catalog declares version 2.0 kept that version, which PDF/A-3 does not allow
- `FacturX.embed` on a PDF that already was a Factur-X attached a second `factur-x.xml` next to the first. The new invoice now replaces every earlier one, in the attachments and in `/AF`, including in files that published versions of this gem embedded twice. All other attachments are kept, two of the same name included, and the attachment names are sorted as PDF requires
- `FacturX.embed` dropped the other files associated with the source document (`/AF`). They are now kept, after the invoice

## [0.12.0] - 2026-12-26

### Added
- `notes:` on `Invoice`, an array of `Einvoicing::Note` (`content`, BT-22, and an optional UNTDID 4451 `subject_code`, BT-21). CII writes one `ram:IncludedNote` per note, `ram:Content` then `ram:SubjectCode`. UBL writes one `cbc:Note` per note, the code at the head of the text between hashes (`#ABU#…`), as the EN 16931 UBL binding does. Notes with blank content are left out, and a blank `subject_code` means no code. A retention of guarantee can now be stated as XP Z12-014 use case 26 wants it, with an `ABU` note
- `payment_terms:` on `Invoice` (BT-20): `ram:SpecifiedTradePaymentTerms/ram:Description` in CII, before `ram:DueDateDateTime`, and `cac:PaymentTerms/cbc:Note` in UBL. CII used to write the payment terms block only for a `due_date`; it is now written when either is present, which also satisfies BR-CO-25 on an invoice with an amount due and no due date
- `Invoice#document_notes` lists every note the documents state, the legacy `note` first

### Changed
- `note:` is kept and means a note without a subject code, written before `notes`. On a credit note it still replaces the default "Credit note for invoice …" note; `notes` alone are written after that default note instead of replacing it. A whitespace-only `note` is no longer written as an empty `cbc:Note` in UBL. Documents built without `notes` or `payment_terms` are unchanged
- Peppol BIS accepts a single document-level note between parties that are not both German (PEPPOL-EN16931-R002). The UBL generator writes every note it is given, so with more than one `Validators::Peppol` reports R002

## [0.11.0] - 2026-12-06

### Added
- `rounding_amount` on `Invoice` (BT-114, `ram:RoundingAmount` in CII / `cbc:PayableRoundingAmount` in UBL), positive or negative, added to the amount due (BR-CO-16: `DuePayableAmount = GrandTotal − TotalPrepaidAmount + RoundingAmount`) while the gross total stays net + VAT. VAT is computed once on the net total (BR-S-09), so some paid totals are out of reach: at 20 % a 0.02 € net gives 0.02 € and 0.03 € gives 0.04 €, and an invoice settled by a 0.03 € payment could not say so. It now states 0.02 € gross, 0.03 € prepaid, 0.01 € rounding, 0.00 € due. Both elements are left out at zero, so existing documents are unchanged byte for byte
- The FR validator accepts a prepaid amount up to `gross_total + rounding_amount`, and refuses a rounding of one currency unit or more (`rounding_amount_out_of_range`): the coarsest rounding in use, to a whole unit, never reaches one, and a larger difference is a price change that belongs in an allowance or a charge, which carry their VAT

## [0.10.0] - 2026-11-22

### Changed
- Ruby 3.3 or later is now required. Ruby 3.2 reached its end of life in March 2026, and the development toolchain (prism 2.1, pulled by RuboCop) no longer installs on it. Applications still on Ruby 3.2 keep working with 0.9.x

## [0.9.4] - 2026-10-14

### Fixed
- Unit prices kept only two decimals. The item net price (BT-146) went out through the same `%.2f` as every amount, so a line of 1 512 000 eggs at 0.0095 € said `0.01` in `ram:ChargeAmount` (CII) and `cbc:PriceAmount` (UBL) while its line total said 14 364.00 €: 756 € off, and the Peppol rule PEPPOL-EN16931-R120 rejects the UBL. EN 16931 holds amounts to two decimals but sets no such limit on prices: a price now keeps every decimal it carries and never shows fewer than two (`0.0095`, `14.00`, `14.50`). Every amount stays at two decimals
- Quantities (BT-129) went through `Float` and four decimals, so `8.915839` came out as `8.9158` while the line total used the real quantity. They are now written from the `BigDecimal` with every decimal (`5`, `2.5`, `8.915839`)

## [0.9.3] - 2026-08-31

### Fixed
- Declare `bigdecimal` and `rexml` as runtime dependencies. Both are required from `lib/` but neither was declared, so `require "einvoicing"` raised `LoadError: cannot load such file -- bigdecimal` in any consumer bundle that did not carry them, and Peppol validation failed on `rexml/document`. `rexml` is floored at 3.3.6, the release that fixed its parsing DoS.

## [0.9.2] - 2026-08-06

### Fixed
- CII announced a SIRET under `schemeID="0002"`, which is SIRENE — the nine-digit SIREN. A fourteen-digit SIRET now goes out as `0009`, the ISO 6523 code that actually labels it. Neither the XSD nor the EN 16931 Schematron catches the mismatch, because both values are just strings to them; a Plateforme Agréée checks it, and refuses the document. Chorus Pro keeps the literal `SIRET` scheme it predates the codelist with

## [0.9.1] - 2026-08-06

### Added
- Link to the online Factur-X validator in the README — runs entirely client-side with no upload required

### Fixed
- CII no longer emits an empty `ram:BuyerReference` when no payment reference is set. It falls back to the invoice number, as UBL already did — the two formats produced different documents for the same invoice, and an empty BT-10 is rejected by Chorus Pro, which requires it
- French VAT numbers are now checked against their control key, not just their shape. `FR83552032534` has the right form and the right SIREN but the wrong key (it is 27), and the validator accepted it — a number that VIES and any tax administration rejects. The key is derived as `(12 + 3 × (SIREN mod 97)) mod 97` and the embedded SIREN must pass Luhn
- The official French structure is `FR` + 2 characters + 9 digits, and those two characters may be alphanumeric. Only a numeric key follows the published formula, so an alphanumeric one is still accepted on its shape and its SIREN — refusing it would reject valid invoices
- Every French identifier used in the test fixtures, the sample scripts and the documented examples was regenerated: all but one carried an invalid check key or a SIREN failing Luhn, which is precisely why the gap went unnoticed

## [0.9.0] - 2026-08-05

Everything here comes from a batch of 15 deliberately hostile Factur-X invoices
(multi-rate, reverse charge, 500 lines, DOM rates, foreign currency) run through
the XSD, the PDF/A-3 container checks and a hand-recomputed EN 16931 rule set.
Four of the five findings were ours.

### Added
- The full EN 16931 VAT category set (BT-118) on `LineItem`, `AllowanceCharge` and `Tax`: `:standard` (S), `:zero_rated` (Z), `:exempt` (E), `:reverse_charge` (AE), `:intra_community` (K), `:export` (G), `:not_subject` (O). An unknown category now raises instead of silently emitting `S`
- VAT exemption reason (BT-120) and reason code (BT-121), emitted as `ram:ExemptionReason` / `ram:ExemptionReasonCode` in CII and `cbc:TaxExemptionReason` / `cbc:TaxExemptionReasonCode` in UBL. AE, K, G and O default to their VATEX code (`VATEX-EU-AE`, `VATEX-EU-IC`, `VATEX-EU-G`, `VATEX-EU-O`); E takes the caller's, with `Einvoicing::Tax::VATEX_FR_FRANCHISE` provided for the art. 293 B franchise. S and Z never carry one (BR-Z-10)
- `tax_exchange_rate` on `Invoice`, plus `#tax_accounting_currency?` and `#tax_total_in_tax_currency`. When BT-6 differs from BT-5, CII now emits `ram:TaxCurrencyCode` and a second `ram:TaxTotalAmount` in the accounting currency (BT-111), and UBL a second `cac:TaxTotal` — BR-53
- `Einvoicing::Validators::FR.valid_vat_rate?`, and FR validator checks for a missing exemption reason (BR-E-10, BR-AE-10, BR-IC-10, BR-G-10, BR-O-10) and for a declared accounting currency with no exchange rate (BR-53)

### Fixed
- Each VAT category's tax amount (BT-117) is now derived from its rounded taxable base (BT-116 × BT-119) instead of summing the rounded per-line VAT. The two agree on small invoices and drift apart on large ones — a 500-line invoice was off by 3 and 15 cents on two categories, which a strict BR-S-09 check rejects outright
- The FR validator no longer rejects a counterparty's own VAT number. It now validates against the party's country (BT-40 / BT-55), with patterns for the 27 member states plus XI; every intra-Community and reverse-charge invoice used to fail on the buyer's VAT number
- The French VAT rate list now includes the rates the "20 / 10 / 5.5 / 0" shortlist leaves out: 2.1 % (press, reimbursable medicine), the DOM rates 8.5 %, 1.75 % and 1.05 %, and the Corsican rates 13 % and 0.9 %. Comparison moved to `BigDecimal` at 4 decimals so 1.05 % and 1.75 % stop colliding
- Exempt, reverse-charge and out-of-scope categories now bill 0 % whatever rate was passed in, so `RateApplicablePercent` and `CalculatedAmount` can no longer disagree
- `Invoice#with` no longer returns an invoice with a nil `tax_breakdown` on Ruby 3.2. It relied on `Data#with` calling `#initialize`, which only holds from Ruby 3.3 on; on 3.2 the members are copied straight across, so the deliberate `tax_breakdown: nil` was written as-is and every total derived from it raised `NoMethodError`. Broken since 0.8.0 for `#with(lines:)`, `#with(allowances:)` and `#with(charges:)` — the gem declares `>= 3.2`

## [0.8.1] - 2026-07-25

### Fixed
- Packaged files are no longer shipped with the maintainer's private file mode. `gem build` copies each file's mode from the working tree and git records only the executable bit, so files sitting at 0600 in a checkout shipped as 0600 and the gem failed to load for any non-root user — `cannot load such file -- .../lib/einvoicing/errors`. Affects every release built from a checkout with a restrictive umask; a spec now fails the build before such a gem can be pushed

## [0.8.0] - 2026-07-25

### Added
- Document-level allowances (BG-20) and charges (BG-21) via `Einvoicing::AllowanceCharge`, passed to `Invoice` as `allowances:` and `charges:` — emitted as `ram:SpecifiedTradeAllowanceCharge` in CII and `cac:AllowanceCharge` in UBL, with reason (BT-97/BT-104), reason code (BT-98/BT-105), base amount (BT-93/BT-100) and percentage (BT-94/BT-101)
- `Invoice#line_total` (BT-106), `#allowance_total` (BT-107) and `#charge_total` (BT-108); `#net_total` is now BT-109 (`line_total − allowance_total + charge_total`, BR-CO-13) and the VAT breakdown adjusts each category's taxable base and VAT accordingly (BR-CO-10 to BR-CO-12)
- `einvoicing_allowances` / `einvoicing_charges` hooks on `Einvoicing::Invoiceable` (both default to `[]`)
- FR validator checks on allowances and charges: non-negative amount, reason or reason code required (BR-33 / BR-38), known French VAT rate

### Fixed
- `Invoice#with` recomputes the tax breakdown when `lines`, `allowances` or `charges` change, instead of carrying the stale one over to the copy — pass `tax_breakdown:` explicitly to keep a custom breakdown

## [0.7.1] - 2026-07-16

### Fixed
- CII credit notes now emit the preceding invoice number (BT-25) and optional issue date (BT-26) as a machine-readable EN 16931 BG-3 reference while retaining the legacy human-readable note when no explicit invoice note is provided

## [0.7.0] - 2026-07-14

### Added
- `prepaid_amount` on `Invoice` (BT-113 `TotalPrepaidAmount` in CII / `PrepaidAmount` in UBL) so a retained/prepaid amount (e.g. retenue de garantie) reduces the amount due (BR-CO-16: `DuePayableAmount = GrandTotal − TotalPrepaidAmount`) without affecting the taxable base or VAT totals
- CII profile support: `:chorus_pro` and `:en16931` selectable per invoice

### Fixed
- CII `schemeID` SIRET correctly emitted for Chorus Pro
- `PaymentMeans` is now required when generating CII/UBL

## [0.6.0] - 2026-03-14

### Changed
- Codebase aligned on `rubocop-rails-omakase` standards
- Locale strings extracted into `config/locales/*.yml` (English + French)

## [0.5.0] - 2026-03-14

### Fixed
- Removed stale `spec/einvoicing/siret_lookup_spec.rb` (referenced old `Einvoicing::SiretLookup` class)
- Peppol validator spec now asserts 0 errors for a valid BIS 3.0 invoice and verifies error messages are non-empty

### Added
- `spec/einvoicing_spec.rb` — facade API specs (`Einvoicing.xml`, `.validate`, `.process`)

## [0.4.0] - 2026-03-13

### Added
- `Einvoicing.xml(invoice, format: :cii | :ubl)` — top-level XML generation
- `Einvoicing.embed(pdf, invoice_or_xml)` — top-level Factur-X embedding
- `Einvoicing.validate(invoice, market: :fr)` — top-level validation
- `Einvoicing.process(invoice, format:, market:, pdf:)` — full pipeline, never raises
- `Einvoicing::FR::SiretLookup.find(siren)` — SIRET lookup via French government API (no auth, stdlib only)
- `Einvoicing::FR::SiretLookup.enrich!(party)` — auto-fills SIRET on a Party from its SIREN
- `Einvoicing::Validators::Peppol.validate_ubl(xml)` — Peppol BIS 3.0 Schematron validation (requires Java + Saxon-HE 12)
- `Einvoicing::Errors::JavaNotFound`, `Einvoicing::Errors::ValidationError`
- `lib/einvoicing/fr.rb` — FR submodule entrypoint

## [0.3.0] - 2026-03-13

### Added
- Credit notes (`document_type: :credit_note`, TypeCode 381) in CII and UBL
- BillingReference in UBL credit notes referencing original invoice
- IBAN and BIC format validation in FR validator
- TaxCurrencyCode support in UBL for non-EUR invoices
- XSD schema validation in test suite
- BuyerReference always emitted in UBL (EN 16931 BT-10 compliance, fallback to invoice_number)

## [0.2.0] - 2026-03-13

### Added
- i18n error messages with English and French translations
- Payment means support (IBAN, BIC, payment type code) in CII and UBL
- Ruby symbol error codes in validators (`{ field:, error:, message: }`)
- Configurable validator in Invoiceable concern (`einvoicing_validator=`)
- ELI5 documentation in docs/eli5-e-invoicing.md

### Fixed
- PDF/A-3 conformance: bundled sRGB ICC profile for OutputIntent (Mustang PDF:valid)
- BigDecimal arithmetic throughout (was Float — rounding errors on financial totals)
- CII element ordering: URIUniversalCommunication before SpecifiedTaxRegistration
- Reverse charge: category: :reverse_charge instead of sentinel -1; emits RateApplicablePercent 0
- BuyerReference emitted in ApplicableHeaderTradeAgreement
- Empty XML elements suppressed by XMLBuilder
- SIREN/SIRET examples in sample script use known-valid Luhn values
- Gemfile.lock excluded from gem package

### Changed
- Validator errors now return `Array<Hash>` with `:field`, `:error`, `:message` keys
- All monetary amounts use BigDecimal (breaking change for Float inputs: wrap in BigDecimal())

## [0.1.0] - 2026-03-13

### Added
- Core invoice data model (`Invoice`, `Party`, `LineItem`, `Tax`) using Ruby 3.2 `Data.define`
- CII D16B XML generator (`Einvoicing::Formats::CII`) — EN 16931 / Factur-X EN16931 profile
- UBL 2.1 XML generator (`Einvoicing::Formats::UBL`) — EN 16931 / Peppol BIS Billing 3.0
- Factur-X embedding (`Einvoicing::Formats::FacturX`) — embeds CII XML into PDF/A-3 via hexapdf
- French validators (`Einvoicing::Validators::FR`) — SIREN, SIRET (Luhn), TVA format, invoice number
- Rails concern (`Einvoicing::Invoiceable`) — `to_cii_xml`, `to_ubl_xml`, `to_facturx`, `einvoicing_valid?`
- Rails engine (`Einvoicing::Rails::Engine`)
- Zero runtime dependencies beyond hexapdf (stdlib-only XML generation via internal builder)
- RSpec test suite

[Unreleased]: https://github.com/sxnlabs/einvoicing/compare/v0.8.1...HEAD
[0.8.1]: https://github.com/sxnlabs/einvoicing/compare/v0.8.0...v0.8.1
[0.8.0]: https://github.com/sxnlabs/einvoicing/compare/v0.7.1...v0.8.0
[0.7.1]: https://github.com/sxnlabs/einvoicing/compare/v0.7.0...v0.7.1
[0.1.0]: https://github.com/sxnlabs/einvoicing/releases/tag/v0.1.0
