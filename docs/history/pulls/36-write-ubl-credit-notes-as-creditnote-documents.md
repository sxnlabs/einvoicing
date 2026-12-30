# Write UBL credit notes as CreditNote documents

Pull request #36

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-12-28T19:05:03Z
- Mise à jour : 2026-12-28T19:18:09Z
- Fermée : 2026-12-28T19:18:07Z
- Fusionnée : 2026-12-28T19:18:07Z
- Fusionnée par : 4e4c52
- Branche : `fix/ubl-credit-note` vers `master`
- Commit de fusion : `2b187b5a44bbaa27a1b3c9e4fefe4cc8e6fbac42`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/36

## Description

## Why

`Formats::UBL` wrote a credit note with a `CreditNote` root but `Invoice` content (`cbc:InvoiceTypeCode`, `cbc:DueDate`, `cac:InvoiceLine`, `cac:BillingReference` after the parties). The UBL 2.1 schema and the EN 16931 / Peppol BIS 3 UBL binding refuse that document.

## What changes

For `document_type: :credit_note`:

- `cbc:CreditNoteTypeCode` 381, `cac:CreditNoteLine` with `cbc:CreditedQuantity`
- `cac:BillingReference` before the supplier party
- the due date (BT-9) goes to `cac:PaymentMeans/cbc:PaymentDueDate`, since a `CreditNote` has no `cbc:DueDate`

One behaviour to review: a credit note with a due date and no `payment_means_code` now gets a `cac:PaymentMeans` with code `1` (instrument not defined), because the code is mandatory there and the date would otherwise be lost.

Invoice output is unchanged. The gem has no UBL reader, so there is nothing to update on that side.

## Test evidence

- New specs seen failing before the fix (5 writer specs, 1 Peppol schematron spec)
- `bundle exec rspec`: 393 examples, 0 failures, 0 pending (Peppol schematron specs run, including the credit note)
- `bundle exec rubocop`: no offenses
- Invoice variants generated before and after the change are byte-identical (`cmp`)
- Credit notes (full, without payment means, without due date) and an invoice validate against the OASIS UBL 2.1 XSDs (run locally, the XSDs are not in the repository)
