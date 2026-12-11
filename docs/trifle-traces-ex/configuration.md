---
title: Configuration
description: Configure Trifle.Traces globally or for one tracer.
nav_order: 2
---

# Configuration

Configure defaults at application startup:

```elixir
Trifle.Traces.configure(
  index_driver: Trifle.Traces.Driver.Index.Memory.new(),
  data_driver: Trifle.Traces.Driver.Data.Memory.new(),
  bump_every: 15,
  default_mode: :live,
  error_mode: :log,
  payload_size_limit: 100 * 1024,
  context: %{},
  retention: 7
)
```

Or build an isolated configuration and pass it to one tracer:

```elixir
config = Trifle.Traces.Configuration.new(
  index_driver: index_driver,
  data_driver: data_driver,
  default_mode: :deferred
)

{:ok, tracer} = Trifle.Traces.start_tracer("jobs/import", config: config)
```

## Options

- `index_driver` stores searchable trace metadata. The default Null driver does
  not persist.
- `data_driver` stores payload parts and artifacts. The default Null driver
  does not persist.
- `serializer` serializes traced function results. The default is Inspect.
- `bump_every` is the minimum number of seconds between live flushes. Default:
  `15`.
- `default_mode` is `:live` or `:deferred`. Default: `:live`.
- `payload_size_limit` offloads larger messages into artifacts. Default: 100KB.
- `context` is a map or `fn tracer -> map end` stored on the index record.
- `retention` is a positive number of days or `fn tracer -> days end`. Default:
  `7`.
- `error_mode` controls how trace recording failures affect application execution. See [Recording errors](#recording-errors).
- `error_handler` receives `(error, tracer, phase)` when persistence fails and `error_mode` is `nil`.
- `on_liftoff`, `on_bump`, and `on_wrapup` accept one-argument callbacks.
- `stats_config` accepts a `Trifle.Stats.Configuration` for automatic activity tracking. Default: `nil`, disabled; the global Stats configuration is not used implicitly.

Callbacks are notification hooks and their return values are ignored.
Persistence completes before the callback runs.

## Recording errors

Pass `error_mode` to `Trifle.Traces.configure/1` or
`Trifle.Traces.Configuration.new/1`.

| Value | Behavior |
| --- | --- |
| `nil` (default) | Uses the existing persistence `error_handler`. By default liftoff and wrapup failures surface, while bump failures warn and retry on the next flush. |
| `:suppress` | Continues application execution silently. |
| `:log` | Reports the operation and exception through `Logger.warning/1` and continues application execution. |
| `:raise` | Surfaces tracing exceptions, including bump failures. Direct tracer calls that return error tuples keep that interface. |

An explicit mode takes precedence over `error_handler`. It covers trace startup,
capture, callbacks, persistence, artifact cleanup, and activity tracking.
Exceptions from code inside a traced function and from explicit read APIs
propagate as usual.

With `:suppress` or `:log`, a failed dispatcher startup or initial write returns
a tracer PID with recording disabled. Failed bumps retain pending entries for
the next flush. A failed final write stops the tracer and keeps local artifact
sources. Callbacks run after successful persistence, and a failed callback in
either mode leaves the remaining callbacks eligible to run.

Phoenix and Oban report strict failures at the telemetry handler boundary so
subsequent requests and jobs can still be traced.

## Activity metrics

Add the optional Stats dependency to your application, configure Stats normally, and pass its configuration to Traces:

```elixir
{:trifle_stats, "~> 2.0"}
```

```elixir
stats_config = Trifle.Stats.Configuration.configure(
  Trifle.Stats.Driver.Mongo.new(:mongo, "trifle_traces_stats"),
  time_zone: "Etc/UTC",
  track_granularities: ["10m", "1h", "1d"],
  buffer_enabled: false
)

Trifle.Traces.configure(
  index_driver: index_driver,
  data_driver: data_driver,
  stats_config: stats_config
)
```

Here `:mongo` is your application's existing Mongo connection. Provision the Stats collection and its indexes before starting workers. The supplied configuration owns the driver, granularities, timezone, week start, and buffering; Traces does not change them.

The SDK tracks once after final persistence and artifact cleanup, before user wrapup callbacks, for both live and deferred traces. It uses the complete trace key as the Stats key and the finalized in-memory record without another index query. Values are `count`, `states.<state>`, `entries.count`, `duration.count`/`sum`/`square`, and the same duration samples under `duration.states.<state>`. Duration is measured in milliseconds. This matches Ruby and Trifle App's activity format.

Ignored traces and failed final writes emit no metrics. Successful retries emit once. Stats failures follow `error_mode` and produce a warning by default. Tracking also works without persistence drivers, retaining entries for user callbacks. Leave `stats_config` unset or pass `nil` to disable tracking.

For Trifle App activity browsing, enable system tracking in your Stats driver and connect the dedicated collection with matching time settings and identifier mode. Parent paths are aggregated when reading activity; the SDK does not write duplicate parent samples. Trace retention does not expire Stats metrics.

## Modes and callbacks

Set `default_mode: :deferred` globally, or pass `mode: :deferred` to
`start_tracer/2` or `with_tracer/3` for one execution. An explicit mode overrides
the configuration default; a missing or nil mode uses `default_mode`.

Live traces run liftoff, bump, and wrapup callbacks. Deferred traces skip
liftoff and bump callbacks and persistence, even with `bump_every: 0`. They
write one payload part and one index record at wrapup, then run wrapup
callbacks. This also applies to callback-only configurations.

With persistence configured, the callback snapshot exposes the dispatcher's
in-memory record as `tracer.trace_record`, or through
`Trifle.Traces.Tracer.trace_record(tracer)`. After successful wrapup, its
`duration` (milliseconds), `length`, `parts`, `counters`, `tags`, and
`bucket_name` match the final persisted metadata without another index query:

```elixir
on_wrapup: fn tracer ->
  unless tracer.ignore do
    record = Trifle.Traces.Tracer.trace_record(tracer)
    Metrics.trace_finished(record.key, record.duration, record.length)
  end
end
```

The snapshot and its record are immutable. Drivers drain `tracer.data` into
payload parts, so callbacks should use record metadata for metrics or
`Trifle.Traces.payload(record)` to read stored entries. Without persistence,
accumulated entries remain in `tracer.data`.

## Production storage

For a production application that already uses Ecto and PostgreSQL, reuse its
Repo as the index queryable:

```elixir
Trifle.Traces.configure(
  index_driver: Trifle.Traces.Driver.Index.Postgres.new(MyApp.Repo)
)
```

See [Postgres Index](/trifle-traces-ex/drivers/postgres) for one-time schema
setup and retention cleanup.

```elixir
Trifle.Traces.configure(
  context: fn tracer ->
    meta = tracer.meta || %{}
    %{tenant_id: meta[:tenant_id] || meta["tenant_id"]}
  end,
  retention: fn tracer -> if String.starts_with?(tracer.key, "audit/"), do: 90, else: 7 end,
  on_wrapup: fn tracer -> Metrics.trace_finished(tracer.key, tracer.state) end
)
```
