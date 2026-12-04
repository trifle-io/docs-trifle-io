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
- Coordinate reader/writer upgrades; historical encoded-looking field names and saved backslash paths are not migrated. See [Value paths](/trifle-stats-go/guides/paths).

### **2.7.0** - *July 30, 2026*
  - Fix: Nocturnal timelines and bucket boundaries remain aligned across daylight saving transitions.
  - Docs: document elapsed and calendar granularities plus Ruby, Elixir, and Go compatibility.

### **2.6.0** - *July 22, 2026*
  - Feat: synchronous, gzip-compressed Trifle Projects API driver for Track and Assert.

### **2.5.0** - *July 14, 2026*
  - Feat: Atomic PG upserts
  - Feat: Beam?Scan status ops
  - Fix: Context propagation
  - Fix: Bulk/Pipelined reads
  - Chore: Process 
  - Chore: Version Major/Minor version parity between languages

### **0.0.0** - *July 5, 2026*

  `triflestats` 0.0.0 was published to the plugin repository for the first time. Most of the drivers and compatibility is there and its been used internally with `trifle-cli`.
#
