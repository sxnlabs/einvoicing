# ci: borner chaque job avec timeout-minutes

Pull request #18

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-20T16:31:42Z
- Mise à jour : 2026-08-20T16:34:45Z
- Fermée : 2026-08-20T16:33:26Z
- Fusionnée : 2026-08-20T16:33:26Z
- Fusionnée par : 4e4c52
- Branche : `ci/job-timeouts` vers `master`
- Commit de fusion : `f8f12774a728104ac3d4eee83ce2d2389d3ed2c2`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/18

## Description

Filet de securite uniquement, aucun changement de comportement.

Un job sans `timeout-minutes` explicite tourne jusqu'au plafond de **6 heures** de
GitHub, integralement facture. Les 19 et 20 aout, 16 jobs se sont figes sur
`edl-diagnostic` et `argos` -- tous bloques sur l'etape `Install packages`
(`apt-get` qui attend une reponse qui ne viendra jamais) -- pour 35 $ de minutes
Linux. Le meme incident sur `Sansoif-Apple` en debut de mois a coute 67 $ en macOS.

Cette PR borne chaque job de ce depot et ajoute `DEBIAN_FRONTEND=noninteractive`
la ou `apt-get` est utilise.

Meme correctif deja merge sur edl-diagnostic #207, argos #332 et You-And-Me #134.


## Fils de revue

### .github/workflows/ci.yml:10 (non résolu)

**chatgpt-codex-connector** (2026-08-20T16:34:45Z) sur le commit `6a7d3ffa5b47ee014f54c92a9862b842935d4b73`

```diff
@@ -6,9 +6,13 @@ on:
   pull_request:
     branches: [master]
 
+env:
+  DEBIAN_FRONTEND: noninteractive
```

**<sub><sub>![P2 Badge](https://img.shields.io/badge/P2-yellow?style=flat)</sub></sub>  Pass the noninteractive setting through sudo**

When the `Install system fonts` step runs `sudo apt-get`, sudo's default `env_reset` policy removes this job-level variable (`sudo -V` describes this as “Reset the environment to a default set of variables,” and `DEBIAN_FRONTEND` is not preserved). Therefore, if apt/debconf requests input, it can still stall until the new 25-minute timeout. Set `DEBIAN_FRONTEND=noninteractive` on the privileged command itself or explicitly preserve it through sudo.

Useful? React with 👍 / 👎.

## Revues

**chatgpt-codex-connector** : COMMENTED (2026-08-20T16:34:45Z)


### 💡 Codex Review

Here are some automated review suggestions for this pull request.

**Reviewed commit:** `6a7d3ffa5b`
    

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.




Codex can also answer questions or update the PR. Try commenting "@codex address that feedback".
            
</details>
