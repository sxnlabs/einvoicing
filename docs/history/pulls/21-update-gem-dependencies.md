# Update gem dependencies

Pull request #21

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-31T08:01:25Z
- Mise à jour : 2026-08-31T09:35:48Z
- Fermée : 2026-08-31T09:35:45Z
- Fusionnée : 2026-08-31T09:35:45Z
- Fusionnée par : 4e4c52
- Branche : `claude/update-gem-dependencies` vers `master`
- Commit de fusion : `229d3b234833fe11172affe9a9731cf98adf06b7`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/21
- Réactions : 👍 chatgpt-codex-connector

## Description

Rafraîchit le `Gemfile.lock` : rubocop 1.85.1 → 1.90.0 (avec ses plugins), prawn 2.4.0 → 2.5.0, webmock, parser, rack, reline, activesupport. rubocop 1.90 a lâché sa dépendance `mcp`, donc `json_schemer`, `hana` et `simpleidn` quittent le lock.

## Trois effets de bord de résolution

**`parallel` borné à `< 2.0` dans le Gemfile.** `bundle update` résout contre le Ruby de la machine (4.0.6). Sans borne il choisit `parallel 2.1.0`, qui exige `ruby >= 3.3`, alors que le gemspec déclare `>= 3.2` et que la CI tourne en 3.2 — le lock devient ininstallable en CI sans que rien ne le signale localement. Toute la série `2.x` exige `>= 3.3`, d'où `< 2.0`. La borne vit dans le Gemfile et non le gemspec : `parallel` arrive transitivement par rubocop, la gem publiée n'a pas à porter cette contrainte.

**`bigdecimal` 4.1.2 → 3.3.1**, forcé par le nouveau `bigdecimal (~> 3.1)` de ttfunk 1.8.0. Vérifié inerte : les montants sont sérialisés par `format("%.2f", value)` ([cii.rb:298](lib/einvoicing/formats/cii.rb:298), [ubl.rb:275](lib/einvoicing/formats/ubl.rb:275)), jamais par `BigDecimal#to_s`, et le CII XML généré est **byte-identique** sous les deux locks.

**prawn 2.5.0 ne compresse plus les font programs** : il honore l'option `compress:` du document, qui vaut `false` par défaut. `scripts/generate_sample.rb` ne passe pas cet argument, donc le PDF d'exemple passe de **60.6 KB à 79.7 KB (+31.5 %)**. Les font programs sont byte-identiques, seule la compression disparaît. prawn est une dépendance de développement et `lib/` ne le charge jamais — ça change l'artefact CI, pas la gem publiée. Non corrigé ici : ajouter `compress: true` aux scripts est un choix à part.

## Vérifications

- Lock installé sous **Ruby 3.2.11** (plancher gemspec + CI) : `bundle install` OK, lock inchangé au byte près.
- `required_ruby_version` des **67** gems du lock relevé un par un : toutes satisfaites par 3.2.
- `rspec` 317 examples / 0 failure / 4 pending (Saxon JAR absent localement), `rubocop` 53 fichiers / 0 offense sous 1.90 comme sous 1.85.
- `scripts/generate_sample.rb` et `generate_credit_note.rb` exécutés, PDF + XML produits.
- **Mustang CLI 2.22.0** passé sur le PDF généré : `PDF:valid XML:valid`, `summary status="valid"`. Le gate PDF/A-3 de la CI reste vert malgré la décompression des fonts.

## Deux points préexistants, hors périmètre

- `lib/` fait `require "bigdecimal"` dans six fichiers et `require "rexml/document"` sans que le gemspec les déclare — `rexml` y est même en `add_development_dependency`. Sur Ruby 3.4+, `require "einvoicing"` lève `LoadError` chez un consommateur qui ne les a pas dans son propre lock. Reproduit en bundle isolé. Corrigé à part.
- `ci.yml` utilise `actions/setup-ruby@v1`, action archivée qui sélectionne parmi les Ruby préinstallés du runner au lieu d'en installer un : rien ne garantit que la CI exécute réellement 3.2.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Commentaires

**chatgpt-codex-connector** (2026-08-31T08:01:35Z)

<!-- codex-pull-request-review-summary -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-08-31T08:04:41.204196Z">2026-08-31T08:04:41.204196Z</relative-time> | `106d1bb` | PR opened |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>
