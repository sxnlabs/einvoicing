# Declare bigdecimal and rexml as runtime dependencies

Pull request #22

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-31T08:28:41Z
- Mise à jour : 2026-08-31T09:36:02Z
- Fermée : 2026-08-31T09:35:59Z
- Fusionnée : 2026-08-31T09:35:59Z
- Fusionnée par : 4e4c52
- Branche : `claude/declare-runtime-deps` vers `master`
- Commit de fusion : `0a7de961da05453fbc8d20203dadc8bdd79cdaf8`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/22

## Description

## Le bug

Six fichiers de `lib/` font `require "bigdecimal"` et [`validators/peppol.rb:118`](lib/einvoicing/validators/peppol.rb:118) fait `require "rexml/document"`, alors que le gemspec ne déclarait ni l'un ni l'autre — `rexml` était même en `add_development_dependency` pour du code qui l'utilise au runtime.

Aucun des deux n'est plus une default gem : `bigdecimal` a été rétrogradé en Ruby 3.4, `rexml` dès Ruby **3.0**. Les consommateurs sont donc touchés depuis 3.0, pas seulement depuis 3.4.

Les deux échouent différemment :

- **`bigdecimal`** est requis au chargement, donc `require "einvoicing"` mourait tout court. La gem publiée était inutilisable, pas dégradée.
- **`rexml`** est requis paresseusement dans `parse_svrl`, donc l'erreur ne sortait qu'à la première validation Peppol. Un boot vert ne prouvait rien.

`rexml` est planché à **3.3.6**, la version qui corrige son DoS de parsing : `peppol.rb:120` passe à `REXML::Document` des données dérivées de la facture validée, donc contrôlées par le fournisseur sur une facture entrante.

## Pourquoi les tests ne l'ont pas vu

Les 317 examples sont restés verts tout du long, parce que le lock de développement tire les deux transitivement.

## Le garde-fou

`spec/runtime_dependencies_spec.rb` lit `lib/` au lieu de charger la gem : il doit échouer sur une machine où la bibliothèque **est** installée.

L'extraction passe par `Ripper.lex`, pas par une regexp. `require("x")`, `Kernel.require "x"` et un `require` après un `;` sont du Ruby ordinaire qu'un motif ancré en début de ligne laisse passer — exactement la forme du bug corrigé ici. Un troisième exemple garde l'extracteur contre cette régression.

## Vérifications

- Le spec échoue sans le correctif (`bigdecimal, bigdecimal/util, rexml/document`) et passe avec.
- Bundle isolé : `require "einvoicing"` et `rexml/document` passent, là où le premier mourait sur `cannot load such file -- bigdecimal`.
- Chaque entrée de `stdlib` (`date digest json net/http open3 tempfile uri`) vérifiée comme default gem sur 3.2.11, 3.4.7 et 4.0.6, et chargée dans un bundle qui ne la déclare pas.
- Inventaire complet des `require` de `lib/` confronté au gemspec : rien d'autre ne manque. `StringIO` est une default gem partout et de toute façon chargé par `hexapdf`.
- `rspec` 320 examples / 0 failure / 4 pending (Saxon JAR absent localement), `rubocop` 54 fichiers / 0 offense.

## Ordre de livraison

Cette PR se merge et se publie avant [einvoicing-connect#7](https://github.com/sxnlabs/einvoicing-connect/pull/7) : le job d'isolation de la CI de `connect` tirera `einvoicing` depuis RubyGems, où 0.9.2 n'a pas ce correctif.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Fils de revue

### Gemfile.lock:8 (résolu, obsolète)

**chatgpt-codex-connector** (2026-08-31T08:34:05Z) sur le commit `c61ab04bd947ef3b7ede1517cdda4631f9f73cf8`

```diff
@@ -2,8 +2,10 @@ PATH
   remote: .
   specs:
     einvoicing (0.9.2)
+      bigdecimal
       hexapdf (~> 1.0)
       i18n (~> 1.0)
+      rexml
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Regenerate the lockfile with the REXML version floor**

The lockfile records this path dependency as unconstrained even though the gemspec now requires `rexml >= 3.3.6`. As a result, a frozen install fails with “The gemspecs for path gems changed, but the lockfile can't be updated”; a normal `bundle lock` rewrites this line to `rexml (>= 3.3.6)`. Commit the regenerated entry so frozen consumer and CI environments can install the bundle and the intended security floor is represented consistently.

Useful? React with 👍 / 👎.

**4e4c52** (2026-08-31T08:46:53Z) sur le commit `c61ab04bd947ef3b7ede1517cdda4631f9f73cf8`

Vérifié et corrigé en d9f8afd : la section PATH enregistrait bien `rexml` sans contrainte alors que le gemspec demande `>= 3.3.6`, et `BUNDLE_FROZEN=true bundle check` échouait effectivement. Lock regénéré par `bundle lock`, le check frozen passe maintenant.

_🤖 Addressed by [Claude Code](https://claude.com/claude-code)_

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-31T08:34:05Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `c61ab04bd9`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>

**4e4c52** : COMMENTED (2026-08-31T08:46:53Z)

## Commentaires

**chatgpt-codex-connector** (2026-08-31T08:28:59Z)

<!-- codex-pull-request-review-summary -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-08-31T08:34:07.434777Z">2026-08-31T08:34:07.434777Z</relative-time> | `c61ab04` | PR opened |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>
