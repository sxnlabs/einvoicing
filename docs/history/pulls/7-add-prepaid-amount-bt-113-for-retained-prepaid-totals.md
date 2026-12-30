# Add prepaid_amount (BT-113) for retained/prepaid totals

Pull request #7

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-07-14T14:12:47Z
- Mise à jour : 2026-07-14T14:20:14Z
- Fermée : 2026-07-14T14:14:20Z
- Fusionnée : 2026-07-14T14:14:20Z
- Fusionnée par : 4e4c52
- Branche : `feature/prepaid-retention` vers `master`
- Commit de fusion : `55f01c8e77bb94fa07a80bdb6d2520e188fdece1`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/7

## Description

Ajoute un montant **déjà payé / retenu** structuré (EN16931 BT-113) pour représenter une retenue de garantie sans fausser les totaux ni la TVA.

## Pourquoi

`due_amount` valait toujours `gross_total`. Une retenue de garantie (BTP) doit réduire le **montant à payer** sans réduire le **total ni la TVA** (la TVA reste due sur le montant plein). EN16931 : `DuePayableAmount (BT-115) = GrandTotal (BT-112) − TotalPrepaidAmount (BT-113)` (BR-CO-16). Une remise (allowance) serait incorrecte — elle réduirait la base taxable.

## Changements

- **`Invoice`** — nouveau champ `prepaid_amount` (défaut `0`, coercé en BigDecimal, tolère `nil`) ; `due_amount = gross_total − prepaid_amount` ; `net_total`/`tax_total`/`gross_total`/`tax_breakdown` **inchangés**.
- **CII** (`formats/cii.rb`) — émet `<ram:TotalPrepaidAmount>` avant `DuePayableAmount` quand > 0 (ordre XSD respecté).
- **UBL** (`formats/ubl.rb`) — émet `<cbc:PrepaidAmount>` avant `PayableAmount` quand > 0.
- **`Validators::FR`** — rejette `prepaid_amount` négatif ou > `gross_total` (empêche un `DuePayableAmount` négatif dans un XML légal) + clés i18n fr/en.
- Version **0.6.0 → 0.7.0**, CHANGELOG.

## Rétrocompat

Défaut `prepaid_amount = 0` → `due_amount == gross_total` inchangé, aucun élément `TotalPrepaidAmount`/`PrepaidAmount` émis. Sortie 0.6.0 identique pour les consommateurs existants.

## Tests

rspec **232/0** (4 pending Peppol/Saxon pré-existants), rubocop clean. Assertions réelles : présence/ordre des éléments (validé XSD Nokogiri), arithmétique `DuePayable = Grand − Prepaid`, cas négatif (élément absent), bornes du validateur, coercion.

Consommé par GECOBAT (retenue de garantie → `prepaid_amount`) — cf. la reprise du Factur-X.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Fils de revue

### lib/einvoicing/validators/fr.rb:130 (non résolu)

**chatgpt-codex-connector** (2026-07-14T14:20:14Z) sur le commit `faec6e402c090eba1cae2d0866e86fcdf3775f4e`

```diff
@@ -124,6 +124,13 @@ def self.validate_invoice_fields(invoice)
           errors << { field: :bic, error: :bic_invalid,
                       message: Einvoicing::I18n.t("errors.invoice.bic_invalid") }
         end
+        if invoice.prepaid_amount.negative?
+          errors << { field: :prepaid_amount, error: :prepaid_amount_negative,
+                      message: Einvoicing::I18n.t("errors.invoice.prepaid_amount_negative") }
+        elsif invoice.prepaid_amount > invoice.gross_total
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Guard prepaid validation when lines are nil**

When validating an invoice whose `lines` are nil (for example `Invoice.new(..., lines: nil, tax_breakdown: [])` or an invoice-like object), this new comparison calls `invoice.gross_total`, which dereferences `lines.sum` before `validate_lines` can return the existing `:lines_empty` error. That breaks the validator contract that validation returns an error array rather than raising; skip the prepaid upper-bound check until lines are present, or use a safe total.

Useful? React with 👍 / 👎.

### lib/einvoicing/invoice.rb:90 (non résolu)

**chatgpt-codex-connector** (2026-07-14T14:20:14Z) sur le commit `faec6e402c090eba1cae2d0866e86fcdf3775f4e`

```diff
@@ -80,9 +83,11 @@ def gross_total
       lines.sum(BigDecimal("0"), &:gross_amount).round(2, :half_up)
     end
 
-    # Amount due (same as gross_total; override for prepayments).
+    # Amount due after deducting any retained/prepaid amount (BT-113).
+    # VAT remains due on the full gross_total — only the payable balance is reduced
+    # (EN 16931 BR-CO-16: DuePayableAmount = GrandTotal − TotalPrepaidAmount).
     def due_amount
-      gross_total
+      gross_total - prepaid_amount
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Round prepaid amounts before deriving due totals**

When `prepaid_amount` has sub-cent precision, the XML can violate the emitted BR-CO-16 arithmetic because `PrepaidAmount` and `due_amount` are rounded separately after this raw subtraction. For example, with a 10.00 gross total and `prepaid_amount: BigDecimal("0.005")`, the formatters emit `PrepaidAmount` as 0.01 but `PayableAmount`/`DuePayableAmount` as 10.00, so receivers checking the XML see 10.00 != 10.00 - 0.01; normalize BT-113 to the same currency precision before computing the due balance.

Useful? React with 👍 / 👎.

### lib/einvoicing/invoice.rb:39 (non résolu)

**chatgpt-codex-connector** (2026-07-14T14:20:14Z) sur le commit `faec6e402c090eba1cae2d0866e86fcdf3775f4e`

```diff
@@ -35,13 +35,15 @@ module Einvoicing
     :bic,
     :document_type,
     :original_invoice_number,
-    :original_invoice_date
+    :original_invoice_date,
+    :prepaid_amount
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Propagate prepaid amounts through Invoiceable**

For Rails models using the provided concern, adding `prepaid_amount` only to `Invoice` leaves `Invoiceable#to_einvoice` still constructing invoices without that value, even when the record has a `prepaid_amount` column or method. In that path `to_cii_xml`, `to_ubl_xml`, and `to_facturx` silently omit BT-113 and keep the payable amount at the gross total, so the new retained/prepaid feature is unavailable through the advertised Rails integration unless users override the whole conversion.

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-07-14T14:20:14Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `faec6e402c`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>
