# chore(deps-dev): bump mcp from 0.9.2 to 0.23.0

Pull request #12

- Auteur : dependabot
- État : MERGED
- Créée : 2026-07-31T11:01:30Z
- Mise à jour : 2026-08-01T07:39:42Z
- Fermée : 2026-08-01T07:39:34Z
- Fusionnée : 2026-08-01T07:39:34Z
- Fusionnée par : 4e4c52
- Branche : `dependabot/bundler/mcp-0.23.0` vers `master`
- Commit de fusion : `91792960eade4c895d662d369aa36c3c4f63c7b8`
- Checks : FAILURE
- Labels : dependencies, ruby
- URL d'origine : https://github.com/sxnlabs/einvoicing/pull/12

## Description

Bumps [mcp](https://github.com/modelcontextprotocol/ruby-sdk) from 0.9.2 to 0.23.0.
<details>
<summary>Release notes</summary>
<p><em>Sourced from <a href="https://github.com/modelcontextprotocol/ruby-sdk/releases">mcp's releases</a>.</em></p>
<blockquote>
<h2>v0.23.0</h2>
<h3>Added</h3>
<ul>
<li>Add a session-ownership hook to <code>StreamableHTTPTransport</code></li>
</ul>
<h3>Changed</h3>
<ul>
<li>Require calling <code>MCP::Client#connect</code> before sending requests on stdio transport (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/427">#427</a>)</li>
</ul>
<h3>Deprecated</h3>
<ul>
<li>Annotate Roots, Sampling, and Logging APIs as deprecated per SEP-2577 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/429">#429</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Fix an incorrect <code>result: null</code> response to an id-bearing notification message (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/435">#435</a>)</li>
<li>Validate <code>Host</code> and <code>Origin</code> headers to prevent DNS rebinding per MCP 2025-11-25</li>
<li>Bound stateful session retention to prevent an initialize-flood DoS</li>
<li>Bound stdio frame reads with <code>max_line_bytes</code></li>
<li>Bound request body and frame reads to prevent memory-exhaustion DoS</li>
</ul>
<h2>v0.22.0</h2>
<h3>Added</h3>
<ul>
<li>Add <code>audience</code> role validation for <code>MCP::Annotations</code> per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/422">#422</a>)</li>
<li>Send SEP-2243 <code>Mcp-Method</code> and <code>Mcp-Name</code> headers per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/423">#423</a>)</li>
<li>Support client-side <code>notifications/cancelled</code> per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/425">#425</a>)</li>
</ul>
<h3>Changed</h3>
<ul>
<li>Conform Tool Schemas to JSON Schema 2020-12 per SEP-2106 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/417">#417</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Fix a <code>SyntaxError</code> on Ruby 2.7.0 caused by arguments forwarding syntax (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/419">#419</a>)</li>
</ul>
<h2>v0.21.0</h2>
<h3>Added</h3>
<ul>
<li>Support capability extensions per SEP-2133 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/405">#405</a>)</li>
<li>Add range validation for <code>MCP::Annotations#priority</code> per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/410">#410</a>)</li>
<li>Isolate stateless requests in ephemeral sessions per SEP-2567 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/415">#415</a>)</li>
</ul>
<h3>Changed</h3>
<ul>
<li>Set OIDC <code>application_type</code> on Dynamic Client Registration per SEP-837 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/408">#408</a>)</li>
<li>Fall back to legacy 2025-03-26 OAuth discovery for servers without PRM (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/414">#414</a>)</li>
</ul>
<h2>v0.20.0</h2>
<h3>Added</h3>
<!-- raw HTML omitted -->
</blockquote>
<p>... (truncated)</p>
</details>
<details>
<summary>Changelog</summary>
<p><em>Sourced from <a href="https://github.com/modelcontextprotocol/ruby-sdk/blob/main/CHANGELOG.md">mcp's changelog</a>.</em></p>
<blockquote>
<h2>[0.23.0] - 2026-07-07</h2>
<h3>Added</h3>
<ul>
<li>Add a session-ownership hook to <code>StreamableHTTPTransport</code></li>
</ul>
<h3>Changed</h3>
<ul>
<li>Require calling <code>MCP::Client#connect</code> before sending requests on stdio transport (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/427">#427</a>)</li>
</ul>
<h3>Deprecated</h3>
<ul>
<li>Annotate Roots, Sampling, and Logging APIs as deprecated per SEP-2577 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/429">#429</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Fix an incorrect <code>result: null</code> response to an id-bearing notification message (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/435">#435</a>)</li>
<li>Validate <code>Host</code> and <code>Origin</code> headers to prevent DNS rebinding per MCP 2025-11-25</li>
<li>Bound stateful session retention to prevent an initialize-flood DoS</li>
<li>Bound stdio frame reads with <code>max_line_bytes</code></li>
<li>Bound request body and frame reads to prevent memory-exhaustion DoS</li>
</ul>
<h2>[0.22.0] - 2026-06-27</h2>
<h3>Added</h3>
<ul>
<li>Add <code>audience</code> role validation for <code>MCP::Annotations</code> per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/422">#422</a>)</li>
<li>Send SEP-2243 <code>Mcp-Method</code> and <code>Mcp-Name</code> headers per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/423">#423</a>)</li>
<li>Support client-side <code>notifications/cancelled</code> per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/425">#425</a>)</li>
</ul>
<h3>Changed</h3>
<ul>
<li>Conform Tool Schemas to JSON Schema 2020-12 per SEP-2106 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/417">#417</a>)</li>
</ul>
<h3>Fixed</h3>
<ul>
<li>Fix a <code>SyntaxError</code> on Ruby 2.7.0 caused by arguments forwarding syntax (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/419">#419</a>)</li>
</ul>
<h2>[0.21.0] - 2026-06-20</h2>
<h3>Added</h3>
<ul>
<li>Support capability extensions per SEP-2133 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/405">#405</a>)</li>
<li>Add range validation for <code>MCP::Annotations#priority</code> per MCP specification (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/410">#410</a>)</li>
<li>Isolate stateless requests in ephemeral sessions per SEP-2567 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/415">#415</a>)</li>
</ul>
<h3>Changed</h3>
<ul>
<li>Set OIDC <code>application_type</code> on Dynamic Client Registration per SEP-837 (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/408">#408</a>)</li>
<li>Fall back to legacy 2025-03-26 OAuth discovery for servers without PRM (<a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/414">#414</a>)</li>
</ul>
<!-- raw HTML omitted -->
</blockquote>
<p>... (truncated)</p>
</details>
<details>
<summary>Commits</summary>
<ul>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/95feef2dcfba25d92a8963d14b7a3b279122f36f"><code>95feef2</code></a> Merge pull request <a href="https://redirect.github.com/modelcontextprotocol/ruby-sdk/issues/442">#442</a> from koic/release_0_23_0</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/494f43d3a79a34c3e99f4293a75d5885376406d1"><code>494f43d</code></a> Release 0.23.0</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/6cb78eaad80b79c292cbd852273a178d5afb5c2f"><code>6cb78ea</code></a> Merge commit from fork</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/772e0cb1f9db69312006926eee59a7287ad50166"><code>772e0cb</code></a> Bound Request Body and Frame Reads to Prevent Memory-Exhaustion DoS</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/0ede5fc14654db59e2f8ed23d2b1285e3c849287"><code>0ede5fc</code></a> Merge commit from fork</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/35466605319a34e4c7808712ae9bb1ca1afb2356"><code>3546660</code></a> Add a Session-Ownership Hook to StreamableHTTPTransport</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/4b400be6ed0327dcec1f4563fb661edf3c585e30"><code>4b400be</code></a> Merge commit from fork</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/dfdd4efc244639dbc9b817a376087725dbea7e18"><code>dfdd4ef</code></a> Merge upstream modelcontextprotocol/ruby-sdk main</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/cfccb7ca25684366f7ba53f97f11724c12a02d7f"><code>cfccb7c</code></a> Merge commit from fork</li>
<li><a href="https://github.com/modelcontextprotocol/ruby-sdk/commit/c8930758ad74071358367679ff172a6910e10168"><code>c893075</code></a> Merge commit from fork</li>
<li>Additional commits viewable in <a href="https://github.com/modelcontextprotocol/ruby-sdk/compare/v0.9.2...v0.23.0">compare view</a></li>
</ul>
</details>
<br />


[![Dependabot compatibility score](https://dependabot-badges.githubapp.com/badges/compatibility_score?dependency-name=mcp&package-manager=bundler&previous-version=0.9.2&new-version=0.23.0)](https://docs.github.com/en/github/managing-security-vulnerabilities/about-dependabot-security-updates#about-compatibility-scores)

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
