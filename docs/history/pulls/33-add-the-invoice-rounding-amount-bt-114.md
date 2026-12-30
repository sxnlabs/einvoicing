# Add the invoice rounding amount (BT-114)

Pull request #33

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-12-06T10:16:34Z
- Mise à jour : 2026-12-06T10:22:53Z
- Fermée : 2026-12-06T10:22:51Z
- Fusionnée : 2026-12-06T10:22:51Z
- Fusionnée par : 4e4c52
- Branche : `feature/rounding-amount` vers `master`
- Commit de fusion : `f15081b116bf96025b2a1c6f724c84d5db65e6ea`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/33
- Réactions : 👍 chatgpt-codex-connector

## Description

## Le problème

Topdiag émet des factures acquittées dont le TTC doit égaler, au centime, ce que Stripe a encaissé. La TVA est calculée une fois sur le HT (BR-S-09) : à 20 %, aucun HT entier en centimes ne donne un TTC ≡ 3 (mod 6) centimes. Exemple : 0,03 € encaissé, mais HT 0,02 → TTC 0,02 et HT 0,03 → TTC 0,04. La facture ne pouvait pas dire ce qui a été payé.

EN 16931 prévoit l'arrondi BT-114 pour ça : le TTC (BT-112) reste HT + TVA, et l'arrondi s'ajoute au montant à payer (BR-CO-16 : `DuePayable = GrandTotal − TotalPrepaid + Rounding`).

Exemple : HT 0,02, TVA 0,00, TTC 0,02, acompte 0,03, arrondi +0,01, à payer 0,00.

## Ce que fait chaque format

- **`Invoice`** : `rounding_amount` (BT-114), `BigDecimal`, défaut 0, converti comme `prepaid_amount` (nil → 0), signe libre. `due_amount` = `gross_total − prepaid_amount + rounding_amount` ; `gross_total` ne bouge pas.
- **CII** : `ram:RoundingAmount` entre `TaxTotalAmount` et `GrandTotalAmount`, la place que lui donne l'XSD Factur-X EN16931 embarqué ; deux décimales, signe conservé.
- **UBL** : `cbc:PayableRoundingAmount` (avec `currencyID`) entre `PrepaidAmount` et `PayableAmount`, séquence UBL 2.1.
- Les deux éléments sont omis quand l'arrondi vaut zéro : sur trois factures (simple, avec acompte, petit montant), le CII et l'UBL générés sont identiques octet pour octet à ceux de `master`.
- **Adaptateur PPF** : il transmet `montantHT`, `montantTVA` et `montantTTC` (BT-112), aucun montant à payer ; rien à changer.

## Le validateur FR

- `prepaid_amount_exceeds_total` compare l'acompte à `gross_total + rounding_amount` : 0,03 payé sur 0,02 + 0,01 passe, 0,04 est refusé, et un arrondi négatif réduit d'autant le plafond.
- Nouvelle règle `rounding_amount_out_of_range` : `|rounding_amount| < 1` unité de la devise. L'arrondi le plus grossier en usage (à l'unité entière) n'atteint jamais une unité ; au-delà, c'est un changement de prix, qui doit passer par une remise ou des frais (BG-20 / BG-21) parce qu'eux portent leur TVA. Messages en et fr.

## Tests

- `Invoice` : défaut, arrondi positif et négatif, conversion, nil.
- CII : ordre exact des enfants de la `MonetarySummation`, montants (0.01 / 0.02 / 0.03 / 0.00 et −0.01 / 0.04 / 0.03 / 0.00), validation XSD Factur-X EN16931 dans les deux cas ; sans arrondi, aucun élément et document identique.
- UBL : ordre de `LegalMonetaryTotal`, signe conservé, document identique sans arrondi.
- Peppol : la facture avec arrondi passe le Schematron Peppol (vérifié en local avec Saxon-HE 12.9 ; la CI saute ces specs faute de Saxon). Ce XSLT ne porte que les règles PEPPOL-EN16931-R*, pas BR-CO-16 : l'arithmétique est couverte par les specs unitaires.
- Factur-X : un PDF embarquant la facture avec arrondi contient `RoundingAmount` et son XML reste valide contre l'XSD.
- Validateur : acompte = brut + arrondi accepté, au-dessus refusé, arrondi de ±1 ou plus refusé, ±0,99 accepté.

Pas de bump de version : la release se fait après le merge.

🤖 Generated with [Claude Code](https://claude.com/claude-code)


## Fils de revue

### lib/einvoicing/invoice.rb:78 (résolu, obsolète)

**chatgpt-codex-connector** (2026-12-06T10:19:48Z) sur le commit `f330008e41a9719f271481a9ee9b931c2d6ce9be`

```diff
@@ -73,7 +74,8 @@ def initialize(invoice_number:, issue_date:, seller:, buyer:, lines:,
         document_type: document_type,
         original_invoice_number: original_invoice_number,
         original_invoice_date: original_invoice_date,
-        prepaid_amount: prepaid_amount.nil? ? BigDecimal(0) : BigDecimal(prepaid_amount.to_s)
+        prepaid_amount: prepaid_amount.nil? ? BigDecimal(0) : BigDecimal(prepaid_amount.to_s),
+        rounding_amount: rounding_amount.nil? ? BigDecimal(0) : BigDecimal(rounding_amount.to_s)
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Normalize rounding precision before calculating the amount due**

When `rounding_amount` contains sub-cent precision, the constructor preserves it and the FR validator accepts it, but the XML generators format the rounding and payable amounts independently to two decimals. For example, an invoice with a gross total of `0.02`, no prepayment, and `rounding_amount: BigDecimal("0.005")` generates UBL amounts of `0.02` gross, `0.01` rounding, and `0.02` payable; the same inconsistency occurs in CII. This violates the stated BR-CO-16 equation and can cause downstream rejection. Normalize the rounding amount to two decimals before using it in calculations, or reject excess precision during validation.

Useful? React with 👍 / 👎.

<!-- codex-code-review-finding:v1 -->

**4e4c52** (2026-12-06T10:20:57Z) sur le commit `f330008e41a9719f271481a9ee9b931c2d6ce9be`

Corrigé dans b3995b4 : l'arrondi est ramené au centime (half up) à la construction, comme tout montant des documents ; spec ajoutée (0,005 → 0,01, DuePayableAmount 0.03).

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-12-06T10:19:48Z)

<!-- codex-review-receipt:v1 -->


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `f330008e41`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>

**4e4c52** : COMMENTED (2026-12-06T10:20:57Z)

**4e4c52** : COMMENTED (2026-12-06T10:22:48Z)

Review Claude OK sur `b3995b4`.

## Commentaires

**4e4c52** (2026-12-06T10:17:46Z)

@codex review

**chatgpt-codex-connector** (2026-12-06T10:18:04Z)

<!-- codex-pull-request-review-summary -->
<!-- codex-review-state:v1 {"code_review":{"commit_sha":"b3995b4237d98ad7d96a5b8fb686b64efb5d246e","has_any_findings":false,"has_unresolved_findings":false,"status":"completed"},"security_review":{"commit_sha":null,"has_any_findings":null,"has_unresolved_findings":null,"status":null}} -->

<details>
<summary><strong>Codex Review Summary</strong>: ✅ Completed</summary>

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-12-06T10:22:29.485400Z">2026-12-06T10:22:29.485400Z</relative-time> | `b3995b4` | Manual request |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>

</details>

**4e4c52** (2026-12-06T10:21:00Z)

@codex review

**chatgpt-codex-connector** (2026-12-06T10:22:28Z)

<!-- codex-review-receipt:v1 -->

Codex Review: Didn't find any major issues. :+1:

**Reviewed commit:** `b3995b4237`

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>
