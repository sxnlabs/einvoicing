# chore(deps-dev): bump json from 2.21.1 to 2.21.2

Pull request #17

- Auteur : dependabot
- État : MERGED
- Créée : 2026-08-10T04:48:57Z
- Mise à jour : 2026-08-11T04:03:06Z
- Fermée : 2026-08-11T04:02:58Z
- Fusionnée : 2026-08-11T04:02:58Z
- Fusionnée par : 4e4c52
- Branche : `dependabot/bundler/json-2.21.2` vers `master`
- Commit de fusion : `f1b3dafec8597a0ceaec00d9102bfeccdf7a2b0a`
- Checks : SUCCESS
- Labels : dependencies, ruby
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/17

## Description

Bumps [json](https://github.com/ruby/json) from 2.21.1 to 2.21.2.
<details>
<summary>Release notes</summary>
<p><em>Sourced from <a href="https://github.com/ruby/json/releases">json's releases</a>.</em></p>
<blockquote>
<h2>v2.21.2</h2>
<h2>What's Changed</h2>
<ul>
<li>Fix a use-after-free bug in <code>JSON::ResumableParser</code>. [GHSA-9hj4-r449-hfvc].</li>
</ul>
<p><strong>Full Changelog</strong>: <a href="https://github.com/ruby/json/compare/v2.21.1...v2.21.2">https://github.com/ruby/json/compare/v2.21.1...v2.21.2</a></p>
</blockquote>
</details>
<details>
<summary>Changelog</summary>
<p><em>Sourced from <a href="https://github.com/ruby/json/blob/master/CHANGES.md">json's changelog</a>.</em></p>
<blockquote>
<h3>2026-07-31 (2.21.2)</h3>
<ul>
<li>Fix a use-after-free bug in <code>JSON::ResumableParser</code>. [GHSA-9hj4-r449-hfvc][CVE-2026-71847].</li>
</ul>
</blockquote>
</details>
<details>
<summary>Commits</summary>
<ul>
<li><a href="https://github.com/ruby/json/commit/5a32e4367ca5976f62af12887a09685b7109b054"><code>5a32e43</code></a> Release 2.21.2</li>
<li><a href="https://github.com/ruby/json/commit/2c332bfe2bfb0e754da07e2a0310ef106bf46482"><code>2c332bf</code></a> Also don't compute ResumableParser cursor position for warning</li>
<li><a href="https://github.com/ruby/json/commit/5499aa54a46a8e399e2568e6569b504f0f0e2a41"><code>5499aa5</code></a> Improve max_nesting documentation</li>
<li><a href="https://github.com/ruby/json/commit/499d9bcf22e6a9183f7b765446a458a57ca127ae"><code>499d9bc</code></a> Fix the parser benchmark bytes report</li>
<li><a href="https://github.com/ruby/json/commit/f5fc2454fdf518a3ef7a024ed0d946587f94bd00"><code>f5fc245</code></a> Pass '-mno-outline' to the compiler (if supported) to prevent function outlin...</li>
<li>See full diff in <a href="https://github.com/ruby/json/compare/v2.21.1...v2.21.2">compare view</a></li>
</ul>
</details>
<br />


[![Dependabot compatibility score](https://dependabot-badges.githubapp.com/badges/compatibility_score?dependency-name=json&package-manager=bundler&previous-version=2.21.1&new-version=2.21.2)](https://docs.github.com/en/github/managing-security-vulnerabilities/about-dependabot-security-updates#about-compatibility-scores)

Dependabot will resolve any conflicts with this PR as long as you don't alter it yourself. You can also trigger a rebase manually by commenting `@dependabot rebase`.

[//]: # (dependabot-automerge-start)
[//]: # (dependabot-automerge-end)

---

<details>
<summary>Dependabot commands and options</summary>
<br />

You can trigger Dependabot actions by commenting on this PR:
- `@dependabot rebase` will rebase this PR
- `@dependabot recreate` will recreate this PR, overwriting any edits that have been made to it
- `@dependabot show <dependency name> ignore conditions` will show all of the ignore conditions of the specified dependency
- `@dependabot ignore this major version` will close this PR and stop Dependabot creating any more for this major version (unless you reopen the PR or upgrade to it yourself)
- `@dependabot ignore this minor version` will close this PR and stop Dependabot creating any more for this minor version (unless you reopen the PR or upgrade to it yourself)
- `@dependabot ignore this dependency` will close this PR and stop Dependabot creating any more for this dependency (unless you reopen the PR or upgrade to it yourself)
You can disable automated security fix PRs for this repo from the [Security Alerts page](https://github.com/sxnlabs/einvoicing/network/alerts).

</details>
