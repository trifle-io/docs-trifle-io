---
title: Changelog
description: Releases and changes in a chronological order.
nav_order: 100
---

# Changelog

## Unreleased — escaped value paths

- Add explicit `\.` and `\*` escapes and literal-backslash support across writers, readers, formatters, and expression paths.
- Use a shared percent-encoded field-name representation across storage drivers, with literal decoded output.
- Preserve opaque metric identifiers in automatic system key tracking.
- Correct SQLite/Postgres native JSON path quoting and bind MySQL JSON paths as query parameters.
- Coordinate reader/writer upgrades; historical encoded-looking field names and saved backslash paths are not migrated. See [Value paths](/trifle-stats-ex/guides/paths).

### **2.7.0** - *July 30, 2026*
  - Fix: Nocturnal timelines and bucket boundaries remain aligned across daylight saving transitions.
  - Docs: document elapsed and calendar granularities plus Ruby, Elixir, and Go compatibility.

### **2.6.0** - *July 22, 2026*
  - Feat: synchronous, gzip-compressed Trifle Projects API driver for Track and Assert.

### **2.5.0** - *July 14, 2026*
  - Fix: Ruby-compatible per-field set
  - Fix: Count-aware system tracking
  - Fix: Parameterized SQL
  - Fix: Bulk/Pipeline Reads
  - Fix: SSL Dependency
  - Chore: ExDoc
  - Chore: Version Major/Minor version parity between languages

### **2.0.0** - *March 2, 2026*

  `Trifle.Stats` 1.0.0 was published to the plugin repository in 2023. Since then, no additional versions have been released there up until now.

  Development has continued actively in the GitHub repository. The project reached feature parity with its Ruby counterpart in late 2025 and has continued to track its capabilities. It is actively used in the Trifle App and remains production-tested.

`Trifle.Stats` hasn't been released to plugin repository. That doesn't mean it hasnt been maintained or updated. It reached feature parity with its Ruby cousin sometime in late 2025 and from there it kept matching its features. It's been actively used in Trifle App.

### **1.1.0** - *November 14, 2023*
  - Feat: Update mongodb driver version.

### **1.0.0** - *August 19, 2023*
  - Feature: Initial version matching core functionality of `Trifle.Stats` elixir version.
  - Feature: Mongo driver
  - Feature: Track, Assert and Values methods and operations.
  - Feature: Same Nocturnal and Packer logic as in ruby implemenbtation
