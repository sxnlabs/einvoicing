# Keep the Factur-X identification with hexapdf 1.13

Pull request #38

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-12-28T21:08:44Z
- Mise à jour : 2026-12-28T21:27:56Z
- Fermée : 2026-12-28T21:27:40Z
- Fusionnée : 2026-12-28T21:27:40Z
- Fusionnée par : 4e4c52
- Branche : `fix/facturx-xmp-hexapdf-1-13` vers `master`
- Commit de fusion : `896eea1f4ed8969fa9b7d069b8fae514a251034b`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/38
- Réactions : 👍 4e4c52, chatgpt-codex-connector

## Description

## The defect

With hexapdf 1.13, `FacturX.embed` and `to_facturx` return a PDF that no longer declares PDF/A-3b or Factur-X (`pdfaid:*`, `fx:*` and the extension schema are gone). No error is raised, and `factur-x.xml` is still attached.

- `/AF` and `/AFRelationship` are PDF 2.0 keys, so hexapdf raises the document to 2.0 when it validates it during `write`.
- Since 1.13, hexapdf regenerates the XMP of every PDF 2.0, even with `write_metadata_stream(false)`. It replaces the packet we just wrote.

## The fix

- The version is set to 1.7, as PDF/A-3 requires, in a `:before_write` listener, the use hexapdf documents for it. It runs before hexapdf's own metadata listener, so our XMP is kept. This replaces the patch of the `%PDF-2.0` header after writing. The hexapdf requirement stays `~> 1.0`.
- Title, author, subject, keywords, creator and creation date stated only in the source XMP (what hexapdf 1.13 writes for a PDF 2.0) were lost. They are now copied to the information dictionary, whose own entries win. Bare ampersands, which hexapdf writes ("Dupont & Fils"), are handled. A creation date without a time or an offset is left out rather than completed. An XMP that cannot be read never prevents embedding.
- The written PDF is read back through hexapdf. `embed` raises `Errors::FacturXIdentificationMissing` if `pdfaid:part` or `fx:ConformanceLevel` is missing, because the fix depends on listener order and a loss would be silent. This costs about 1 ms per invoice.
- Embedding into a PDF that already is a Factur-X replaces every earlier `factur-x.xml`, in the attachments and in `/AF`. Published versions wrote an unsorted attachment tree, sometimes with two invoices, so the tree is rebuilt sorted. All other attachments and associated files are kept, two of the same name included.
- A source catalog that declares version 2.0 no longer keeps it.

The development lock moves to hexapdf 1.13.0, so CI covers this. Ruby 4.1 joins the CI matrix, which also needs Bundler 4.0.24 (4.0.3 crashes on 4.1) and nokogiri 1.20.0 (1.19.8 has no 4.1 binary) in the lock.

## Verified

- New specs read the written PDF back, for hexapdf and Prawn sources, through `embed` and `to_facturx`. On hexapdf 1.13.0, the identification specs fail without the first commit, and each later behaviour has a spec that fails without its change.
- Full suite (433 examples) and RuboCop pass on hexapdf 1.12.1 and 1.13.0 (Ruby 4.1). The suite also passes with the new lock on Ruby 3.3, 4.0 and 4.1.
- veraPDF, profile 3b, on the sample invoice: fails with 1.13.0 before the fix, passes after it with 1.12.1 and 1.13.0. It also passes on a second embedding, including into a file the previous code had embedded twice.

Invoices already produced with hexapdf 1.13 have to be generated again.


## Commentaires

**4e4c52** (2026-12-28T21:10:17Z)

@codex review

**chatgpt-codex-connector** (2026-12-28T21:10:31Z)

<!-- codex-pull-request-review-summary -->
<!-- codex-review-state:v1 {"code_review":{"commit_sha":"44b21e289f2a5468496ca11d2ad8e04a968a4b21","has_any_findings":false,"has_unresolved_findings":false,"status":"completed"},"security_review":{"commit_sha":null,"has_any_findings":null,"has_unresolved_findings":null,"status":null}} -->

<details>
<summary><strong>Codex Review Summary</strong>: ✅ Completed</summary>

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-12-28T21:27:55.889691Z">2026-12-28T21:27:55.889691Z</relative-time> | `44b21e2` | Manual request |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>

</details>

**chatgpt-codex-connector** (2026-12-28T21:11:47Z)

<!-- codex-review-receipt:v1 -->

Codex Review: Didn't find any major issues. You're on a roll.

**Reviewed commit:** `8c8085ccc6`

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.


</details>

**4e4c52** (2026-12-28T21:20:30Z)

@codex review

**chatgpt-codex-connector** (2026-12-28T21:21:51Z)

<!-- codex-review-receipt:v1 -->

Codex Review: Didn't find any major issues. You're on a roll.

**Reviewed commit:** `5a3137d157`

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.


</details>

**4e4c52** (2026-12-28T21:26:20Z)

@codex review

**4e4c52** (2026-12-28T21:27:37Z)

Review Claude OK sur `44b21e289f2a5468496ca11d2ad8e04a968a4b21`

**chatgpt-codex-connector** (2026-12-28T21:27:55Z)

<!-- codex-review-receipt:v1 -->

Codex Review: Didn't find any major issues. More of your lovely PRs please.

**Reviewed commit:** `44b21e289f`

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.


</details>
