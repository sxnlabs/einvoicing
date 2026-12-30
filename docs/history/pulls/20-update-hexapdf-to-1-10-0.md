# Update hexapdf to 1.10.0

Pull request #20

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-08-24T07:55:18Z
- Mise à jour : 2026-10-25T19:44:58Z
- Fermée : 2026-08-24T08:03:54Z
- Fusionnée : 2026-08-24T08:03:54Z
- Fusionnée par : 4e4c52
- Branche : `claude/bump-hexapdf-1.10.0` vers `master`
- Commit de fusion : `1c9525e55005b72afd192c923e7fd00cc6716c6e`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/20
- Réactions : 👍 chatgpt-codex-connector

## Description

Bumps `hexapdf` from 1.6.0 to 1.10.0.

The gemspec constraint (`~> 1.0`) already allowed 1.10.0, so only `Gemfile.lock` changes. Transitive updates from the same resolve: `openssl` 4.0.1 → 4.0.2 and `strscan` 3.1.7 → 3.1.8.

## Compatibility

The only breaking change upstream between 1.6.0 and 1.10.0 is `HexaPDF::Document#unwrap` no longer unwrapping streams (1.7.0). It is not used here — `lib/einvoicing/formats/facturx.rb` only relies on `Document.new`, `#add`, `#set_filter`, `#stream=`, `#catalog` and `#write`.

## Verification

- Factur-X generated end to end under 1.10.0, then re-parsed: `/AF` entry, `EmbeddedFiles` name tree, byte-identical embedded XML, `Params` `Size`/`CheckSum`, XMP declaring PDF/A-3B plus the Factur-X extension schema, `GTS_PDFA1` OutputIntent, `%PDF-1.7` header, page content preserved.
- `qpdf --check` — no syntax or stream encoding errors.
- `scripts/generate_sample.rb` validated with Mustang CLI 2.22.0 (the validator used in CI) — `PDF:valid XML:valid`, summary `status="valid"`. Only the German XRechnung notices CI already ignores remain.
- `bundle exec rspec` — 317 examples, 0 failures (4 pending, pre-existing: Saxon JAR unavailable locally).
- `bundle exec rubocop` — 53 files, no offenses.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01Krp3RESHUUE3mkxaxx6eey
