# CII : ne plus émettre de BuyerReference vide

Pull request #16

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-06T07:13:10Z
- Mise à jour : 2026-08-06T07:24:54Z
- Fermée : 2026-08-06T07:24:52Z
- Fusionnée : 2026-08-06T07:24:52Z
- Fusionnée par : 4e4c52
- Branche : `fix/cii-buyer-reference` vers `master`
- Commit de fusion : `f6fc400d9265b12dc82c4c4c7c70c9b5c8468f56`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/16

## Description

Sans `payment_reference`, le CII écrivait `<ram:BuyerReference></ram:BuyerReference>` tandis que l'UBL retombait sur le numéro de facture. La même facture produisait donc deux documents différents selon le format.

Un BT-10 vide est le pire des deux choix : Chorus Pro exige le champ, et un élément optionnel vide est la première chose que remonte un contrôle d'hygiène XML. C'est notre propre validateur en ligne qui l'a signalé, sur une facture de test fabriquée pour un tout autre sujet.

Le CII retombe désormais sur le numéro de facture, comme l'UBL. Un spec épingle les deux formats sur la même valeur pour qu'ils ne redivergent pas.

## Vérification

`bundle exec rspec` → 314 examples, 0 failures (3 nouveaux specs). `bundle exec rubocop` → no offenses.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Commentaires

**chatgpt-codex-connector** (2026-08-06T07:13:14Z)

You have reached your Codex usage limits for code reviews. You can see your limits in the [Codex usage dashboard](https://chatgpt.com/codex/cloud/settings/usage).
