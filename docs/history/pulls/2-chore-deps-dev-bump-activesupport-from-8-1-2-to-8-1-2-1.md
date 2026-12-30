# chore(deps-dev): bump activesupport from 8.1.2 to 8.1.2.1

Pull request #2

- Auteur : dependabot
- État : MERGED
- Créée : 2026-03-23T21:05:20Z
- Mise à jour : 2026-07-26T10:57:54Z
- Fermée : 2026-07-26T09:08:54Z
- Fusionnée : 2026-07-26T09:08:54Z
- Fusionnée par : 4e4c52
- Branche : `dependabot/bundler/activesupport-8.1.2.1` vers `master`
- Commit de fusion : `fd41716151d4e8d4ea398949ee8b4d13aa6c65c5`
- Checks : FAILURE
- Labels : dependencies, ruby
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/2

## Description

Bumps [activesupport](https://github.com/rails/rails) from 8.1.2 to 8.1.2.1.
<details>
<summary>Release notes</summary>
<p><em>Sourced from <a href="https://github.com/rails/rails/releases">activesupport's releases</a>.</em></p>
<blockquote>
<h2>8.1.2.1</h2>
<h2>Active Support</h2>
<ul>
<li>
<p>Reject scientific notation in NumberConverter</p>
<p>[CVE-2026-33176]</p>
<p><em>Jean Boussier</em></p>
</li>
<li>
<p>Fix <code>SafeBuffer#%</code> to preserve unsafe status</p>
<p>[CVE-2026-33170]</p>
<p><em>Jean Boussier</em></p>
</li>
<li>
<p>Improve performance of NumberToDelimitedConverter</p>
<p>[CVE-2026-33169]</p>
<p><em>Jean Boussier</em></p>
</li>
</ul>
<h2>Active Model</h2>
<ul>
<li>No changes.</li>
</ul>
<h2>Active Record</h2>
<ul>
<li>No changes.</li>
</ul>
<h2>Action View</h2>
<ul>
<li>
<p>Skip blank attribute names in tag helpers to avoid generating invalid HTML.</p>
<p>[CVE-2026-33168]</p>
<p><em>Mike Dalessio</em></p>
</li>
</ul>
<h2>Action Pack</h2>
<ul>
<li>
<p>Fix possible XSS in DebugExceptions middleware</p>
<p>[CVE-2026-33167]</p>
<p><em>John Hawthorn</em></p>
</li>
</ul>
<!-- raw HTML omitted -->
</blockquote>
<p>... (truncated)</p>
</details>
<details>
<summary>Changelog</summary>
<p><em>Sourced from <a href="https://github.com/rails/rails/blob/v8.1.3/activesupport/CHANGELOG.md">activesupport's changelog</a>.</em></p>
<blockquote>
<h2>Rails 8.1.2.1 (March 23, 2026)</h2>
<ul>
<li>
<p>Reject scientific notation in NumberConverter</p>
<p>[CVE-2026-33176]</p>
<p><em>Jean Boussier</em></p>
</li>
<li>
<p>Fix <code>SafeBuffer#%</code> to preserve unsafe status</p>
<p>[CVE-2026-33170]</p>
<p><em>Jean Boussier</em></p>
</li>
<li>
<p>Improve performance of NumberToDelimitedConverter</p>
<p>[CVE-2026-33169]</p>
<p><em>Jean Boussier</em></p>
</li>
</ul>
</blockquote>
</details>
<details>
<summary>Commits</summary>
<ul>
<li><a href="https://github.com/rails/rails/commit/1db4b89687cc18311fc3f92623136705df24e671"><code>1db4b89</code></a> Preparing for 8.1.2.1 release</li>
<li><a href="https://github.com/rails/rails/commit/1c7d1cf0a1ab4142eb20ef30fe2062aad6f72e21"><code>1c7d1cf</code></a> Update changelog</li>
<li><a href="https://github.com/rails/rails/commit/ec1a0e215efd27a3b3911aae6df978a80f456a49"><code>ec1a0e2</code></a> Improve performance of NumberToDelimitedConverter</li>
<li><a href="https://github.com/rails/rails/commit/50d732af3b7c8aaf63cbcca0becbc00279b215b7"><code>50d732a</code></a> Fix <code>SafeBuffer#%</code> to preserve unsafe status</li>
<li><a href="https://github.com/rails/rails/commit/19dbab51ca086a657bb86458042bc44314916bcb"><code>19dbab5</code></a> NumberConverter: reject scientific notation</li>
<li>See full diff in <a href="https://github.com/rails/rails/compare/v8.1.2...v8.1.2.1">compare view</a></li>
</ul>
</details>
<br />


## Commentaires

**4e4c52** (2026-07-26T09:06:01Z)

@dependabot rebase

Réactions : 👍 dependabot
