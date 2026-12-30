# Set up CI with the full control suite

Pull request #23

- Auteur : 4e4c52
- État : CLOSED
- Créée : 2026-08-31T09:11:18Z
- Mise à jour : 2026-08-31T09:45:12Z
- Fermée : 2026-08-31T09:36:01Z
- Branche : `claude/setup-ci` vers `claude/declare-runtime-deps`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/23

## Description

> Basée sur `claude/declare-runtime-deps` ([#22](https://github.com/sxnlabs/einvoicing/pull/22)). GitHub rebasera la base sur `master` au merge de celle-ci.

Six jobs, dont deux existent à cause de bugs que ce dépôt a réellement publiés.

| Job | Ce qu'il garde |
|---|---|
| `test` (3.2, 4.0) | Le plancher déclaré et le Ruby courant. Pas la fenêtre complète : chaque job se paie, et les deux bords sont là où ça casse. |
| `lint`, `audit` | RuboCop et bundler-audit, une fois chacun. |
| `lock` | Le lockfile installe sur le Ruby le plus bas supporté. |
| `isolation` (3.2, 4.0) | La gem construite s'installe et se charge dans un bundle qui ne contient qu'elle. |
| `facturx` | Inchangé — le seul job qui valide l'artefact plutôt que le code. |

## Les deux jobs nés d'un bug

**`lock`** — `bundle update` résout contre la machine qui le lance. Sur un poste en 4.0 il choisit sans broncher une gem exigeant `>= 3.3`, et le lockfile cesse d'installer en CI ; ni les tests ni le linter ne le voient, ils tournent sur le Ruby qui va bien. C'est exactement ce qui s'est produit avec `parallel 2.1.0`. Une gem que le script n'a **pas pu lire** compte comme un échec, pas comme un succès : annoncer OK sur 70 gems non vérifiées parce que RubyGems a rate-limité le run ferait de ce job une décoration.

**`isolation`** — le bundle de développement porte toutes les gems de l'outillage, donc un `require` que le gemspec a oublié résout quand même et la suite reste verte ; le consommateur, lui, prend un `LoadError`. Le script part de la **gem construite**, pas du répertoire de travail : une source `path` n'applique jamais `s.files` et ne peut donc pas voir un fichier que le paquet publié laisse derrière lui.

## Corrections en passant

- `actions/setup-ruby@v1` est archivé et sélectionne parmi les Ruby préinstallés au lieu d'en installer un : rien ne garantissait que le `3.2` épinglé était la version qui tournait. Remplacé par `ruby/setup-ruby@v1`.
- `BUNDLE_FROZEN` est posé pour tout le workflow. `bundler-cache` lance un `bundle install` non gelé : sans ça, chaque job validait un lockfile qu'il venait de réécrire lui-même.
- `ci-timeout-guard.py` avait deux trous qui le faisaient passer sur les formes mêmes qu'il refuse : un `timeout-minutes` d'**étape** satisfaisait le contrôle du job, et une indentation à quatre espaces sous `jobs:` lui faisait ne voir aucun job et rendre un verdict vert. Les deux sont fermés, et un bloc `jobs:` sans job reconnu est maintenant une erreur.

## SimpleCov

Seuils calés sur ce que la suite atteint déjà, arrondis vers le bas — un cliquet, pas une cible. Appliqués au seul run complet, pour qu'une boucle TDD sur un fichier ne sorte plus en échec de couverture avec tous les tests au vert, et en CI au seul leg qui pose `COVERAGE_GATE` : la table de branches produite par `Coverage` n'est pas identique d'une version de Ruby à l'autre.

## i18n-tasks essayé puis abandonné

Tous les lookups passent par `Einvoicing::I18n.t`, un wrapper qui préfixe la clé ; ses scanners ne reconnaissent qu'un `I18n.t("clé.complète")` littéral. Il a rapporté **zéro clé utilisée** — ce qui rendait `missing` faussement parfait et `unused` faussement total (35 clés sur 35) — tout en tirant railties et quarante autres gems, dont `rbs 4.x` qui exige Ruby ≥ 3.3 et cassait le plancher.

`spec/locales_spec.rb` reprend son volet `missing` sans aucune dépendance : parité des locales, aucune clé laissée sans traduction, et résolution de chaque clé littérale que le code cherche. Il ne remplace pas `unused` — des clés sont aussi construites par interpolation ici.

## Vérifications

`rspec` 325 / 0 (4 pending, Saxon absent localement) · `rubocop` 57 fichiers / 0 offense · `bundle-audit` aucune vulnérabilité · `check_lock_ruby` OK sur 3.2 · `check_isolated_load` OK · `ci-timeout-guard` OK · `BUNDLE_FROZEN=true bundle check` satisfait. Chaque garde-fou a été vérifié dans les deux sens, y compris le gate de couverture (run partiel exit 0, seuil trop haut exit 2).

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Fils de revue

### spec/spec_helper.rb:22 (résolu, obsolète)

**chatgpt-codex-connector** (2026-08-31T09:26:01Z) sur le commit `63046999309bf3230b7bdf9903bccd90fd787230`

```diff
@@ -1,5 +1,30 @@
 # frozen_string_literal: true
 
+# Must load before anything under lib/, or the files already required by the
+# time SimpleCov starts are reported as entirely uncovered.
+require "simplecov"
+SimpleCov.start do
+  add_filter "/spec/"
+  enable_coverage :branch
+
+  # A ratchet, not a target: these are the numbers this suite already reaches,
+  # rounded down. Raise them when coverage improves, never lower them to make a
+  # branch pass — an uncovered line is a missing test, not a threshold problem.
+  #
+  # It only applies to a full run. Running one file — in a TDD loop, from an
+  # editor, in a pre-commit hook — would otherwise exit non-zero on coverage
+  # with every test passing.
+  #
+  # And in CI only on the leg that sets COVERAGE_GATE. The branch table the
+  # Coverage module produces is not identical across Ruby versions, and with
+  # four branches of headroom the 3.2 leg could drop under the floor without a
+  # line of code changing.
+  full_run = ARGV.none? { |argument| argument.start_with?("spec/") }
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Exempt example-filtered runs from the coverage gate**

When running the documented `bundle exec rspec -e "generates CII XML"` command, no argument starts with `spec/`, so `full_run` is incorrectly true; outside CI, `gated` is also true, causing SimpleCov to enforce full-suite thresholds and return a failure even when the selected example passes. Detect RSpec selection options such as `-e`/`--example` or enable the gate only when the invocation truly has no test-selection arguments.

AGENTS.md reference: [AGENTS.md:L12-L16](https://github.com/sxnlabs/einvoicing/blob/63046999309bf3230b7bdf9903bccd90fd787230/AGENTS.md#L12-L16)

Useful? React with 👍 / 👎.

**4e4c52** (2026-08-31T09:32:57Z) sur le commit `63046999309bf3230b7bdf9903bccd90fd787230`

Corrigé en dc3e082, avant ce commentaire. Reproduit : `bundle exec rspec -e "..."` sortait bien en 2 avec tous les exemples sélectionnés au vert. Tout argument compte désormais comme run partiel (`ARGV.empty?`), ce qui couvre aussi `-t @tag` et les chemins absolus.

_🤖 Addressed by [Claude Code](https://claude.com/claude-code)_

### script/check_isolated_load.rb:158 (résolu)

**chatgpt-codex-connector** (2026-08-31T09:26:01Z) sur le commit `63046999309bf3230b7bdf9903bccd90fd787230`

```diff
@@ -0,0 +1,164 @@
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
(tronqué : 91 lignes de plus)

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Verify non-Ruby assets in the isolated package**

When `s.files` omits a required asset, this check still passes because it only requires packaged `*.rb` files. The current gemspec, for example, does not select `lib/**/*.xsd`, so the built gem excludes all bundled Factur-X schemas while this new packaging gate remains green; omitted locales can likewise go unnoticed because setup accepts an empty glob. Assert the expected assets in the unpacked tree or exercise the runtime paths that read them.

AGENTS.md reference: [AGENTS.md:L51-L52](https://github.com/sxnlabs/einvoicing/blob/63046999309bf3230b7bdf9903bccd90fd787230/AGENTS.md#L51-L52)

Useful? React with 👍 / 👎.

**4e4c52** (2026-08-31T09:32:59Z) sur le commit `63046999309bf3230b7bdf9903bccd90fd787230`

Traité en deux temps : dc3e082 a ajouté la comparaison des assets runtime entre le checkout et le paquet construit, et 01c98c0 y ajoute `lib/**/*.icc` — `formats/facturx.rb:169` embarque `srgb.icc` dans chaque PDF/A-3. Reproduit : retirer le glob de `s.files` rend le contrôle rouge.

`lib/**/*.xsd` reste volontairement hors du contrôle : aucun code de `lib/` ne lit les schémas Factur-X, le seul lecteur est `spec/support/schema_validation.rb`. Leur absence du paquet publié est correcte, pas un défaut.

_🤖 Addressed by [Claude Code](https://claude.com/claude-code)_

### script/ci-timeout-guard.py:67 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:45:06Z) sur le commit `01c98c07bf0e36ec493393d7fc0047771cee9345`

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
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Stop the final job at the next top-level key**

When a valid top-level workflow key such as `permissions:` appears after `jobs:`, the final job body extends through EOF. Its computed `key_indent` then becomes zero, so the job-level `runs-on` is not detected and an unbounded final job is silently skipped; I reproduced this with `permissions` after an unbounded job and the guard reported success. End the final job at the next unindented top-level key rather than at the end of the file.

Useful? React with 👍 / 👎.

### script/check_lock_ruby.rb:120 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:45:06Z) sur le commit `01c98c07bf0e36ec493393d7fc0047771cee9345`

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

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Compare against the exact declared Ruby floor**

When a locked dependency requires a patch-level floor such as `>= 3.2.1`, converting the project's declared `>= 3.2` floor to `3.2.99` makes this check pass even though Ruby 3.2.0 satisfies the gem's own requirement and cannot install that dependency. Compare against `Gem::Version.new(floor)` (effectively 3.2.0 here), or raise the declared project floor explicitly.

AGENTS.md reference: [AGENTS.md:L58-L58](https://github.com/sxnlabs/einvoicing/blob/01c98c07bf0e36ec493393d7fc0047771cee9345/AGENTS.md#L58-L58)

Useful? React with 👍 / 👎.

### script/check_isolated_load.rb:110 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:45:06Z) sur le commit `01c98c07bf0e36ec493393d7fc0047771cee9345`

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

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Verify every packaged asset matched by each glob**

When a runtime-asset glob contains multiple files, this condition passes as soon as the package contains any one of them. For example, packaging only the English locale while omitting the French locale still leaves both sides nonempty and reports success, even though French consumers lose all translations. Fresh evidence in the amended code is this new `any?` presence check; compare the complete relative file sets for each glob instead.

Useful? React with 👍 / 👎.

### spec/locales_spec.rb:117 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:45:06Z) sur le commit `01c98c07bf0e36ec493393d7fc0047771cee9345`

```diff
@@ -0,0 +1,132 @@
+# frozen_string_literal: true
+
+require "spec_helper"
+require "ripper"
+require "yaml"
+
+# i18n-tasks does not work on this gem: every lookup goes through
+# `Einvoicing::I18n.t`, a wrapper that prefixes
+# the key with `einvoicing.`, and its scanners only recognise a literal
+# `I18n.t("full.key")`. It reported zero keys in use — which made `missing`
+# falsely perfect and `unused` falsely total — while dragging railties and
+# forty other gems into the lockfile. This spec replaces its `missing` side with
+# no dependencies, by lexing the call sites the gem actually writes. It does not
+# replace `unused`: keys are also built by interpolation here, so nothing can
+# tell an orphan from a key only ever reached dynamically.
+RSpec.describe "locales" do
+  let(:root) { File.expand_path("..", __dir__) }
+  let(:locale_files) { Dir[File.join(root, "config/locales/*.yml")].sort }
+
+  let(:used_keys) do
+    Dir[File.join(root, "lib/**/*.rb")].sort.flat_map do |file|
+      translation_keys(File.read(file, encoding: "UTF-8"))
+    end.uniq.sort
+  end
+
+  # Each file nests everything under its locale ("en:", "fr:"). That root is
+  # stripped, otherwise every key would compare as different across locales.
+  let(:locales) do
+    locale_files.to_h do |file|
+      data = YAML.safe_load_file(file)
+      locale = data.keys.first
+      [ locale, data.fetch(locale) ]
+    end
+  end
+
+  # Every leaf, flattened to ["a.b.c", value], per locale.
+  def leaves(node, prefix = [])
+    return [ [ prefix.join("."), node ] ] unless node.is_a?(Hash)
+
```
(tronqué : 78 lignes de plus)

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Reject already-prefixed translation keys**

When code accidentally calls the wrapper with an already-prefixed key such as `Einvoicing::I18n.t("einvoicing.errors.invoice.number_missing")`, `known.include?(key)` accepts it even though the wrapper adds another `einvoicing.` prefix and the runtime lookup misses. Only compare the literal wrapper argument after adding the prefix that `Einvoicing::I18n.t` applies.

Useful? React with 👍 / 👎.

### spec/spec_helper.rb:8 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:45:06Z) sur le commit `01c98c07bf0e36ec493393d7fc0047771cee9345`

```diff
@@ -1,5 +1,34 @@
 # frozen_string_literal: true
 
+# Must load before anything under lib/, or the files already required by the
+# time SimpleCov starts are reported as entirely uncovered.
+require "simplecov"
+SimpleCov.start do
+  add_filter "/spec/"
+  enable_coverage :branch
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Track unloaded library files in coverage**

When a file under `lib/` is never required by the suite—currently the optional Rails engine is one example—SimpleCov does not include it in the denominator unless `track_files` is configured. Entirely untested new or optional files can therefore be added while both coverage thresholds remain green; add `track_files "lib/**/*.rb"` so the gate measures all shipped Ruby code.

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-31T09:26:01Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `6304699930`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>

**4e4c52** : COMMENTED (2026-08-31T09:32:57Z)

**4e4c52** : COMMENTED (2026-08-31T09:32:59Z)

**chatgpt-codex-connector** : COMMENTED (2026-08-31T09:45:05Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `01c98c07bf`
    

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

**chatgpt-codex-connector** (2026-08-31T09:11:29Z)

<!-- codex-pull-request-review-summary -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-08-31T09:45:08.841481Z">2026-08-31T09:45:08.841481Z</relative-time> | `01c98c0` | New commits |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>
