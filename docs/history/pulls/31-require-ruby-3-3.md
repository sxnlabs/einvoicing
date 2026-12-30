# Require Ruby 3.3

Pull request #31

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-11-22T16:28:29Z
- Mise à jour : 2026-11-22T19:44:22Z
- Fermée : 2026-11-22T19:44:20Z
- Fusionnée : 2026-11-22T19:44:20Z
- Fusionnée par : 4e4c52
- Branche : `chore/ruby-floor-3.3` vers `master`
- Commit de fusion : `c7a736db1d4adf9684a574b52905f264fb946ab5`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/31
- Réactions : 👍 chatgpt-codex-connector

## Description

Raises the minimum Ruby from 3.2 to 3.3, which unblocks prism 2.1 (held at 1.9.0 in #30 because it requires Ruby >= 3.3).

Ruby 3.2 reached its end of life in March 2026. Applications still on 3.2 keep working with 0.9.x; the CHANGELOG notes the change under Unreleased, so the next release should be a minor (0.10.0).

**Changes**
- `required_ruby_version >= 3.3`, RuboCop `TargetRubyVersion: 3.3`
- CI matrices (tests, isolated load) move from 3.2/4.0 to 3.3/4.0
- README, AGENTS.md and spec comments updated
- prism 1.9.0 → 2.1.0

**Checks on Ruby 4.0.10**
- rspec: 338 examples, 0 failures
- rubocop: no offenses with the 3.3 target
- `script/check_lock_ruby.rb`: every locked gem installs on Ruby 3.3
- `script/check_isolated_load.rb`: loads from the built package with only its declared dependencies

The `Invoice#with` override is kept: besides the 3.2 workaround its comment describes, it also resets the memoised tax breakdown.

🤖 Generated with [Claude Code](https://claude.com/claude-code)


## Commentaires

**chatgpt-codex-connector** (2026-11-22T16:28:48Z)

<!-- codex-pull-request-review-summary -->
<!-- codex-review-state:v1 {"code_review":{"commit_sha":"44be733bbb88a64e49938f64cf14d9d660e376a6","has_any_findings":false,"has_unresolved_findings":false,"status":"completed"},"security_review":{"commit_sha":null,"has_any_findings":null,"has_unresolved_findings":null,"status":null}} -->

<details>
<summary><strong>Codex Review Summary</strong>: ✅ Completed</summary>

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-11-22T16:29:51.278466Z">2026-11-22T16:29:51.278466Z</relative-time> | `44be733` | PR opened |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>

</details>
