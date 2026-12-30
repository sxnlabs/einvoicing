# chore(deps-dev): bump mcp from 0.8.0 to 0.9.2

Pull request #3

- Auteur : dependabot
- État : MERGED
- Créée : 2026-03-27T20:36:41Z
- Mise à jour : 2026-07-26T08:08:23Z
- Fermée : 2026-07-26T08:07:30Z
- Fusionnée : 2026-07-26T08:07:30Z
- Fusionnée par : 4e4c52
- Branche : `dependabot/bundler/mcp-0.9.2` vers `master`
- Commit de fusion : `7fd066ccc3fbfe54c26fc81aa4dfb6973a784fdb`
- Checks : aucun
- Labels : dependencies, ruby
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/3

## Description

Bumps [mcp](https://github.com/modelcontextprotocol/ruby-sdk) from 0.8.0 to 0.9.2.
<details>
<summary>Release notes</summary>
<p><em>Sourced from <a href="https://github.com/modelcontextprotocol/ruby-sdk/releases">mcp's releases</a>.</em></p>
<blockquote>
<h2>v0.9.2</h2>
<h3>Fixed</h3>
<ul>
<li>Use accessor method in <code>server_context_with_meta</code> instead of ivar (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/273">#273</a>)</li>
<li>Reject duplicate SSE connections with 409 to prevent stream hijacking</li>
</ul>
<h2>v0.9.1</h2>
<h3>Added</h3>
<ul>
<li>Allow <code>Client#call_tool</code> to accept a tool name (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/266">#266</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Return 404 for invalid session ID in <code>handle_delete</code> (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/261">#261</a>)</li>
</ul>
<h2>v0.9.0</h2>
<h3>Added</h3>
<ul>
<li><code>MCP::Client::Stdio</code> transport (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/262">#262</a>)</li>
<li>Progress notifications per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/254">#254</a>)</li>
<li>Automatic <code>_meta</code> parameter extraction support (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/172">#172</a>)</li>
<li>CORS and Accept wildcard support for browser-based MCP clients (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/253">#253</a>)</li>
</ul>
<h3>Changed</h3>
<ul>
<li>Use <code>autoload</code> to defer loading of unused subsystems (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/255">#255</a>)</li>
<li>Reduce release package size (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/239">#239</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Return 404 for invalid session ID in <code>handle_regular_request</code> (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/257">#257</a>)</li>
<li>Use mutex-protected <code>session_exists?</code> in <code>handle_regular_request</code> (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/258">#258</a>)</li>
</ul>
</blockquote>
</details>
<details>
<summary>Changelog</summary>
<p><em>Sourced from <a href="https://github.com/modelcontextprotocol/ruby-sdk/blob/main/CHANGELOG.md">mcp's changelog</a>.</em></p>
<blockquote>
<h2>[0.9.2] - 2026-03-27</h2>
<h3>Fixed</h3>
<ul>
<li>Use accessor method in <code>server_context_with_meta</code> instead of ivar (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/273">#273</a>)</li>
<li>Reject duplicate SSE connections with 409 to prevent stream hijacking</li>
</ul>
<h2>[0.9.1] - 2026-03-23</h2>
<h3>Added</h3>
<ul>
<li>Allow <code>Client#call_tool</code> to accept a tool name (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/266">#266</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Return 404 for invalid session ID in <code>handle_delete</code> (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/261">#261</a>)</li>
</ul>
<h2>[0.9.0] - 2026-03-20</h2>
<h3>Added</h3>
<ul>
<li><code>MCP::Client::Stdio</code> transport (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/262">#262</a>)</li>
<li>Progress notifications per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/254">#254</a>)</li>
<li>Automatic <code>_meta</code> parameter extraction support (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/172">#172</a>)</li>
<li>CORS and Accept wildcard support for browser-based MCP clients (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/253">#253</a>)</li>
</ul>
<h3>Changed</h3>
<ul>
<li>Use <code>autoload</code> to defer loading of unused subsystems (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/255">#255</a>)</li>
<li>Reduce release package size (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/239">#239</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Return 404 for invalid session ID in <code>handle_regular_request</code> (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/257">#257</a>)</li>
<li>Use mutex-protected <code>session_exists?</code> in <code>handle_regular_request</code> (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/258">#258</a>)</li>
</ul>
</blockquote>
</details>
<details>
<summary>Commits</summary>
<ul>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/3fc7bcd2683d2200d42f79ab46752dc65f896db1"><code>3fc7bcd</code></a> Merge pull request <a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/272">#272</a> from koic/release_0_9_2</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/8fbc2b46313479cdbf5afbb44045583f94e813e3"><code>8fbc2b4</code></a> Release 0.9.2</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/6b092797c90183099b88f86ada44b27dea340d6f"><code>6b09279</code></a> Merge pull request <a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/273">#273</a> from koic/use_accessor_in_server_context_with_meta</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/a2575b24e5f48943f4f0b66b6632b917fe803116"><code>a2575b2</code></a> Use accessor method in <code>server_context_with_meta</code> instead of ivar</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/e189d7852a80d63c00bd488fe5f58420673aaa87"><code>e189d78</code></a> Merge commit from fork</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/db40143402d65b4fb6923cec42d2d72cb89b3874"><code>db40143</code></a> Reject duplicate SSE connections with 409 to prevent stream hijacking</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/3b1fc72fb50dfe3685e5d5387820b86d25f60e94"><code>3b1fc72</code></a> Merge pull request <a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/267">#267</a> from koic/release_0_9_1</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/f29259c0b1f540c56acd977ed17f938c3388b641"><code>f29259c</code></a> Release 0.9.1</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/ccddd87e96f66ddd00884fda906a08634303fa05"><code>ccddd87</code></a> Merge pull request <a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/266">#266</a> from koic/allow_client_call_tool_to_accept_a_tool_name</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/73070f1fd7e8e69658c5f13e10212d537ffc3799"><code>73070f1</code></a> Allow <code>Client#call_tool</code> to accept a tool name</li>
<li>Additional commits viewable in <a href="https://github.com/modelcontextprotocol/ruby-sdk/compare/v0.8.0...v0.9.2">compare view</a></li>
</ul>
</details>
<br />


[![Dependabot compatibility score](https://dependabot-badges.githubapp.com/badges/compatibility_score?dependency-name=mcp&package-manager=bundler&previous-version=0.8.0&new-version=0.9.2)](https://docs.github.com/en/github/managing-security-vulnerabilities/about-dependabot-security-updates#about-compatibility-scores)

You can trigger a rebase of this PR by commenting `@dependabot rebase`.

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

> **Note**
> Automatic rebases have been disabled on this pull request as it has been open for over 30 days.
