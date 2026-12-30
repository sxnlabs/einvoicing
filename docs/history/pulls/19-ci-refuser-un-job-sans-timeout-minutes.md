# ci: refuser un job sans timeout-minutes

Pull request #19

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-20T19:58:34Z
- Mise à jour : 2026-08-20T20:59:20Z
- Fermée : 2026-08-20T20:59:18Z
- Fusionnée : 2026-08-20T20:59:17Z
- Fusionnée par : 4e4c52
- Branche : `ci/garde-fou-timeouts` vers `master`
- Commit de fusion : `b7fcfc7a38715ca9a45fb4cea53553898b1a3fd9`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/19

## Description

Troisieme piece du chantier CI du 20/08/2026.

Le `timeout-minutes` pose sur chaque job la semaine derniere est une ligne de
YAML : elle se supprime, elle s'oublie dans un depot cree demain. Ce garde-fou
fait echouer la CI si un job de ce depot repart sans plafond.

Il ne se declenche **que** lorsqu'un fichier de `.github/workflows/` est touche,
donc il ne coute rien le reste du temps. Aucune dependance : `python3` est
preinstalle, le verdict tombe en deux secondes, avant toute installation.

Rappel du cout evite : 102 $ sur 247 $ de facture Actions en aout venaient de 19
jobs figes jusqu'au plafond de 6 h de GitHub, tous sans `timeout-minutes`.


## Fils de revue

### script/ci-timeout-guard.py:27 (non résolu)

**chatgpt-codex-connector** (2026-08-20T20:04:17Z) sur le commit `00d2e2f8a415041929ae82b0ffedaa1da4123386`

```diff
@@ -0,0 +1,104 @@
+#!/usr/bin/env python3
+"""Refuse un workflow dont un job n'a pas de `timeout-minutes`.
+
+Un job sans timeout explicite tourne jusqu'au plafond de 6 h de GitHub, et
+chaque minute est facturee. Les 19 et 20 aout 2026, seize jobs se sont figes
+sur l'etape `apt-get` de deux depots : 5 834 minutes, 35 $. Le meme incident sur
+un runner macOS en debut de mois avait coute 67 $. Aucun de ces jobs n'avait de
+`timeout-minutes` — GitHub applique alors 360 minutes par defaut.
+
+Ce garde-fou echoue si un seul job du depot repasse dans cet etat. Il ne depend
+que de la bibliotheque standard : il tourne en premiere etape, avant toute
+installation, pour que la CI casse en deux secondes et pas en six heures.
+
+    python3 script/ci-timeout-guard.py [--max N] [chemin ...]
+
+Analyse ligne a ligne, pas de PyYAML : c'est le prix de « zero dependance, des
+la premiere etape ». Le format vise est celui que GitHub impose de toute facon
+(cle de job indentee de deux espaces sous `jobs:`).
+"""
+from __future__ import annotations
+
+import re
+import sys
+from pathlib import Path
+
+JOBS_RE = re.compile(r"^jobs:[ \t]*(#.*)?$")
+JOB_KEY_RE = re.compile(r"^  ([A-Za-z0-9_-]+):[ \t]*(#.*)?$")
```

**<sub><sub>![P1 Badge](https://img.shields.io/badge/P1-orange?style=flat)</sub></sub>  Recognize valid job-key indentation**

Match job keys by their YAML nesting level rather than requiring exactly two spaces. GitHub workflows may validly indent entries beneath `jobs:` with four spaces (or use quoted job IDs); in those cases `starts` is empty, so a workflow containing unbounded jobs exits successfully with “chaque job est borne” without examining any job.

Useful? React with 👍 / 👎.

### script/ci-timeout-guard.py:55 (non résolu)

**chatgpt-codex-connector** (2026-08-20T20:04:17Z) sur le commit `00d2e2f8a415041929ae82b0ffedaa1da4123386`

```diff
@@ -0,0 +1,104 @@
+#!/usr/bin/env python3
+"""Refuse un workflow dont un job n'a pas de `timeout-minutes`.
+
+Un job sans timeout explicite tourne jusqu'au plafond de 6 h de GitHub, et
+chaque minute est facturee. Les 19 et 20 aout 2026, seize jobs se sont figes
+sur l'etape `apt-get` de deux depots : 5 834 minutes, 35 $. Le meme incident sur
+un runner macOS en debut de mois avait coute 67 $. Aucun de ces jobs n'avait de
+`timeout-minutes` — GitHub applique alors 360 minutes par defaut.
+
+Ce garde-fou echoue si un seul job du depot repasse dans cet etat. Il ne depend
+que de la bibliotheque standard : il tourne en premiere etape, avant toute
+installation, pour que la CI casse en deux secondes et pas en six heures.
+
+    python3 script/ci-timeout-guard.py [--max N] [chemin ...]
+
+Analyse ligne a ligne, pas de PyYAML : c'est le prix de « zero dependance, des
+la premiere etape ». Le format vise est celui que GitHub impose de toute facon
+(cle de job indentee de deux espaces sous `jobs:`).
+"""
+from __future__ import annotations
+
+import re
+import sys
+from pathlib import Path
+
+JOBS_RE = re.compile(r"^jobs:[ \t]*(#.*)?$")
+JOB_KEY_RE = re.compile(r"^  ([A-Za-z0-9_-]+):[ \t]*(#.*)?$")
+TIMEOUT_RE = re.compile(r"^\s+timeout-minutes:[ \t]*(\S+)")
+# Un job qui delegue a un workflow reutilisable ne porte pas son propre
+# `runs-on` : le timeout vit dans le workflow appele, pas ici.
+USES_WORKFLOW_RE = re.compile(r"^\s+uses:[ \t]*\S+\.ya?ml(@\S+)?[ \t]*$")
+RUNS_ON_RE = re.compile(r"^\s+runs-on:")
+
+
+def audit(path: Path, ceiling: int) -> list[str]:
+    lines = path.read_text(encoding="utf-8").splitlines()
+    problems: list[str] = []
+
+    jobs_at = next((n for n, l in enumerate(lines) if JOBS_RE.match(l)), None)
```
(tronqué : 16 lignes de plus)

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Match only job-level timeout declarations**

Restrict this lookup to properties at the job's indentation level. As written, any nested key named `timeout-minutes` is accepted; for example, an action step with `with: { timeout-minutes: 5 }` makes an otherwise unbounded job pass the guard even though that value is only an action input and GitHub still applies the six-hour job default.

Useful? React with 👍 / 👎.

### .github/workflows/ci-guard.yml:19 (non résolu)

**chatgpt-codex-connector** (2026-08-20T20:04:17Z) sur le commit `00d2e2f8a415041929ae82b0ffedaa1da4123386`

```diff
@@ -0,0 +1,38 @@
+name: Garde-fou CI
+
+# Ne se declenche que lorsqu'un workflow est touche. Le reste du temps il ne
+# consomme rien : c'est un garde-fou, pas une etape de build.
+#
+# Ce qu'il empeche : qu'un job reparte sans `timeout-minutes`. GitHub applique
+# alors 360 minutes, et facture les 360. Les 19 et 20 aout 2026, seize jobs se
+# sont figes sur `apt-get` dans deux depots : 5 834 minutes, 35 $. Le meme
+# incident sur un runner macOS avait coute 67 $ en debut de mois.
+#
+# C'est la deuxieme des quatre defenses. La premiere est le `timeout-minutes`
+# lui-meme ; la troisieme la sentinelle Hermes, qui annule ce qui tourne trop
+# longtemps quel que soit le depot ; la quatrieme le plafond de depense de
+# l'org. Voir Hermes : ci_couts_github_actions.md
+
+on:
+  pull_request:
+    paths:
+      - ".github/workflows/**"
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Run the workflow when its guard script changes**

Include `script/ci-timeout-guard.py` in this path filter. A pull request that changes only the guard implementation currently does not run this workflow, so a broken or accidentally disabled audit can be merged without exercising it; subsequent workflow changes then rely on that unchecked version.

Useful? React with 👍 / 👎.

### script/ci-timeout-guard.py:60 (non résolu)

**chatgpt-codex-connector** (2026-08-20T20:04:17Z) sur le commit `00d2e2f8a415041929ae82b0ffedaa1da4123386`

```diff
@@ -0,0 +1,104 @@
+#!/usr/bin/env python3
+"""Refuse un workflow dont un job n'a pas de `timeout-minutes`.
+
+Un job sans timeout explicite tourne jusqu'au plafond de 6 h de GitHub, et
+chaque minute est facturee. Les 19 et 20 aout 2026, seize jobs se sont figes
+sur l'etape `apt-get` de deux depots : 5 834 minutes, 35 $. Le meme incident sur
+un runner macOS en debut de mois avait coute 67 $. Aucun de ces jobs n'avait de
+`timeout-minutes` — GitHub applique alors 360 minutes par defaut.
+
+Ce garde-fou echoue si un seul job du depot repasse dans cet etat. Il ne depend
+que de la bibliotheque standard : il tourne en premiere etape, avant toute
+installation, pour que la CI casse en deux secondes et pas en six heures.
+
+    python3 script/ci-timeout-guard.py [--max N] [chemin ...]
+
+Analyse ligne a ligne, pas de PyYAML : c'est le prix de « zero dependance, des
+la premiere etape ». Le format vise est celui que GitHub impose de toute facon
+(cle de job indentee de deux espaces sous `jobs:`).
+"""
+from __future__ import annotations
+
+import re
+import sys
+from pathlib import Path
+
+JOBS_RE = re.compile(r"^jobs:[ \t]*(#.*)?$")
+JOB_KEY_RE = re.compile(r"^  ([A-Za-z0-9_-]+):[ \t]*(#.*)?$")
+TIMEOUT_RE = re.compile(r"^\s+timeout-minutes:[ \t]*(\S+)")
+# Un job qui delegue a un workflow reutilisable ne porte pas son propre
+# `runs-on` : le timeout vit dans le workflow appele, pas ici.
+USES_WORKFLOW_RE = re.compile(r"^\s+uses:[ \t]*\S+\.ya?ml(@\S+)?[ \t]*$")
+RUNS_ON_RE = re.compile(r"^\s+runs-on:")
+
+
+def audit(path: Path, ceiling: int) -> list[str]:
+    lines = path.read_text(encoding="utf-8").splitlines()
+    problems: list[str] = []
+
+    jobs_at = next((n for n, l in enumerate(lines) if JOBS_RE.match(l)), None)
```
(tronqué : 21 lignes de plus)

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Accept YAML anchors on timeout values**

Resolve YAML scalar syntax before converting the timeout to an integer. GitHub Actions accepts anchors and aliases, so a compliant declaration such as `timeout-minutes: &limit 25` (or a later `timeout-minutes: *limit`) is valid, but this code extracts `&limit` or `*limit` and rejects the workflow as though its timeout were not an integer.

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-20T20:04:16Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `00d2e2f8a4`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>
