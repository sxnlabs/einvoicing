# Keep the decimals of unit prices in CII and UBL

Pull request #28

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-10-14T08:16:03Z
- Mise à jour : 2026-10-14T08:27:42Z
- Fermée : 2026-10-14T08:27:33Z
- Fusionnée : 2026-10-14T08:27:33Z
- Fusionnée par : 4e4c52
- Branche : `fix/unit-price-precision` vers `master`
- Commit de fusion : `d9da23e1085f666ea489c93b1084f4caf8e9b0d0`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/28
- Réactions : 👍 chatgpt-codex-connector

## Description

## Why

Every amount, unit prices included, went through `format("%.2f", value)`. The item net price (BT-146) therefore lost its decimals: EggFlow invoice S26-0068 (Ovoteam) bills 1 512 000 eggs at 0.0095 €, line total 14 364.00 €, but the Factur-X XML says the price is **0.01**. The document contradicts itself by 756 €, and on the UBL side Peppol rule PEPPOL-EN16931-R120 (line net amount = quantity × price, ±0.02) rejects it.

EN 16931 limits amounts (BT-131, BT-106 to BT-115…) to two decimals, not the item net price BT-146 nor the gross price BT-148.

## What

- New `format_price` in `Formats::CII` and `Formats::UBL`: every decimal the `BigDecimal` price carries, never fewer than 2 (`0.0095`, `14.00`, `14.50`, `1.000000051`).
- `format_quantity` (BT-129) no longer goes through `Float` and four decimals: it writes the `BigDecimal` with every decimal (`5`, `2.5`, `8.915839`). The line total is the product of both operands, so neither may be rounded once serialized (Codex review).
- Used only for the unit price: `ram:NetPriceProductTradePrice/ram:ChargeAmount` (CII) and `cac:Price/cbc:PriceAmount` (UBL). The gem emits no gross price (BT-148) nor base quantity / base price, so there is nothing else to switch. Every amount keeps `format_amount` and two decimals.
- `scripts/generate_sample.rb` gains a sub-cent line (120 000 × 0.0095 = 1 140.00), so the existing Mustang job now validates the CII price formatting against the EN 16931 rules on every run.
- Version 0.9.4 and changelog.

## Verification

- `bundle exec rspec`: 338 examples, 0 failures. New specs in `cii_spec`, `ubl_spec` (sub-cent price, minimum two decimals, long price and quantity kept whole, amounts still at 2, XSD EN16931 valid) were red before the fix.
- Peppol Schematron (`PEPPOL-EN16931-UBL.xslt`, run locally with Saxon-HE 12.9): the 1 512 000 × 0.0095 case passes, and so do 450 000 × 1.000000051 and 8.915839 × 833.42574 (Codex's cases); each fails **PEPPOL-EN16931-R120** with the earlier formatting. That spec is skipped in CI, where no Saxon jar is present.
- CII: XSD EN16931 valid locally; the EN 16931 Schematron runs through the Mustang job of this PR on the regenerated sample.
- `bundle exec rubocop`: no offenses. `script/check_lock_ruby.rb`: OK.

## After merge

1. Release 0.9.4 to RubyGems.
2. Bump `einvoicing` in EggFlow's `Gemfile.lock` (it is on **0.8.1**, so this also brings 0.9.0 to 0.9.3: VAT categories, SIRET scheme `0009`, BuyerReference fallback, runtime dependencies) and regenerate the Factur-X of S26-0068.

🤖 Generated with [Claude Code](https://claude.com/claude-code)



## Fils de revue

### lib/einvoicing/formats/ubl.rb:232 (résolu)

**chatgpt-codex-connector** (2026-10-14T08:21:25Z) sur le commit `4b1dff9d85248ea13260c07dd1d80b284b09b65b`

```diff
@@ -229,7 +229,7 @@ def self.invoice_line(b, line, index, currency)
             end
           end
           b.tag("cac:Price") do
-            b.text("cbc:PriceAmount", format_amount(line.unit_price),
+            b.text("cbc:PriceAmount", format_price(line.unit_price),
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Preserve quantity precision alongside precise prices**

When a line has more than four fractional quantity digits, this precise price is combined with `format_quantity`, which still converts through `Float` and rounds to four decimals, while `LineExtensionAmount` is calculated from the original `BigDecimal` quantity. For example, quantity `8.915839` at price `833.42574` produces quantity `8.9158`, price `833.42574`, and total `7430.69`; the serialized operands multiply to `7430.657212692`, outside the bundled PEPPOL-EN16931-R120 tolerance of 0.02. The parent output rounded the price to `833.43`, whose discrepancy was only `0.005194`, so this change turns that accepted input into a rejected invoice; quantity serialization must retain compatible precision too.

AGENTS.md reference: [AGENTS.md:L57-L61](https://github.com/sxnlabs/einvoicing/blob/4b1dff9d85248ea13260c07dd1d80b284b09b65b/AGENTS.md#L57-L61)

Useful? React with 👍 / 👎.

**4e4c52** (2026-10-14T08:24:14Z) sur le commit `4b1dff9d85248ea13260c07dd1d80b284b09b65b`

Fixed in 57209e9: `format_quantity` now writes the `BigDecimal` with every decimal instead of a four-decimal `Float` (`8.915839` stays `8.915839`); a Peppol spec covers 8.915839 × 833.42574, which failed R120 before and passes now.

_🤖 Addressed by [Claude Code](https://claude.com/claude-code)_

### lib/einvoicing/formats/ubl.rb:284 (résolu, obsolète)

**chatgpt-codex-connector** (2026-10-14T08:21:25Z) sur le commit `4b1dff9d85248ea13260c07dd1d80b284b09b65b`

```diff
@@ -276,6 +276,16 @@ def self.format_amount(value)
       end
       private_class_method :format_amount
 
+      # Unit prices (BT-146) are not amounts: EN 16931 holds amounts to two
+      # decimals but sets no such limit on prices, and a sub-cent price written
+      # as 0.01 contradicts its own line total. Keep up to seven decimals, drop
+      # trailing zeros, never write fewer than two.
+      def self.format_price(value)
+        whole, fraction = BigDecimal(value.to_s).round(7, :half_up).to_s("F").split(".")
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Avoid imposing a seven-decimal price limit**

For high-volume lines whose price needs more than seven decimals, this arbitrary rounding can itself make the generated UBL fail PEPPOL-EN16931-R120 even when the parent output passed. For example, quantity `450000` at unit price `1.000000051` has a computed line total of `450000.02`; the old serialized price `1.00` differs by the allowed `0.02`, but this helper emits `1.0000001`, whose product is `450000.045` and differs by `0.025`. Since BT-146 has no seven-decimal restriction, preserve the input `BigDecimal` precision rather than rounding it here.

Useful? React with 👍 / 👎.

**4e4c52** (2026-10-14T08:24:16Z) sur le commit `4b1dff9d85248ea13260c07dd1d80b284b09b65b`

Fixed in 57209e9: `format_price` no longer rounds and keeps every decimal of the price (at least two); a Peppol spec covers 450 000 × 1.000000051, which failed R120 before and passes now.

_🤖 Addressed by [Claude Code](https://claude.com/claude-code)_

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-10-14T08:21:24Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `4b1dff9d85`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>

**4e4c52** : COMMENTED (2026-10-14T08:24:14Z)

**4e4c52** : COMMENTED (2026-10-14T08:24:16Z)

## Commentaires

**chatgpt-codex-connector** (2026-10-14T08:16:14Z)

<!-- codex-pull-request-review-summary -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-10-14T08:26:48.232156Z">2026-10-14T08:26:48.232156Z</relative-time> | `57209e9` | Manual request |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>

**4e4c52** (2026-10-14T08:24:26Z)

@codex review

**chatgpt-codex-connector** (2026-10-14T08:26:46Z)

Codex Review: Didn't find any major issues. Chef's kiss.

**Reviewed commit:** `57209e99ea`

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>
