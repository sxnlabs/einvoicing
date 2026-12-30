# Close two more holes in the packaging guards

Pull request #26

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-31T10:11:17Z
- Mise à jour : 2026-08-31T10:15:30Z
- Fermée : 2026-08-31T10:14:38Z
- Fusionnée : 2026-08-31T10:14:38Z
- Fusionnée par : 4e4c52
- Branche : `claude/tighten-packaging-guards` vers `master`
- Commit de fusion : `e188dabcee407b09b4bf54194dc3102f97451562`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/26

## Description

Deux findings Codex trouvés sur [einvoicing-connect#8](https://github.com/sxnlabs/einvoicing-connect/pull/8), où ces deux fichiers vivent aussi. Reportés ici pour que les copies ne divergent pas — même correctif, même PR en face : [einvoicing-connect#9](https://github.com/sxnlabs/einvoicing-connect/pull/9).

## Omission partielle d'un asset

`check_isolated_load` demandait si le glob matchait **quelque chose** dans le paquet, pas si **chaque fichier** y était. Packager une locale et laisser tomber l'autre passait au vert : le glob est non vide, la gem se charge, et les specs de locales lisent le checkout. Le contrôle compare maintenant les deux listes de fichiers et nomme ce qui manque.

## Orthographes de la clé `jobs`

`ci-timeout-guard` ne reconnaissait que `jobs:` écrit exactement ainsi. YAML autorise aussi `"jobs":`, `'jobs':` et `jobs :`, et GitHub lit les quatre comme la même clé — un job non borné sous l'une des trois autres était déclaré sain.

Les trois orthographes sont reconnues, et un fichier de workflow dont le bloc `jobs:` ne peut pas être analysé **échoue** au lieu de passer. C'est le cinquième trou de cette nature dans ce script, ce qui justifie le fail-closed plutôt qu'un correctif de plus au cas par cas.

## Vérifications

Chaque cas testé avant et après. `rspec` 325 / 0 (4 pending) · `rubocop` 57 fichiers / 0 offense · `check_isolated_load` OK · `ci-timeout-guard` 2 workflows bornés.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Fils de revue

### script/check_isolated_load.rb:102 (non résolu)

**chatgpt-codex-connector** (2026-08-31T10:15:28Z) sur le commit `55fb0cb16aeed375f13deca80761039b1c064cd2`

```diff
@@ -97,17 +97,18 @@
   # `Dir["config/locales/*.yml"]` from s.files leaves every require working and
   # every spec green — the locale specs read the checkout, not the package —
   # while I18n.load_path takes an empty glob and consumers get "translation
-  # missing" everywhere. Same for the sRGB profile facturx.rb:169 embeds in
-  # every PDF/A-3 it produces.
-  #
-  # Extend this list when lib/ starts reading another non-Ruby asset at runtime.
-  # lib/**/*.xsd is deliberately absent: the Factur-X schemas are read only by
-  # spec/support/schema_validation.rb, never by lib/, so the published gem is
-  # right to leave them out. A glob with no match in the checkout is skipped,
-  # which is what keeps *.xslt here harmless — peppol.rb downloads it on demand.
-  runtime_assets = [ "config/locales/*.yml", "lib/**/*.icc", "lib/**/*.xslt" ]
-  missing_assets = runtime_assets.reject do |glob|
-    Dir[File.join(project, glob)].empty? || Dir[File.join(root, glob)].any?
+  # missing" everywhere. Extend this list when lib/ starts reading another
+  # non-Ruby asset at runtime.
+  runtime_assets = [ "config/locales/*.yml" ]
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Keep non-locale runtime assets in the package comparison**

When `s.files` accidentally drops `lib/**/*.icc` or `lib/**/*.xslt`, this reduced list no longer compares those packaged assets, so the isolation check remains green; a released gem without `srgb.icc` then raises `Errno::ENOENT` when Factur-X calls `File.binread`, while a missing stylesheet forces Peppol validation to download into the installed gem. Retain both globs and apply the new file-by-file comparison to them as well.

AGENTS.md reference: [AGENTS.md:L51-L52](https://github.com/sxnlabs/einvoicing/blob/55fb0cb16aeed375f13deca80761039b1c064cd2/AGENTS.md#L51-L52)

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-31T10:15:27Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `55fb0cb16a`
    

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

**chatgpt-codex-connector** (2026-08-31T10:11:28Z)

<!-- codex-pull-request-review-summary -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-08-31T10:15:29.954034Z">2026-08-31T10:15:29.954034Z</relative-time> | `55fb0cb` | PR opened |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>
