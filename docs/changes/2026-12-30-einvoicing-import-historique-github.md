# einvoicing : import de l'historique GitHub (PR et issues)
- Date : 2026-12-30
- Auteur : Nathan
- SHA de base : bc6c498b17c77c3f3162b38ddf9dcb55d6bbab05
- Risque : ordinaire (documentation seule, aucun code applicatif)
- Relu par : claude
- Statut: landed

## Pourquoi

einvoicing est trunk depuis l'atterrissage de son passage en trunk : les PR et les issues GitHub, qui expliquent le code, vivent désormais dans le dépôt, comme pour les pilotes. Il faut les importer avant de désactiver les issues sur GitHub.

## Ce qui change (et ce qui disparaît)

- `docs/history/pulls/<n>-<slug>.md` : les 39 PR de `sxnlabs/einvoicing` (description, commentaires, revues, fils de review, réactions, checks finaux).
- `docs/issues/gh-<n>-<slug>.md` : les 0 issues GitHub (0 ouvertes) avec commentaires et statut.
- Pièces jointes : Aucune image.
- Export brut (JSON de l'API GitHub) archivé hors dépôt dans `~/Backups/github-export/sxnlabs-einvoicing/`.

## Décisions prises

- Import par `python3.15 -m trunk.gh_import sxnlabs/einvoicing --assets-dir …`, comme pour GECOBAT.
- Comptes vérifiés contre `gh api search/issues` : 39 PR et 0 issues, identiques. PR #13 comparée à `gh pr view` : titre identique.
- Aucune PR ouverte au moment de l'import.

## Review
| Source | Constat | Sort | Preuve |
|--------|---------|------|--------|
| claude | Import GitHub : aucun motif de secret (jetons GitHub, Stripe, AWS, Scaleway, Slack, clés privées) ; comptes identiques à GitHub ; pièces jointes hors du dépôt | aucun bloquant | `grep -rnE` des motifs sur `docs/history` et `docs/issues` : 0 résultat ; `find docs/history docs/issues -type f ! -name '*.md'` : 0 |

## Porte
Les trailers du commit atterri (`Gate-CI`, `Gate-CodeScene`) donnent les lignes exactes.
- QA, captures : sans objet (aucun rendu).

## Issues fermées
Aucune.
