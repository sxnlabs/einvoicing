# Update nokogiri and simplecov (security)

Pull request #34

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-12-24T08:51:53Z
- Mise à jour : 2026-12-24T09:44:53Z
- Fermée : 2026-12-24T09:36:21Z
- Fusionnée : 2026-12-24T09:36:21Z
- Fusionnée par : 4e4c52
- Branche : `fix/security-20261224` vers `master`
- Commit de fusion : `ec18dc598073ca0d3a8ca159fad7283088976411`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/34
- Réactions : 👍 chatgpt-codex-connector, 4e4c52

## Description

## Versions

| Dependency | Before | After | Advisories |
|---|---|---|---|
| nokogiri | 1.19.7 | 1.19.8 | **high**: [GHSA-6hw9-9f4r-6qjx](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-6hw9-9f4r-6qjx), [GHSA-gqcm-cgjr-rj43](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-gqcm-cgjr-rj43), [GHSA-m2m9-x8hc-cr69](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-m2m9-x8hc-cr69)<br>**medium**: [GHSA-4cjw-xhmw-pm2f](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-4cjw-xhmw-pm2f), [GHSA-p98m-jr45-vvc9](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-p98m-jr45-vvc9), [GHSA-7mfj-jx5x-7pqx](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-7mfj-jx5x-7pqx), [GHSA-97cj-rgxw-wmf7](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-97cj-rgxw-wmf7), [GHSA-v6f4-g4fj-6x42](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-v6f4-g4fj-6x42)<br>**low**: [GHSA-gw2g-wgxw-q563](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-gw2g-wgxw-q563), [GHSA-h5xq-r7vj-m9v6](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-h5xq-r7vj-m9v6), [GHSA-rp3g-fp4f-x4xm](https://github.com/sparklemotion/nokogiri/security/advisories/GHSA-rp3g-fp4f-x4xm) |
| simplecov | 0.22.0 | 1.3.3 | **low**: [GHSA-v34c-wjr3-v6v9](https://github.com/simplecov-ruby/simplecov/security/advisories/GHSA-v34c-wjr3-v6v9) |

Both are development dependencies: nothing changes for users of the gem, and no release is needed.

simplecov 0.22 to 1.3 is a major update, kept in the second commit so it can be dropped alone:

- It requires Ruby 3.3 or later, which this gem already requires.
- docile, simplecov-html and simplecov_json_formatter leave the lockfile, since simplecov now includes its formatters.
- `add_filter` becomes `skip` in `spec/spec_helper.rb`: same behaviour, without the deprecation warning.
- Coverage is the same before and after: 963 of 1057 lines, 267 of 342 branches. The threshold still fails the run when it is not met (checked by raising it to 99).

## Checks run locally on the head commit

- `bundle exec rspec`: 361 examples, 0 failures, 7 pending (they need the Saxon JAR, absent locally)
- `bundle exec rubocop`: no offenses
- `bundle exec bundle-audit check --update`: no vulnerabilities found
- `script/check_lock_ruby.rb`: every locked gem installs on Ruby 3.3
- Not run locally: the suite on Ruby 3.3 and the isolated-bundle job (left to CI)


## Commentaires

**4e4c52** (2026-12-24T09:24:44Z)

@codex review

**chatgpt-codex-connector** (2026-12-24T09:25:00Z)

<!-- codex-pull-request-review-summary -->
<!-- codex-review-state:v1 {"code_review":{"commit_sha":"2d411f073647087561872a7708214b46254bbdac","has_any_findings":false,"has_unresolved_findings":false,"status":"completed"},"security_review":{"commit_sha":null,"has_any_findings":null,"has_unresolved_findings":null,"status":null}} -->

<details>
<summary><strong>Codex Review Summary</strong>: ✅ Completed</summary>

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-12-24T09:26:02.830453Z">2026-12-24T09:26:02.830453Z</relative-time> | `2d411f0` | Manual request |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>

</details>

**chatgpt-codex-connector** (2026-12-24T09:26:01Z)

<!-- codex-review-receipt:v1 -->

Codex Review: Didn't find any major issues. Bravo.

**Reviewed commit:** `2d411f0736`

<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review".

If Codex has suggestions, it will comment; otherwise it will react with 👍.


</details>

**4e4c52** (2026-12-24T09:36:18Z)

Review Claude OK sur `2d411f073647087561872a7708214b46254bbdac`
