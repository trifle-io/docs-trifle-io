---
title: Changelog
description: Trifle.Traces Elixir release history.
nav_order: 100
---

# Changelog

### **2.0.0-rc.1** — *Unreleased*

- Initial Elixir implementation of Trifle.Traces.
- Optional `stats_config` enables native activity Stats at successful wrapup, independently of callbacks, with the same count/state/entry/duration payload as Ruby and Trifle App. Disabled by default.
- Supervised tracers with process-local convenience and explicit Task propagation.
- Nested results, state, tags, artifacts, callbacks, and error-safe wrapup.
- Live and deferred persistence through Postgres, Mongo, S3, File, Memory, and Null drivers.
- Deferred traces run only wrapup callbacks, matching Ruby even with
  `bump_every: 0`.
- `Tracer.trace_record/1` exposes in-memory metadata from an active PID or
  callback/final snapshot without reading the index.
- Missing or nil modes use the configuration default; Oban mode selection runs
  at execution time and applies to already queued jobs.
- Uploaded artifact source files are removed after successful wrapup; failed
  writes retain files for retry and `cleanup: false` preserves reusable sources.
- Shared Ruby/Elixir PostgreSQL JSONB schema with Ecto Repo reuse, indexed
  search, deterministic pagination, and scheduled retention cleanup.
- Ruby-compatible records, payloads, search cursors, counters, and retention.
- Phoenix, Plug, and Oban integrations.
