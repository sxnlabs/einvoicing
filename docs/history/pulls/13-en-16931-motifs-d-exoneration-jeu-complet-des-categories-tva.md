# EN 16931 : motifs d'exonération, jeu complet des catégories TVA, TVA par catégorie

Pull request #13

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-05T17:13:50Z
- Mise à jour : 2026-08-05T18:29:40Z
- Fermée : 2026-08-05T18:29:37Z
- Fusionnée : 2026-08-05T18:29:37Z
- Fusionnée par : 4e4c52
- Branche : `feat/en16931-exemptions-category-vat` vers `master`
- Commit de fusion : `d3c6a3e40643b37686d2099a0f389824b8c27b3f`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/13

## Description

Cinq correctifs, tous issus d'un lot de 15 factures Factur-X hostiles passé dans le XSD, les contrôles de conteneur PDF/A-3 et un recalcul manuel des règles EN 16931 :

1. **BT-117** recalculé depuis la base de catégorie (BT-116 × BT-119) au lieu de la somme des TVA de ligne arrondies — 3 et 15 centimes d'écart sur une facture à 500 lignes, rejet BR-S-09.
2. **Jeu complet des catégories TVA** (S, Z, E, AE, K, G, O) + motifs BT-120/BT-121 avec codes VATEX par défaut pour AE/K/G/O — avant, toute autoliquidation était non conforme (BR-AE-10).
3. **Numéros de TVA validés selon le pays du tiers** (27 États membres + XI) au lieu du motif français appliqué à tous — cassait toute facture intracommunautaire.
4. **Taux français complets** : 2,1 %, 8,5 %, 1,75 %, 1,05 %, 13 %, 0,9 % (DOM + Corse), comparaison BigDecimal à 4 décimales.
5. **BT-6/BT-111** émis en CII et UBL + contrôle BR-53 côté validateur FR.

---

A batch of 15 deliberately hostile Factur-X invoices (multi-rate, reverse
charge, 500 lines, DOM rates, foreign currency) run through the XSD, the
PDF/A-3 container checks and a hand-recomputed rule set turned up four
defects of ours.

BT-117 was the sum of the rounded per-line VAT instead of the category base
times the rate. Identical on a five-line invoice, off by 3 and 15 cents on
two categories of a 500-line one — BR-S-09 is checked to the cent, so those
invoices were rejected outright.

The category set stopped at S, Z and AE, and no breakdown ever carried a
VAT exemption reason. BR-AE-10 and its BR-E/IC/G/O siblings require one, so
every reverse-charge invoice we emitted was non-conformant. AE, K, G and O
now default to their VATEX code; E takes the caller's, since the reason
depends on the exemption invoked.

The FR validator rejected the buyer's German VAT number on an
intra-Community invoice — it held every party to the French pattern. It now
validates against the party's own country.

The French rate list was "20 / 10 / 5.5 / 0", which flags 2.1 % on a press
subscription and 8.5 % in the DOM as invalid. Both are perfectly legal.

BT-6/BT-111 rounds it out: the invoice carried tax_currency but neither
format emitted it, so a USD invoice accounting VAT in EUR silently breached
BR-53.

---

## Correctif supplémentaire : `Invoice#with` sur Ruby 3.2

Second commit, hors du périmètre initial : la CI était rouge sur `master` depuis la 0.8.0.

`Invoice#with` retirait le `tax_breakdown` mémoïsé pour forcer le recalcul, en comptant sur `Data#with` pour repasser par `#initialize`. Ce comportement n'existe qu'à partir de Ruby 3.3 ; sur 3.2 les membres sont copiés tels quels, donc le `nil` volontaire était écrit tel quel et `tax_total`, `gross_total` et les deux générateurs XML levaient `NoMethodError`. La gemspec déclare `>= 3.2`, donc la 0.8.1 publiée est cassée pour `#with(lines:)`, `#with(allowances:)` et `#with(charges:)`.

Reconstruire via le constructeur rend le recalcul indépendant de la sémantique de `Data#with`.

Le commit régénère aussi `Gemfile.lock` pour le bump 0.9.0, oublié dans le premier commit.

## Vérification

| Ruby | Résultat |
|---|---|
| 3.2.11 | 10 échecs avant le correctif, **307 examples, 0 failures** après |
| 3.3.11 | 307 examples, 0 failures |
| 3.4.7 | 307 examples, 0 failures |
| 4.0.6 | 307 examples, 0 failures (0 pending, JAR Saxon présent) |

`bundle exec rubocop` → 53 fichiers, no offenses. CI verte, validation Mustang du PDF Factur-X incluse.

🤖 Generated with [Claude Code](https://claude.com/claude-code)


## Fils de revue

### lib/einvoicing/validators/fr.rb:122 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -61,11 +100,26 @@ def self.valid_siret?(siret)
         Base.luhn_valid?(siret.to_s)
       end
 
-      # Validate a French VAT number format.
-      # @param vat [String] e.g. "FR12123456789"
+      # Validate a VAT number against the format of the country it belongs to.
+      # The party's own country wins when known, so a French party still has to
+      # carry an FR number; otherwise the number's own prefix decides.
+      # @param vat [String] e.g. "FR12123456789", "DE811907980"
+      # @param country_code [String, nil] the party's country (BT-40 / BT-55)
+      # @return [Boolean]
+      def self.valid_vat_number?(vat, country_code: nil)
+        str = vat.to_s.gsub(/\s/, "").upcase
+        pattern = EU_VAT_PATTERNS[country_code.to_s.upcase] || EU_VAT_PATTERNS[str[0, 2]]
+        return str.match?(pattern) if pattern
+
+        str.match?(NON_EU_VAT_RE)
+      end
+
+      # A known French VAT rate, including the DOM and Corsican rates that the
+      # "20 / 10 / 5.5 / 0" shortlist leaves out.
+      # @param rate [Numeric] e.g. 0.021
       # @return [Boolean]
-      def self.valid_vat_number?(vat)
-        vat.to_s.match?(VAT_RE)
+      def self.valid_vat_rate?(rate)
+        VAT_RATES.include?(BigDecimal(rate.to_s).round(4))
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Return false for malformed VAT rates**

When a line is built from raw input with a non-numeric `vat_rate` such as `"abc"`, `LineItem` stores it and invoice construction can still succeed as zero-rated, but this `BigDecimal(rate.to_s)` conversion raises `ArgumentError` during `FR.validate` instead of returning a `:vat_rate_invalid` error. Rescue invalid conversions (and return `false`) so the validator preserves the documented non-raising contract.

AGENTS.md reference: [AGENTS.md:L34-L35](https://github.com/sxnlabs/einvoicing/blob/4447de9f269d239b220df3845225fcb35baf0828/AGENTS.md#L34-L35)

Useful? React with 👍 / 👎.

### lib/einvoicing/validators/fr.rb:301 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -212,14 +267,43 @@ def self.validate_allowances_charges(items, kind)
                { field: :"#{kind}_#{n}_reason", error: :reason_missing,
                  message: Einvoicing::I18n.t("errors.#{kind}.reason_missing", index: n) }
              end),
-            (unless [ 0.0, 0.055, 0.10, 0.20 ].include?(item.vat_rate.to_f.round(3))
+            (unless valid_vat_rate?(item.vat_rate)
                { field: :"#{kind}_#{n}_vat_rate", error: :vat_rate_invalid,
                  message: Einvoicing::I18n.t("errors.#{kind}.vat_rate_invalid", index: n) }
              end)
           ]
         end.compact
       end
       private_class_method :validate_allowances_charges
+
+      # BR-E-10 / BR-AE-10 / BR-IC-10 / BR-G-10 / BR-O-10: an exempt, reverse
+      # charge, intra-Community, export or out-of-scope breakdown line must
+      # state why no VAT is charged (BT-120 or BT-121).
+      def self.validate_tax_breakdown(breakdown)
+        return [] if breakdown.nil? || breakdown.empty?
+
+        breakdown.each_with_index.filter_map do |tax, idx|
+          next unless tax.exemption_required?
+          next unless tax.exemption_reason.to_s.strip.empty? &&
+                      tax.exemption_reason_code.to_s.strip.empty?
+
+          { field: :"tax_#{idx + 1}_exemption_reason", error: :exemption_reason_missing,
+            message: Einvoicing::I18n.t("errors.tax.exemption_reason_missing",
+                                        category: tax.category_code) }
+        end
+      end
+      private_class_method :validate_tax_breakdown
+
+      # BR-53: once a VAT accounting currency (BT-6) is declared, the VAT total
+      # has to be restated in it (BT-111).
+      def self.validate_tax_currency(invoice)
+        return [] unless invoice.tax_accounting_currency?
+        return [] unless invoice.tax_total_in_tax_currency.nil?
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Reject non-positive tax exchange rates**

When `tax_currency` differs from `currency`, a caller can pass `tax_exchange_rate: 0` or a negative value; `tax_total_in_tax_currency` then returns a converted amount, so this presence-only check accepts the invoice and the generators emit an impossible zero/negative BT-111 conversion. Validate that the exchange rate is strictly positive rather than only non-nil.

Useful? React with 👍 / 👎.

### lib/einvoicing/invoice.rb:194 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -143,18 +166,28 @@ def compute_tax_breakdown(lines, allowances, charges)
         rate_allowances = grouped_allowances.fetch(k, [])
         rate_charges    = grouped_charges.fetch(k, [])
 
-        taxable = sum_of(rate_lines, :net_amount) -
-                  sum_of(rate_allowances, :amount) +
-                  sum_of(rate_charges, :amount)
-        tax_amt = sum_of(rate_lines, :vat_amount) -
-                  sum_of(rate_allowances, :vat_amount) +
-                  sum_of(rate_charges, :vat_amount)
+        taxable = (sum_of(rate_lines, :net_amount) -
+                   sum_of(rate_allowances, :amount) +
+                   sum_of(rate_charges, :amount)).round(2, :half_up)
+        tax_amt = (taxable * Tax.effective_rate(rate: rate, category: category)).round(2, :half_up)
+
+        reason, reason_code = exemption_for(rate_lines + rate_allowances + rate_charges)
 
-        Tax.new(rate: rate, taxable_amount: taxable.round(2, :half_up),
-                tax_amount: tax_amt.round(2, :half_up), category: category)
+        Tax.new(rate: rate, taxable_amount: taxable, tax_amount: tax_amt, category: category,
+                exemption_reason: reason, exemption_reason_code: reason_code)
       end
     end
 
+    # BT-120 / BT-121 travel with the items; the breakdown adopts the first
+    # reason found in the group. Tax falls back to the VATEX default for the
+    # category when none is supplied.
+    def exemption_for(items)
+      [
+        items.find { |i| !i.exemption_reason.nil? }&.exemption_reason,
+        items.find { |i| !i.exemption_reason_code.nil? }&.exemption_reason_code
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Keep exemption reasons and codes from the same item**

When an exempt VAT group contains one item with only `exemption_reason` and another with only `exemption_reason_code`, these independent searches combine values from different source items into one BT-120/BT-121 pair. That can emit a VAT breakdown whose reason text and VATEX code refer to different exemptions; choose one source item for both fields, or split/validate groups by exemption basis.

Useful? React with 👍 / 👎.

### lib/einvoicing/invoice.rb:179 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -143,18 +166,28 @@ def compute_tax_breakdown(lines, allowances, charges)
         rate_allowances = grouped_allowances.fetch(k, [])
         rate_charges    = grouped_charges.fetch(k, [])
 
-        taxable = sum_of(rate_lines, :net_amount) -
-                  sum_of(rate_allowances, :amount) +
-                  sum_of(rate_charges, :amount)
-        tax_amt = sum_of(rate_lines, :vat_amount) -
-                  sum_of(rate_allowances, :vat_amount) +
-                  sum_of(rate_charges, :vat_amount)
+        taxable = (sum_of(rate_lines, :net_amount) -
+                   sum_of(rate_allowances, :amount) +
+                   sum_of(rate_charges, :amount)).round(2, :half_up)
+        tax_amt = (taxable * Tax.effective_rate(rate: rate, category: category)).round(2, :half_up)
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Collapse zero-VAT categories by emitted rate**

When the same reverse-charge/exempt category has items with different stored `vat_rate` values, for example one line passes `0` and another leaves the `0.20` default, `Tax.effective_rate` makes both emit as the same AE/0% VAT category but the existing grouping still produces separate breakdown rows. That creates duplicate VAT subtotals for the same category/rate instead of one combined taxable base; group these categories by the effective emitted rate/category code.

Useful? React with 👍 / 👎.

### lib/einvoicing/validators/fr.rb:245 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -187,7 +242,7 @@ def self.validate_lines(lines)
                { field: :"line_#{n}_unit_price", error: :unit_price_invalid,
                  message: Einvoicing::I18n.t("errors.line.unit_price_invalid", index: n) }
              end),
-            (unless [ 0.0, 0.055, 0.10, 0.20 ].include?(line.vat_rate.to_f.round(3))
+            (unless valid_vat_rate?(line.vat_rate)
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Reject standard VAT categories with a zero rate**

When a caller explicitly sets `category: :standard` with `vat_rate: 0`, this rate-only validation accepts it because zero is allowed for zero-rated lines, and the generators then emit category `S` with `0.00%` and no exemption reason. Standard-rated VAT entries need a positive rate, so the line/allowance validation should be category-aware instead of accepting `S`/0%.

Useful? React with 👍 / 👎.

### lib/einvoicing/validators/fr.rb:122 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -61,11 +100,26 @@ def self.valid_siret?(siret)
         Base.luhn_valid?(siret.to_s)
       end
 
-      # Validate a French VAT number format.
-      # @param vat [String] e.g. "FR12123456789"
+      # Validate a VAT number against the format of the country it belongs to.
+      # The party's own country wins when known, so a French party still has to
+      # carry an FR number; otherwise the number's own prefix decides.
+      # @param vat [String] e.g. "FR12123456789", "DE811907980"
+      # @param country_code [String, nil] the party's country (BT-40 / BT-55)
+      # @return [Boolean]
+      def self.valid_vat_number?(vat, country_code: nil)
+        str = vat.to_s.gsub(/\s/, "").upcase
+        pattern = EU_VAT_PATTERNS[country_code.to_s.upcase] || EU_VAT_PATTERNS[str[0, 2]]
+        return str.match?(pattern) if pattern
+
+        str.match?(NON_EU_VAT_RE)
+      end
+
+      # A known French VAT rate, including the DOM and Corsican rates that the
+      # "20 / 10 / 5.5 / 0" shortlist leaves out.
+      # @param rate [Numeric] e.g. 0.021
       # @return [Boolean]
-      def self.valid_vat_number?(vat)
-        vat.to_s.match?(VAT_RE)
+      def self.valid_vat_rate?(rate)
+        VAT_RATES.include?(BigDecimal(rate.to_s).round(4))
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Return false for malformed VAT rates**

When a line is built from raw input with a non-numeric `vat_rate` such as `"abc"`, `LineItem` stores it and invoice construction can still succeed as zero-rated, but this `BigDecimal(rate.to_s)` conversion raises `ArgumentError` during `FR.validate` instead of returning a `:vat_rate_invalid` error. Rescue invalid conversions (and return `false`) so the validator preserves the documented non-raising contract.

Useful? React with 👍 / 👎.

### lib/einvoicing/validators/fr.rb:122 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -61,11 +100,26 @@ def self.valid_siret?(siret)
         Base.luhn_valid?(siret.to_s)
       end
 
-      # Validate a French VAT number format.
-      # @param vat [String] e.g. "FR12123456789"
+      # Validate a VAT number against the format of the country it belongs to.
+      # The party's own country wins when known, so a French party still has to
+      # carry an FR number; otherwise the number's own prefix decides.
+      # @param vat [String] e.g. "FR12123456789", "DE811907980"
+      # @param country_code [String, nil] the party's country (BT-40 / BT-55)
+      # @return [Boolean]
+      def self.valid_vat_number?(vat, country_code: nil)
+        str = vat.to_s.gsub(/\s/, "").upcase
+        pattern = EU_VAT_PATTERNS[country_code.to_s.upcase] || EU_VAT_PATTERNS[str[0, 2]]
+        return str.match?(pattern) if pattern
+
+        str.match?(NON_EU_VAT_RE)
+      end
+
+      # A known French VAT rate, including the DOM and Corsican rates that the
+      # "20 / 10 / 5.5 / 0" shortlist leaves out.
+      # @param rate [Numeric] e.g. 0.021
       # @return [Boolean]
-      def self.valid_vat_number?(vat)
-        vat.to_s.match?(VAT_RE)
+      def self.valid_vat_rate?(rate)
+        VAT_RATES.include?(BigDecimal(rate.to_s).round(4))
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Reject rounded near-miss VAT rates**

When a caller passes a rate with extra precision that rounds onto an allowed rate, e.g. `0.02096`, this accepts it as the French 2.1% rate, but invoice arithmetic still uses the raw 2.096% while XML emits `2.10` as the percentage. On larger bases that produces a VAT amount that no longer equals the emitted rate; compare against the exact normalized rate or coerce the stored rate before computing totals.

Useful? React with 👍 / 👎.

### lib/einvoicing/tax.rb:18 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -4,35 +4,94 @@
 require "bigdecimal/util"
 
 module Einvoicing
-  # VAT breakdown entry for a single tax rate.
-  Tax = Data.define(:rate, :taxable_amount, :tax_amount, :category) do
-    # @param rate [Numeric] e.g. 0.20 for 20% VAT; 0 for zero-rated or reverse charge
-    # @param taxable_amount [Numeric] net amount subject to this rate
-    # @param tax_amount [Numeric] VAT amount for this rate
-    # @param category [Symbol, nil] nil for standard/zero, :reverse_charge for AE
-    def initialize(rate:, taxable_amount:, tax_amount:, category: nil)
-      raise ArgumentError, Einvoicing::I18n.t("tax.invalid_rate", rate: rate) if rate.to_f.negative?
+  # VAT breakdown entry (BG-23) for a single rate/category pair.
+  class Tax < Data.define(:rate, :taxable_amount, :tax_amount, :category,
+                          :exemption_reason, :exemption_reason_code)
+    # EN 16931 BT-118 — the UNCL5305 subset the standard allows.
+    CATEGORY_CODES = {
+      standard:        "S",   # Standard rate
+      zero_rated:      "Z",   # Zero rated goods
+      exempt:          "E",   # Exempt from VAT
+      reverse_charge:  "AE",  # VAT reverse charge
+      intra_community: "K",   # Intra-Community supply
+      export:          "G",   # Export outside the EU
+      not_subject:     "O"    # Services outside scope of tax
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Add the remaining EN16931 VAT category codes**

The new category list still omits `L` (Canary Islands IGIC) and `M` (Ceuta/Melilla IPSI), which are in the EN16931/Peppol UNCL5305 subset, so invoices for those territories cannot be represented even though the release advertises the full VAT category set. Add symbols for those codes instead of raising `unknown VAT category`. [Peppol UNCL5305](https://docs.peppol.eu/poacc/billing/3.0/codelist/UNCL5305/)

Useful? React with 👍 / 👎.

### lib/einvoicing/validators/fr.rb:114 (non résolu)

**chatgpt-codex-connector** (2026-08-05T17:24:50Z) sur le commit `4447de9f269d239b220df3845225fcb35baf0828`

```diff
@@ -61,11 +100,26 @@ def self.valid_siret?(siret)
         Base.luhn_valid?(siret.to_s)
       end
 
-      # Validate a French VAT number format.
-      # @param vat [String] e.g. "FR12123456789"
+      # Validate a VAT number against the format of the country it belongs to.
+      # The party's own country wins when known, so a French party still has to
+      # carry an FR number; otherwise the number's own prefix decides.
+      # @param vat [String] e.g. "FR12123456789", "DE811907980"
+      # @param country_code [String, nil] the party's country (BT-40 / BT-55)
+      # @return [Boolean]
+      def self.valid_vat_number?(vat, country_code: nil)
+        str = vat.to_s.gsub(/\s/, "").upcase
+        pattern = EU_VAT_PATTERNS[country_code.to_s.upcase] || EU_VAT_PATTERNS[str[0, 2]]
+        return str.match?(pattern) if pattern
+
+        str.match?(NON_EU_VAT_RE)
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Map Greek country code before falling back**

For Greek parties, BT-40/BT-55 uses country code `GR` while the VAT identifier prefix is `EL`; because the pattern table only has `EL`, `valid_vat_number?("GR123456789", country_code: "GR")` falls through to the generic non-EU regex and is accepted. Normalize `GR` to the `EL` VAT pattern and avoid the non-EU fallback when the supplied country is an EU member.

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-05T17:24:50Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `4447de9f26`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>

## Commentaires

**chatgpt-codex-connector** (2026-08-05T18:27:44Z)

You have reached your Codex usage limits for code reviews. You can see your limits in the [Codex usage dashboard](https://chatgpt.com/codex/cloud/settings/usage).
