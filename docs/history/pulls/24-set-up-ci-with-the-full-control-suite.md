# Set up CI with the full control suite

Pull request #24

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-31T09:38:24Z
- Mise à jour : 2026-08-31T09:47:33Z
- Fermée : 2026-08-31T09:40:13Z
- Fusionnée : 2026-08-31T09:40:13Z
- Fusionnée par : 4e4c52
- Branche : `claude/setup-ci` vers `master`
- Commit de fusion : `49c618b72046f5cb2be83836124a7873fe667344`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/24

## Description

> Remplace [#23](https://github.com/sxnlabs/einvoicing/pull/23), fermée automatiquement quand sa branche de base a été supprimée au merge de #22. Même contenu, rebasé sur `master`, conflit de lockfile résolu en le regénérant.

Six jobs, dont deux existent à cause de bugs que ce dépôt a réellement publiés.

| Job | Ce qu'il garde |
|---|---|
| `test` (3.2, 4.0) | Le plancher déclaré et le Ruby courant. Pas la fenêtre complète : chaque job se paie, et les deux bords sont là où ça casse. |
| `lint`, `audit` | RuboCop et bundler-audit, une fois chacun. |
| `lock` | Le lockfile installe sur le Ruby le plus bas supporté. |
| `isolation` (3.2, 4.0) | La gem construite s'installe, se charge, et embarque ses assets runtime. |
| `facturx` | Inchangé — le seul job qui valide l'artefact plutôt que le code. |

## Les deux jobs nés d'un bug

**`lock`** — `bundle update` résout contre la machine qui le lance. Sur un poste en 4.0 il choisit sans broncher une gem exigeant `>= 3.3`, et le lockfile cesse d'installer en CI ; ni les tests ni le linter ne le voient. C'est exactement ce qui s'est produit avec `parallel 2.1.0`. Une gem que le script n'a **pas pu lire** compte comme un échec : annoncer OK sur 70 gems non vérifiées parce que RubyGems a rate-limité le run ferait de ce job une décoration.

**`isolation`** — le bundle de développement porte toutes les gems de l'outillage, donc un `require` que le gemspec a oublié résout quand même et la suite reste verte ; le consommateur prend un `LoadError`. Le script part de la **gem construite**, pas du répertoire de travail : une source `path` n'applique jamais `s.files`. Il vérifie aussi que les assets lus au runtime sont dans le paquet — retirer `lib/**/*.icc` de `s.files` produit une gem incapable de générer un PDF/A-3 conforme, avec toute la suite au vert.

## Corrections en passant

- `actions/setup-ruby@v1` est archivé et sélectionne parmi les Ruby préinstallés au lieu d'en installer un : rien ne garantissait que le `3.2` épinglé était la version qui tournait. Remplacé par `ruby/setup-ruby@v1`.
- `BUNDLE_FROZEN` posé pour tout le workflow. `bundler-cache` lance un `bundle install` non gelé : sans ça, chaque job validait un lockfile qu'il venait de réécrire lui-même.
- `ci-timeout-guard.py` avait trois trous qui le faisaient passer sur les formes mêmes qu'il refuse : un `timeout-minutes` d'**étape** satisfaisait le contrôle du job, une indentation à quatre espaces lui faisait ne voir aucun job, et un `uses: x.yml` au fond d'un bloc de script classait le job comme appel de workflow réutilisable. Les trois sont fermés, et un bloc `jobs:` sans job reconnu est maintenant une erreur.

## SimpleCov

Seuils calés sur ce que la suite atteint déjà, arrondis vers le bas — un cliquet, pas une cible. Appliqués au seul run complet (tout argument compte comme run partiel), et en CI au seul leg qui pose `COVERAGE_GATE` : la table de branches produite par `Coverage` n'est pas identique d'une version de Ruby à l'autre.

## i18n-tasks essayé puis abandonné

Tous les lookups passent par `Einvoicing::I18n.t`, un wrapper qui préfixe la clé ; ses scanners ne reconnaissent qu'un `I18n.t("clé.complète")` littéral. Il a rapporté **zéro clé utilisée** — `missing` faussement parfait, `unused` faussement total — tout en tirant railties et quarante autres gems, dont `rbs 4.x` qui exige Ruby ≥ 3.3 et cassait le plancher.

`spec/locales_spec.rb` reprend son volet `missing` sans dépendance : parité des locales, aucune clé laissée sans traduction, et résolution de chaque clé littérale que le code cherche.

## Vérifications, relancées après le rebase

`rspec` 325 / 0 (4 pending) · `rubocop` 57 fichiers / 0 offense · `bundle-audit` aucune vulnérabilité · `check_lock_ruby` OK sur 3.2 · `check_isolated_load` OK · `ci-timeout-guard` OK · `BUNDLE_FROZEN=true bundle check` satisfait. Chaque garde-fou a été vérifié dans les deux sens.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Fils de revue

### script/ci-timeout-guard.py:79 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:47:29Z) sur le commit `d475ad080332f5911ee7bdd62ff37dd0632cd76c`

```diff
@@ -40,24 +43,64 @@ def audit(path: Path, ceiling: int) -> list[str]:
     if jobs_at is None:
         return problems
 
-    starts = [n for n in range(jobs_at + 1, len(lines)) if JOB_KEY_RE.match(lines[n])]
+    first_body = next(
+        (l for l in lines[jobs_at + 1:] if l.strip() and not l.lstrip().startswith("#")),
+        None,
+    )
+    if first_body is None:
+        return problems
+
+    indent = first_body[: len(first_body) - len(first_body.lstrip())]
+    if not indent:
+        return [f"{path}: bloc `jobs:` dont les entrees ne sont pas indentees"]
+
+    job_key_re = re.compile(JOB_KEY_TEMPLATE.format(indent=re.escape(indent)))
+
+    starts = [n for n in range(jobs_at + 1, len(lines)) if job_key_re.match(lines[n])]
+    # Un `jobs:` sans job reconnu veut dire que l'analyse a echoue, pas que le
+    # fichier est sain. C'est le mode de defaillance le plus dangereux ici :
+    # silencieux et vert.
+    if not starts:
+        return [f"{path}: bloc `jobs:` present mais aucun job reconnu — analyse a revoir"]
+
     for i, start in enumerate(starts):
         end = starts[i + 1] if i + 1 < len(starts) else len(lines)
         body = lines[start:end]
-        name = JOB_KEY_RE.match(lines[start]).group(1)
+        name = job_key_re.match(lines[start]).group(1)
         where = f"{path}:{start + 1} (job `{name}`)"
 
-        if any(USES_WORKFLOW_RE.match(l) for l in body):
+        # L'indentation des cles du job. Tout ce qui suit se lit a ce niveau et
+        # a ce niveau seulement : une ligne `uses: generated.yml` au fond d'un
+        # bloc de script ne fait pas du job un appel de workflow reutilisable,
+        # et un `timeout-minutes` sous une etape ne borne que l'etape — le job,
+        # lui, continue de tourner. C'est exactement l'incident des 19-20 aout.
+        key_indent = min(
+            (len(l) - len(l.lstrip()) for l in body[1:] if l.strip() and not l.lstrip().startswith("#")),
```
(tronqué : 1 lignes de plus)

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Bound the scan to the jobs mapping**

When a valid top-level section such as `env:` follows `jobs:`, the final job's `body` includes that zero-indented section, so `key_indent` becomes 0. The job-level checks then fail to recognize the final job's `runs-on` and skip it entirely; consequently, a final job without `timeout-minutes` passes this guard. Stop the body at the end of the `jobs` mapping rather than scanning to EOF.

Useful? React with 👍 / 👎.

### script/check_isolated_load.rb:110 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:47:30Z) sur le commit `d475ad080332f5911ee7bdd62ff37dd0632cd76c`

```diff
@@ -0,0 +1,192 @@
+#!/usr/bin/env ruby
+# frozen_string_literal: true
+
+# Builds the gem, installs the built package into a bundle that contains
+# nothing else, and loads it.
+#
+# The development bundle is a liar: it carries every gem the tooling needs, so a
+# `require` the gemspec forgot to declare resolves anyway and the suite stays
+# green. A consumer gets a LoadError instead. This script reproduces the
+# consumer's bundle.
+#
+# It works from the built package rather than the working directory on purpose.
+# A `path:` source exposes the checkout as it is and never applies `s.files`, so
+# it cannot see a file that the published gem leaves behind — an asset added
+# under lib/ and read at runtime would ship broken with a green check.
+#
+# What it does NOT cover: a `require` that only runs at call time. base64 in
+# einvoicing-connect and rexml here both sit inside method bodies and never fire
+# during a load. spec/runtime_dependencies_spec.rb reads lib/ statically and
+# covers those. Neither check replaces the other.
+#
+#   ruby script/check_isolated_load.rb [--project PATH]
+#
+# Exit status: 0 when the gem loads, 1 when it does not, 2 on a usage error.
+
+require "fileutils"
+require "tmpdir"
+
+project = Dir.pwd
+if (i = ARGV.index("--project"))
+  project = ARGV[i + 1] or abort("--project needs a path")
+end
+project = File.expand_path(project)
+
+gemspec_path = Dir[File.join(project, "*.gemspec")].first
+abort("no gemspec in #{project}") unless gemspec_path
+
+spec = Dir.chdir(project) { Gem::Specification.load(gemspec_path) }
+abort("cannot load #{gemspec_path}") unless spec
```
(tronqué : 71 lignes de plus)

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Compare every runtime asset in the built package**

When a glob matches multiple runtime files—already true for the two locale YAML files—this check succeeds as soon as the package contains any one match. For example, omitting only the French locale from `s.files` leaves the English locale present and the isolation job green, while consumers receive missing translations; the locale specs cannot catch this because they inspect the checkout. Compare every checkout asset's relative path against the unpacked package instead of checking `any?` per glob.

Useful? React with 👍 / 👎.

### script/check_lock_ruby.rb:120 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:47:30Z) sur le commit `d475ad080332f5911ee7bdd62ff37dd0632cd76c`

```diff
@@ -0,0 +1,202 @@
+#!/usr/bin/env ruby
+# frozen_string_literal: true
+
+# Verifies that every gem pinned in a Gemfile.lock can actually install on the
+# lowest Ruby version the project claims to support.
+#
+# `bundle update` resolves against the Ruby you are running right now. On a
+# machine running Ruby 4.0 it will happily pick a gem whose gemspec says
+# `required_ruby_version >= 3.3`, producing a lockfile that cannot install in a
+# CI job pinned to 3.2. Tests and RuboCop stay green locally; CI dies on
+# `bundle install`.
+#
+#   ruby check_lock_ruby.rb --project PATH [--ruby X.Y.Z] [--json]
+#
+# Without --ruby the floor is inferred from, in order of precedence:
+#   the gemspec's required_ruby_version, `ruby "..."` in the Gemfile,
+#   .ruby-version, and every ruby-version: entry in .github/workflows/*.yml.
+# The lowest of those wins — that is the Ruby the lockfile has to survive.
+#
+# Exit status: 0 when the lockfile installs on the floor, 1 when it does not,
+# 2 on a usage or parsing error.
+
+require "bundler"
+require "json"
+require "net/http"
+require "optparse"
+require "uri"
+
+options = { project: Dir.pwd, json: false }
+OptionParser.new do |o|
+  o.banner = "usage: check_lock_ruby.rb --project PATH [--ruby X.Y.Z] [--json]"
+  o.on("--project PATH", "Project directory (default: cwd)") { |v| options[:project] = v }
+  o.on("--ruby VERSION", "Ruby floor to check against (default: inferred)") { |v| options[:ruby] = v }
+  o.on("--json", "Machine-readable output") { options[:json] = true }
+end.parse!
+
+root = File.expand_path(options[:project])
+lock_path = File.join(root, "Gemfile.lock")
+
```
(tronqué : 81 lignes de plus)

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Check the actual minimum Ruby patch**

When the inferred or explicit floor is `3.2`, replacing it with `3.2.99` makes a locked gem requiring `>= 3.2.1` appear compatible, even though the project's `>= 3.2` requirement includes Ruby 3.2.0 and that bundle cannot install there. Compare against `Gem::Version.new(floor)` so an abbreviated minor denotes its real minimum, or raise the declared project floor accordingly.

AGENTS.md reference: [AGENTS.md:L58-L58](https://github.com/sxnlabs/einvoicing/blob/d475ad080332f5911ee7bdd62ff37dd0632cd76c/AGENTS.md#L58-L58)

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-31T09:47:29Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `d475ad0803`
    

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

**chatgpt-codex-connector** (2026-08-31T09:38:33Z)

<!-- codex-pull-request-review-summary -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-08-31T09:47:32.431089Z">2026-08-31T09:47:32.431089Z</relative-time> | `d475ad0` | PR opened |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>
