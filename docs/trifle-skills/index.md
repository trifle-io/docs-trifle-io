---
title: Trifle Skills
description: Choose and install Trifle agent skills for the App API, CLI, Stats, and Traces.
nav_order: 2.5
svg: M4.26 10.147a60.438 60.438 0 0 0-.491 6.347A48.62 48.62 0 0 1 12 20.904a48.62 48.62 0 0 1 8.232-4.41 60.46 60.46 0 0 0-.491-6.347m-15.482 0a50.636 50.636 0 0 0-2.658-.813A59.906 59.906 0 0 1 12 3.493a59.903 59.903 0 0 1 10.399 5.84c-.896.248-1.783.52-2.658.814m-15.482 0A50.717 50.717 0 0 1 12 13.489a50.702 50.702 0 0 1 7.74-3.342M6.75 15a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm0 0v-3.675A55.378 55.378 0 0 1 12 8.443m-7.007 11.55A5.981 5.981 0 0 0 6.75 15.75v-1.5
---

# Trifle Skills

Install Trifle Skills to give your coding agent examples and guidance for using Trifle. Choose the App API and CLI skill to work with existing data, or a language skill to add metrics and tracing to your code.

## Choose a skill

| Skill | Use it for |
| --- | --- |
| [`trifle-api`][api-skill] | Use the Trifle App HTTP API or CLI to select a source, write or query metrics, read traces and download attachments, or manage App resources. It also covers direct database drivers and MCP. |
| [`trifle-stats`][stats-skill] | Design metric keys and numeric payloads, choose Track or Assert, and align time buckets across writers and readers. |
| [`trifle-stats-ruby`][stats-ruby-skill] | Configure `Trifle::Stats` and write, query, and aggregate metrics in Ruby. |
| [`trifle-stats-elixir`][stats-elixir-skill] | Configure `Trifle.Stats` and work with metric series in Elixir. |
| [`trifle-stats-go`][stats-go-skill] | Configure a driver and use Track, Values, and Series with the Go v2 module. |
| [`trifle-traces`][traces-skill] | Design trace lifecycles, phase markers, error states, tags, and persistence. |
| [`trifle-traces-ruby`][traces-ruby-skill] | Instrument Ruby jobs and requests, including Sidekiq, Rack, and Rails. |
| [`trifle-traces-elixir`][traces-elixir-skill] | Instrument Elixir code with `with_tracer`, share a tracer across Tasks, and integrate with Phoenix, Plug, and Oban. |

Stats and Traces each have a shared concepts skill. The language skills show how to apply those concepts using that runtime's API. The installer includes the shared skill automatically when you select a language.

### Example requests

- “Use `trifle-api` to query hourly signup counts for the last 24 hours from my selected App source.” Use an organization token with read access and the source ID. See the [App API](/trifle-app/api/) and [CLI quick start](/trifle-cli/getting-started).
- “Use `trifle-stats-go` to count completed orders and measure processing duration in milliseconds.”
- “Use `trifle-traces-elixir` to instrument this Oban job and pass the tracer into the Tasks it starts.”

The installer copies guidance files into your agent's configuration. CLI workflows also need the [Trifle executable](/trifle-cli/installation). If your agent connects through MCP, configure [`trifle mcp`](/trifle-cli/mcp) in the client.

## Install

### Install with npx

Use Node.js 18 or later. To choose an agent, installation root, and skills interactively, run the installer.

```sh
npx -y @trifle-io/install
```

Pass a target for a non-interactive install. This example installs all eight skills for Codex.

```sh
npx -y @trifle-io/install install codex
```

Use `--skill` to choose specific skills. The first command installs `trifle-stats-go` and `trifle-stats`. Pass a comma-separated list or repeat `--skill` to select several skills.

```sh
npx -y @trifle-io/install install codex --skill trifle-stats-go
npx -y @trifle-io/install install claude --skill trifle-api,trifle-traces-elixir
```

### Install targets

| Target | Default destination |
| --- | --- |
| `codex` | `$CODEX_HOME/skills/`, with `~/.codex/skills/` as the default |
| `claude` | `.claude/skills/` in the current project |
| `cursor` | `.cursor/rules/` in the current project, as `.mdc` files |
| `windsurf` | `.windsurf/rules/` in the current project, as `.md` files |
| `cline` | `.cline/skills/` in the current project |
| `hermes` | `~/.hermes/skills/` |
| `pi` | `$PI_CODING_AGENT_DIR/skills/`, with `~/.pi/agent/skills/` as the default |
| `pi-project` | `.pi/skills/` in the current project |

Use `--dir` to select a different installation root. For Codex, it substitutes for `$CODEX_HOME` and the installer adds `skills/`. For project targets, it selects the project directory.

```sh
npx -y @trifle-io/install install claude --dir /path/to/project --skill trifle-api
```

Restart Codex after installing so it picks up the new skills. Cursor and Windsurf rules include the linked reference text inline.

### Claude Code marketplace

In a Claude Code session, add the GitHub repository and install the groups you use. The marketplace is registered as `trifle-skills`. Its `trifle-cli` plugin provides `trifle-api`. The Stats and Traces plugins each provide the shared skill and all their language skills.

```sh
/plugin marketplace add trifle-io/skills
/plugin install trifle-cli@trifle-skills
/plugin install trifle-stats@trifle-skills
/plugin install trifle-traces@trifle-skills
```

### Install from a checkout

Run the installer from a checkout of the [skills repository][skills-repo].

```sh
node bin/trifle-skills.js install codex --skill trifle-traces-elixir
node bin/trifle-skills.js install cursor --dir /path/to/project --skill trifle-api
```

For a manual install, copy the entire directory containing the skill's `SKILL.md` into your agent's skills directory. Copy the matching shared concepts directory if you select a language skill. Use the installer to generate Cursor and Windsurf rules with their reference content.

## Upgrade an older installation

- `trifle-api` replaces the standalone `trifle-cli` skill. Existing installer commands using `--skill trifle-cli` select `trifle-api`. After upgrading, remove the old standalone `trifle-cli` directory or rule from the destination if it is still present.
- If you previously installed `trifle-stats` or `trifle-traces`, choose a language skill to get the implementation examples along with the new shared guidance.
- The installer reports conflicts when existing files differ. Review them before adding `--force` to replace the selected files.

[skills-repo]: https://github.com/trifle-io/skills
[api-skill]: https://github.com/trifle-io/skills/blob/main/trifle-cli/skills/trifle-api/SKILL.md
[stats-skill]: https://github.com/trifle-io/skills/blob/main/trifle-stats/skills/trifle-stats/SKILL.md
[stats-ruby-skill]: https://github.com/trifle-io/skills/blob/main/trifle-stats/skills/trifle-stats-ruby/SKILL.md
[stats-elixir-skill]: https://github.com/trifle-io/skills/blob/main/trifle-stats/skills/trifle-stats-elixir/SKILL.md
[stats-go-skill]: https://github.com/trifle-io/skills/blob/main/trifle-stats/skills/trifle-stats-go/SKILL.md
[traces-skill]: https://github.com/trifle-io/skills/blob/main/trifle-traces/skills/trifle-traces/SKILL.md
[traces-ruby-skill]: https://github.com/trifle-io/skills/blob/main/trifle-traces/skills/trifle-traces-ruby/SKILL.md
[traces-elixir-skill]: https://github.com/trifle-io/skills/blob/main/trifle-traces/skills/trifle-traces-elixir/SKILL.md
