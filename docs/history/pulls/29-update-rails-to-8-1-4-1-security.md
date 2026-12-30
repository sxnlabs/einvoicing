# Update Rails to 8.1.4.1 (security)

Pull request #29

- Auteur : 4e4c52
- État : MERGED
- Créée : 2026-11-04T20:48:28Z
- Mise à jour : 2026-11-04T20:56:00Z
- Fermée : 2026-11-04T20:55:57Z
- Fusionnée : 2026-11-04T20:55:57Z
- Fusionnée par : 4e4c52
- Branche : `fix/rails-security-8.1.4.1` vers `master`
- Commit de fusion : `174426b4df2b30ce3b7607778d74814d0d9f146b`
- Checks : SUCCESS
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/29
- Réactions : 👍 chatgpt-codex-connector

## Description

<!-- CURSOR_AGENT_PR_BODY_BEGIN -->
Security bump of the development lock to the Rails release of 4 November 2026. This gem does not depend on Rails at runtime: `Gemfile.lock` pins `activesupport` only, through `rubocop-rails`. The gemspec is unchanged. No release.

`ruby rails_cve.rb check` on the lock: FAIL on `activesupport` 8.1.3.1 before, `OK 8.1.4.1` after.

## Advisories (21)

The batch fixes 8.1.4.1 and 8.0.5.2. Only the two Active Support advisories match a gem this lock actually pins. The others apply to Action Pack, Active Storage, Action View, or Action Mailbox, which are not locked here.

### Critical

- GHSA-f3w6-w445-fwh9 — Possible arbitrary file write and read in Active Storage image analysis (`activestorage`, not locked)

### High

- GHSA-8474-xrp6-wh69 — Possible DoS vulnerability in Active Support `safe_constantize` (`activesupport`, locked, fixed by this bump)
- GHSA-wm3x-v3qw-4jh3 — Possible Strong Parameters bypass in `Parameters#each_key` in Action Pack (`actionpack`, not locked)
- GHSA-v924-7rp8-4mxh — Possible arbitrary file read and remote code execution in Active Storage video previews, analysis and image processing (`activestorage`, not locked)
- GHSA-2gff-2mmg-m73p — Possible IP spoofing in Action Dispatch RemoteIp (`actionpack`, not locked)

### Medium

- GHSA-2w9f-fxwj-w2qf — Possible XSS vulnerability in Active Support MessagePack serializer (`activesupport`, locked, fixed by this bump)
- GHSA-2586-8ghr-69fj — Possible restoration of destroyed sessions in Action Dispatch CacheStore
- GHSA-p2pm-g2h6-7j5j — Possible DoS vulnerability in Active Storage filename handling
- GHSA-r9jg-fmfx-2gv6 — Possible cache poisoning in Action Pack content negotiation
- GHSA-rwvh-fw6r-pwvp — Possible DoS vulnerability in Action Controller Live streaming
- GHSA-4v2w-w6g6-f8f8 — Possible DoS vulnerability in Active Storage proxy mode via storage errors during streaming
- GHSA-v6rj-xm57-3p59 — Possible XSS vulnerability in Action View highlight helper
- GHSA-x6mj-8jx9-qhqv — Possible sensitive session information leak in Active Storage proxy mode
- GHSA-hfr4-8rjc-97m2 — Possible circumvention of file size limits in Active Storage direct uploads to Google Cloud Storage
- GHSA-2p2f-4rq4-gjwc — Possible XSS vulnerability in Action View text helpers
- GHSA-rq8q-p985-fjq7 — Possible XSS vulnerability in Action View `strip_tags`
- GHSA-68p9-83h6-5wpj — Possible XSS vulnerability in Action View tag helpers
- GHSA-3w93-6hmw-whh4 — Unsigned Content-Type in Active Storage GCS direct uploads with `cache_control`

### Low

- GHSA-gmj8-hvj3-49mw — Missing SameSite attribute on session cookies from Action Pack session stores
- GHSA-5957-c7qm-m469 — Possible signature replay in Action Mailbox Mailgun ingress
- GHSA-3f4q-8x5m-76v8 — Possible local file disclosure in Active Storage video previews and analysis

## Gems

Rails, `bundle update activesupport --patch --conservative`:

- activesupport 8.1.3.1 -> 8.1.4.1

Other gems, `bundle update --all`. No downgrade, no removal.

- addressable 2.9.0 -> 2.9.2
- hexapdf 1.10.0 -> 1.11.2
- io-console 0.9.2 -> 0.9.5
- json 2.21.2 -> 3.1.0
- nokogiri 1.19.4 -> 1.19.7
- parser 3.3.12.0 -> 3.3.13.0
- pry 0.16.0 -> 0.16.1
- rack 3.2.7 -> 3.2.8
- regexp_parser 2.12.0 -> 2.13.1
- rubocop 1.90.0 -> 1.92.2
- rubocop-rails 2.37.0 -> 2.38.0
- unicode-display_width 3.2.0 -> 3.3.0
- unicode-emoji 4.2.0 -> 4.3.0
- uri 1.1.1 -> 1.1.2
- webmock 3.26.4 -> 3.34.0

`bundle outdated` still lists bigdecimal 3.3.1, diff-lcs 1.6.2, parallel 1.28.0, prism 1.9.0 and simplecov 0.22.0. Bundler left them in place: the Gemfile pins `parallel < 2`, the gemspec pins `simplecov ~> 0.22`, and the others sit behind a dependency or the Ruby 3.2 floor. They were not downgraded.

## Gates

`bin/ci` does not exist, so it was not run.

After the Rails commit, on Ruby 3.2.3:

- `bundle exec rspec`: 338 examples, 0 failures, 6 pending (Peppol specs pending because the Saxon JAR is not present)
- `bundle exec rubocop`: 57 files, no offenses

After `bundle update --all`, same commands, same result: 338 examples, 0 failures, 6 pending; RuboCop clean.

`bundle exec bundle-audit check --update`: no vulnerabilities found. No advisory left outside Rails.

`bundle exec ruby script/check_lock_ruby.rb --project .`: OK, every locked gem installs on Ruby 3.2. The Factur-X Mustang job from CI was not run locally.

<!-- CURSOR_AGENT_PR_BODY_END -->

<div><a href="https://cursor.com/agents/bc-c00bee54-2449-52c6-9303-7faefe6e22bd?cursor_ref=pr_footer&cursor_cta=open_in_web"><picture><source media="(prefers-color-scheme: dark)" srcset="https://cursor.com/assets/images/open-in-web-dark.png"><source media="(prefers-color-scheme: light)" srcset="https://cursor.com/assets/images/open-in-web-light.png"><img alt="Open in Web" width="114" height="28" src="https://cursor.com/assets/images/open-in-web-dark.png"></picture></a>&nbsp;<a href="https://cursor.com/background-agent?bcId=bc-c00bee54-2449-52c6-9303-7faefe6e22bd&cursor_ref=pr_footer&cursor_cta=open_in_cursor"><picture><source media="(prefers-color-scheme: dark)" srcset="https://cursor.com/assets/images/open-in-cursor-dark.png"><source media="(prefers-color-scheme: light)" srcset="https://cursor.com/assets/images/open-in-cursor-light.png"><img alt="Open in Cursor" width="131" height="28" src="https://cursor.com/assets/images/open-in-cursor-dark.png"></picture></a>&nbsp;</div>



## Commentaires

**chatgpt-codex-connector** (2026-11-04T20:48:41Z)

<!-- codex-pull-request-review-summary -->
<!-- codex-review-state:v1 {"code_review":{"commit_sha":"f5a9426e5cd736586b13bf83845dabf9870129dc","has_any_findings":false,"has_unresolved_findings":false,"status":"completed"},"security_review":{"commit_sha":null,"has_any_findings":null,"has_unresolved_findings":null,"status":null}} -->

## Codex Review Summary

This comment shows the latest Codex review activity on this pull request.

| Review | Status | Commit | Review trigger |
| --- | --- | --- | --- |
| 📝 **Code Review** | ✅ **Completed** <relative-time datetime="2026-11-04T20:50:24.027694Z">2026-11-04T20:50:24.027694Z</relative-time> | `f5a9426` | PR opened |



<details> <summary>ℹ️ About Codex in GitHub</summary>
<br/>

[Your team has set up Codex to review pull requests in this repo](https://chatgpt.com/codex/cloud/settings/general). Reviews are triggered when you
- Open a pull request for review
- Mark a draft as ready
- Comment "@codex review" or "@codex security review".

Codex reacts with 👀 while any review is running, comments if it has suggestions, and reacts with 👍 once all reviews finish with no findings.

</details>
