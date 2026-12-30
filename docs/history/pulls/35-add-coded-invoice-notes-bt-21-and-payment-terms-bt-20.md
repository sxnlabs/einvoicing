# Add coded invoice notes (BT-21) and payment terms (BT-20)

Pull request #35

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-12-26T22:44:02Z
- Mise à jour : 2026-12-27T02:33:20Z
- Fermée : 2026-12-26T22:47:53Z
- Fusionnée : 2026-12-26T22:47:53Z
- Fusionnée par : 4e4c52
- Branche : `feature/notes-subject-code` vers `master`
- Commit de fusion : `18aa774fc3ecfaf9d198a78db2f4423c0957ec8b`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/35
- Réactions : 👍 4e4c52

## Description

## Why
GECOBAT has to state a retention of guarantee as XP Z12-014 (annex A V1.2) use case 26 describes it: the full gross total, an `ABU` note (BT-21/BT-22) explaining the retention, and payment terms (BT-20) saying which part is paid on receipt and which part when the retention is released. 0.11.0 writes one uncoded note and no payment terms text, and writes the CII payment terms block only when there is a `due_date`.

## What changes
- `Einvoicing::Note = Data.define(:content, :subject_code)`, subject code optional (UNTDID 4451).
- `Invoice` gains `notes:` (array of `Note`) and `payment_terms:` (String). `note:` is unchanged and means an uncoded note written before `notes`. `Invoice#document_notes` lists what the documents state; blank notes are dropped. Kept apart in storage so `#with` never duplicates notes.
- **CII**: one `ram:IncludedNote` per note, `ram:Content` then `ram:SubjectCode` (order of `ram:NoteType`). `ram:SpecifiedTradePaymentTerms/ram:Description` before `ram:DueDateDateTime`, written whenever either is present.
- **UBL**: one `cbc:Note` per note, the code as a `#ABU#` prefix (EN 16931 UBL binding, also used by XRechnung). `cac:PaymentTerms/cbc:Note` right after `cac:PaymentMeans`.
- **Credit note default note**: `note:` still replaces "Credit note for invoice …" (existing specs untouched); `notes:` alone are written *after* the default note.
- The Mustang sample now uses `payment_terms` and two coded notes (PMT, PMD), so the CI Factur-X job checks them.

## Known limit
Peppol BIS allows only one document-level note between non-German parties (PEPPOL-EN16931-R002). The UBL generator writes every note it is given; a spec pins that `Validators::Peppol` reports R002 with two notes. Documented in README and CHANGELOG.

## Checks
- `bundle exec rspec`: 385 examples, 0 failures (Peppol specs run locally with Saxon: one ABU note + payment terms pass, two notes report R002)
- `bundle exec rubocop`: no offenses
- `ruby script/check_isolated_load.rb --project .`: OK
- Mustang 2.22.0 on the sample PDF and on four CII variants (use case 26 with and without due date, credit note with notes, legacy note + notes): `XML:valid`, `PDF:valid`, only the notices already present on master
- Each new spec seen red: before the code, and by mutation (notes replacing the credit default, terms only with a due date, Description after DueDate, no blank filter, no UBL prefix)

Version bump to 0.12.0 follows in the `Release 0.12.0` commit after merge, as for 0.11.0.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_015HeHg6dLWECdAu8EzT5V4t


## Commentaires

**4e4c52** (2026-12-26T22:47:49Z)

Review Claude OK sur `bbdaf06` : le seul constat (code de sujet vide écrit en `ram:SubjectCode` vide) est corrigé dans ce commit.
