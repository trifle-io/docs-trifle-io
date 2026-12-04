---
title: Oban
description: Trace Oban job execution with Telemetry.
nav_order: 3
---

# Oban

Add the handler before Oban in the supervision tree:

```elixir
children = [
  {Trifle.Traces.Oban, []},
  {Oban, Application.fetch_env!(:my_app, Oban)}
]
```

All jobs are traced by default. The key is `jobs/<worker-module>`. Arguments are
stored directly in `meta`, matching Ruby Sidekiq/Rails: an array for positional
arguments or a map for named arguments. Oban's `job.args` map is persisted as-is,
without an `args` wrapper or automatic redaction.

Job ID, queue, worker and attempt are stored separately in `context`. Values from
the configured context map or callback are merged with these defaults and take
precedence on matching keys. Use `meta: fn job -> ... end` to transform arguments
before persistence when needed.

```elixir
{Trifle.Traces.Oban,
 selector: fn job -> job.queue in ["billing", "imports"] end,
 key: fn job -> "jobs/#{job.queue}/#{job.worker}" end,
 mode: fn job -> if job.queue == "imports", do: :deferred, else: :live end}
```

`mode` accepts a fixed value or `fn job -> mode end`. It is resolved when
execution starts, so current handler configuration also applies to jobs queued
before the configuration changed. A missing or nil result falls back to
`config.default_mode`; an explicit value overrides that default.

For high-volume workers, choose the mode in the normal handler configuration:

```elixir
{Trifle.Traces.Oban,
 mode: fn job ->
   if job.worker == "MyApp.CalculateWorker", do: :deferred, else: nil
 end}
```

Deferred jobs skip liftoff and bump callbacks and storage writes, regardless of
`bump_every`. Wrapup writes one payload part and one index record, then runs the
wrapup callbacks. Those callbacks can read finalized metadata through
`Trifle.Traces.Tracer.trace_record(tracer)` without querying the index. See
[Modes and callbacks](/trifle-traces-ex/configuration#modes-and-callbacks).

Stop events wrap up successfully. Exception events record the reason and mark
the trace failed without changing Oban's retry or discard behavior.

## Using worker names in Stats paths (unreleased)

Keep the original trace key and worker module name. When embedding a worker name inside a Stats value path, build it from literal segments:

```elixir
path = Trifle.Stats.Path.join(["jobs", job.worker, "count"])
Trifle.Stats.track("background", DateTime.utc_now(), %{path => 1})
```

A worker named `Trifle.Monitors.Jobs.DispatchRunner` becomes one literal field, selected as `jobs.Trifle\\.Monitors\\.Jobs\\.DispatchRunner.count` in an Elixir double-quoted string (one backslash per escaped dot in path text). This is Stats callback/application instrumentation, not an additional built-in Oban metric emitter. See [Value paths](/trifle-stats-ex/guides/paths).

## Trifle App's own job metrics

Trifle App already installs the handler for its own background jobs. Its enable flag,
PostgreSQL/MongoDB indexing, configurable Stats buckets and timezone, and File/S3
payload options are documented under
[Internal observability configuration](/trifle-app/deployment/configuration#internal-observability).
These deployment settings are separate from the options for adding the library
handler to your own application.

The app passes its internal Stats configuration to Traces using `stats_config`. The SDK writes a separate Stats metric per worker: `jobs/Trifle.Monitors.Jobs.DispatchRunner`, with values `count`, `states.<state>`, `entries.count`, and duration count/sum/square samples. Metric keys are opaque, so worker dots do not need escaping there. The Stats key and trace key are identical.

The [Traces page](/trifle-app/guides/traces) aggregates full-path activity at read time. Selecting `jobs` includes all `jobs/...` keys without writing duplicate parent metrics. Your application can enable the same tracking by passing its own [Stats configuration](/trifle-traces-ex/configuration#activity-metrics); it is disabled by default.

The source name identifies these metrics as internal; neither the metric key nor the trace key adds an extra namespace prefix. Existing data stays under the old keys, and saved dashboard/monitor selections must be updated to read new writes.
