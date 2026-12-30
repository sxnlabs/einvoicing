# Bound each job body to the jobs mapping

Pull request #25

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-31T09:43:29Z
- Mise à jour : 2026-08-31T09:48:08Z
- Fermée : 2026-08-31T09:48:06Z
- Fusionnée : 2026-08-31T09:48:06Z
- Fusionnée par : 4e4c52
- Branche : `claude/bound-guard-jobs-mapping` vers `master`
- Commit de fusion : `58da2a3756db2259bf183a664b50362050431421`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/25

## Description

Codex a trouvé ce trou sur [einvoicing-connect#8](https://github.com/sxnlabs/einvoicing-connect/pull/8), où le même fichier vit. Reporté ici pour que les deux copies ne divergent pas.

YAML autorise une clé de premier niveau après `jobs:` — `permissions:`, `env:`. Le corps du dernier job courait alors jusqu'à la fin du fichier, son indentation minimale tombait à zéro, les lectures au niveau du job ne trouvaient ni `runs-on` ni `timeout-minutes`, et le job était sauté en silence.

Reproduit avant correction :

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - run: sudo apt-get update

permissions:
  contents: read
```

→ `1 workflow(s) : chaque job est borne.`, exit 0. Un job qui tourne 360 minutes et les facture, déclaré sain par le garde-fou qui existe précisément pour ça.

Après correction, le cas est signalé (exit 1) et les deux workflows réels des deux dépôts restent verts.

## Vérifications

`rspec` 325 / 0 (4 pending) · `rubocop` 57 fichiers / 0 offense · `ci-timeout-guard` 2 workflows bornés.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Fils de revue

### script/ci-timeout-guard.py:72 (non résolu)

**chatgpt-codex-connector** (2026-08-31T09:47:58Z) sur le commit `80c34151675b9b66d6f00860dfa15cc97dce69a3`

```diff
@@ -56,15 +58,31 @@ def audit(path: Path, ceiling: int) -> list[str]:
 
     job_key_re = re.compile(JOB_KEY_TEMPLATE.format(indent=re.escape(indent)))
 
-    starts = [n for n in range(jobs_at + 1, len(lines)) if job_key_re.match(lines[n])]
+    # Le mapping `jobs:` s'arrete a la premiere cle de premier niveau qui le
+    # suit. YAML autorise `permissions:` ou `env:` apres lui, et sans cette
+    # borne le corps du dernier job court jusqu'a la fin du fichier : son
+    # indentation minimale tombe a zero, les controles ne trouvent alors ni
+    # `runs-on` ni `timeout-minutes`, et le job est saute en silence.
+    jobs_end = next(
+        (
+            n
+            for n in range(jobs_at + 1, len(lines))
+            if lines[n].strip()
+            and not lines[n].startswith((" ", "\t"))
+            and not lines[n].lstrip().startswith("#")
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Do not treat scalar continuations as root keys**

When a job contains a valid multiline quoted scalar whose continuation begins at column zero (for example, a multiline `name`), this predicate mistakes that continuation for the end of `jobs:`. The truncated job body then contains no `runs-on`, so the guard skips it and exits successfully even if the job lacks `timeout-minutes`; a YAML parser accepts this input and folds the continuation into the scalar. Detect an actual top-level mapping key rather than every unindented non-comment line.

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-31T09:47:58Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `80c3415167`
    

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

**chatgpt-codex-connector** (2026-08-31T09:43:41Z)

<!-- codex-pull-request-review-summary -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-08-31T09:48:00.584658Z">2026-08-31T09:48:00.584658Z</relative-time> | `80c3415` | PR opened |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>
