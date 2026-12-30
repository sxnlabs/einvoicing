# einvoicing passe en trunk : `bin/ci` pour la porte locale
- Date : 2026-12-30
- Auteur : Nathan
- SHA de base : 4f8a59b
- Risque : ordinaire (outillage CI et documentation, aucun code applicatif)
- Relu par : claude
- Statut: landed

## Pourquoi

Vague 2 du passage de tous les projets hors Manda en trunk (`~/Workspace/SXN-Labs/trunk/docs/specs/2026-12-29-migration-trunk/decisions.md`). La porte locale `trunk gate ci` exécute `bin/ci` sur la VM `ci` du Mac `server`.

## Ce qui change (et ce qui disparaît)

- `bin/ci` : en bash, les jobs de `.github/workflows/ci.yml` à la suite : garde-fou des timeouts, RSpec sur les trois Ruby de la matrice (3.3.14, 4.0.10, 4.1.0 ; `COVERAGE_GATE=1` sur la 4.0 seule, comme le workflow), RuboCop, bundle-audit, lock installable sur le plancher, chargement en bundle isolé sur les trois Ruby, puis la validation Factur-X par Mustang CLI 2.22.0 (jar gardé en cache dans `~/.cache/mustang/` du runner, Java 21 et polices DejaVu déjà sur la VM). `BUNDLE_FROZEN=true` partout, comme le workflow.
- `.ruby-version` : 4.0.10, le Ruby du toolcache qui tient la jambe « 4.0 » du workflow (seuil de couverture, linters).
- `.github/workflows/ci.yml` : `master` devient `main` (branche par défaut renommée sur GitHub le 30/12), le temps que le workflow soit désactivé.
- `einvoicing.gemspec` : `changelog_uri` pointe sur `blob/main`.
- `AGENTS.md`, `CLAUDE.md` : paragraphe trunk partagé (`docs/agents-snippet.md` de trunk).
- `.gitignore` : `/docs/progress/`.
- Hors dépôt : entrée `einvoicing` dans `trunk/repos.py`, hook `pre-push` de trunk, remote `server` (`~/Backups/git/einvoicing.git`).

## Décisions prises

- Ruby 3.3.14 (plancher du gemspec, `>= 3.3`) ajouté au toolcache de la VM par `ci-prewarm-ruby`, le même mécanisme que les autres versions.
- `bin/ci` retire le droit d'écriture du groupe sur les fichiers suivis avant les tests : le runner de la VM extrait avec un umask 002, GitHub avec 022, et `spec/einvoicing/packaging_spec.rb` refuse une gem dont le groupe peut écrire les fichiers. Vu rouge à la première porte, vert ensuite.
- Publication : `trunk deploy einvoicing` construit et pousse la gem quand la version du gemspec change, rien sinon.

## Review
| Source | Constat | Sort | Preuve |
|--------|---------|------|--------|
| claude | `bin/ci` relu contre ce que le dépôt vérifiait avant (workflow, Rakefile, README) ; aucune vérification retirée | aucun bloquant | porte verte sur ce commit (trailers) |

## Porte
Les trailers du commit atterri (`Gate-CI`, `Gate-CodeScene`) donnent les lignes exactes.
- QA, captures : sans objet (aucun rendu).

## Issues fermées
Aucune.
