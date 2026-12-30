# Update gems for Ruby 4.0.10

Pull request #30

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-11-22T14:46:00Z
- Mise à jour : 2026-11-22T14:50:35Z
- Fermée : 2026-11-22T14:50:33Z
- Fusionnée : 2026-11-22T14:50:32Z
- Fusionnée par : 4e4c52
- Branche : `chore/ruby-4.0.10` vers `master`
- Commit de fusion : `5003affce5ad21edeefcc454134d3b0d631f9093`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/30
- Réactions : 👍 chatgpt-codex-connector

## Description

Refreshes `Gemfile.lock` as part of the Ruby 4.0.10 rollout across SXN Labs projects.

The gem's Ruby contract is unchanged on purpose: `required_ruby_version >= 3.2`, RuboCop `TargetRubyVersion: 3.2`, and the CI matrix already covers 3.2 and 4.0 (`ruby/setup-ruby@v1` resolves 4.0 to the latest patch).

Gems updated (13):
```
connection_pool 3.0.2 -> 3.0.3
hashdiff 1.2.1 -> 1.2.2
minitest 6.0.6 -> 6.1.0
parser 3.3.13.0 -> 3.3.14.0
rack 3.2.8 -> 3.2.9
regexp_parser 2.13.1 -> 2.13.4
rspec-core 3.13.6 -> 3.13.7
rspec-expectations 3.13.5 -> 3.13.6
rspec-mocks 3.13.8 -> 3.13.9
rspec-support 3.13.7 -> 3.13.8
rubocop 1.92.2 -> 1.92.3
rubocop-ast 1.50.0 -> 1.53.0
webmock 3.34.0 -> 3.38.0
```

prism stays at 1.9.0: 2.1.0 requires Ruby >= 3.3 and failed the 3.2 floor check.

Tests on Ruby 4.0.10:
- before `bundle update`: 338 examples, 0 failures, 6 pending
- after `bundle update`: 338 examples, 0 failures, 6 pending
- `rubocop`: no offenses
- `script/check_lock_ruby.rb`: every locked gem installs on Ruby 3.2

🤖 Generated with [Claude Code](https://claude.com/claude-code)


## Commentaires

**chatgpt-codex-connector** (2026-11-22T14:46:14Z)

<!-- codex-pull-request-review-summary -->
<!-- codex-review-state:v1 {"code_review":{"commit_sha":"e26a89ac0eb2417ec2bd694d83602ce6fa314934","has_any_findings":false,"has_unresolved_findings":false,"status":"completed"},"security_review":{"commit_sha":null,"has_any_findings":null,"has_unresolved_findings":null,"status":null}} -->

<details>
<summary><strong>Codex Review Summary</strong>: ✅ Completed</summary>

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-11-22T14:50:03.740400Z">2026-11-22T14:50:03.740400Z</relative-time> | `e26a89a` | New commits |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>

</details>
