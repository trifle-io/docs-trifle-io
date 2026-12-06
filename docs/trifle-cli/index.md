---
title: Trifle CLI
description: Command line interface for Trifle App and local metrics drivers.
nav_order: 2
svg: m6.75 7.5 3 2.25-3 2.25m4.5 0h3m-9 8.25h13.5A2.25 2.25 0 0 0 21 18V6a2.25 2.25 0 0 0-2.25-2.25H5.25A2.25 2.25 0 0 0 3 6v12a2.25 2.25 0 0 0 2.25 2.25Z
---

# Trifle CLI

The Trifle CLI lets you query and push metrics over the Trifle App API or local drivers (`sqlite`, `postgres`, `mysql`, `redis`, `mongo`). Use the Trifle App API to search traces, read entries, and download attachments. The CLI also ships an MCP server mode for AI agents. Trifle App uses reusable organization tokens, and each source-bound request selects one source through `X-Trifle-Source-Id`.

For agent bootstrap flows, use:

- `trifle auth ...` for signup/login bootstrap
- `trifle source ...` for source creation/setup
- `trifle token ...` for organization token management

## Quick links

- [Installation](/trifle-cli/installation)
- [Configuration](/trifle-cli/configuration)
- [Getting Started](/trifle-cli/getting-started)
- [Usage](/trifle-cli/usage)
- [Traces commands](/trifle-cli/usage#traces)
- [MCP server](/trifle-cli/mcp)
- [`trifle-api` skill for coding agents](/trifle-skills#choose-a-skill)
- [Changelog](/trifle-cli/changelog)

## Example

```sh
trifle metrics get \
  --token <ORG_TOKEN> \
  --source-id <SOURCE_ID> \
  --key event::signup \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```
