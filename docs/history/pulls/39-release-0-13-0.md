# Release 0.13.0

Pull request #39

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-12-28T21:54:20Z
- Mise à jour : 2026-12-28T22:42:44Z
- Fermée : 2026-12-28T21:55:26Z
- Fusionnée : 2026-12-28T21:55:26Z
- Fusionnée par : 4e4c52
- Branche : `release/0.13.0` vers `master`
- Commit de fusion : `4f8a59bb4a0404085ea7ca8a378059fa522ef12d`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/39
- Réactions : 👍 4e4c52

## Description

Release 0.13.0: invoices keep their Factur-X identification with hexapdf 1.13, UBL credit notes follow the UBL 2.1 schema, and equal VAT rates of different types share one breakdown.

`FacturX.embed` can now raise `FacturXIdentificationMissing` instead of returning a PDF no recipient would recognise. The changelog has the details. Only the version, the changelog date and the lock change here.


## Commentaires

**4e4c52** (2026-12-28T21:55:22Z)

Review Claude OK sur `ad78bf926ccc5e365d52b9f7cda0349137fdf9f7`
