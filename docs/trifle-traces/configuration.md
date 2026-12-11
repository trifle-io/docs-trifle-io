---
title: Configuration
description: Learn how to configure Trifle::Traces for your Ruby application.
nav_order: 2
---

# Configuration

You can set a global configuration or build a configuration object for a specific tracer.

## Global configuration

```ruby
Trifle::Traces.configure do |config|
  config.index_driver = Trifle::Traces::Driver::Index::Mongo.new(
    Mongoid.client(:default), collection_name: 'trifle_traces'
  )
  config.data_driver = Trifle::Traces::Driver::Data::S3.new(
    client: s3_client, buckets: %w[traces-a traces-b], gzip: true
  )

  config.context = ->(tracer) { { tenant_id: tracer.meta&.first } }
  config.retention = ->(tracer) { tracer.key.start_with?('commodity/') ? 3 : 180 }
  config.bump_every = 10
  config.error_mode = :log

  config.on(:wrapup) do |tracer|
    # side effects like metrics; persistence is handled by drivers
  end
end
```

### Available settings

- `index_driver` — where trace metadata lives; answers `find`/`search` (default: `Trifle::Traces::Driver::Index::Null`, which persists nothing). See [Drivers](/trifle-traces/drivers).
- `data_driver` — where the trace payload lives (default: `Trifle::Traces::Driver::Data::Null`).
- `context` — extra index fields extracted from the tracer, stored on the trace record. A hash, or anything responding to `call(tracer)` (default: `{}`).
- `retention` — retention in days. An integer, or anything responding to `call(tracer)` for per-trace resolution (default: `7`).
- `default_mode` — write mode for tracers that don't specify one, `:live` or `:deferred` (default: `:live`). See [Drivers](/trifle-traces/drivers#write-modes).
- `payload_size_limit` — messages larger than this many bytes are offloaded to artifacts and replaced inline with a `type: :media` entry (default: `102400`).
- `error_mode` controls how trace recording failures affect application execution. See [Recording errors](#recording-errors).
- `error_handler` receives `(error, tracer, phase)` when persistence fails and `error_mode` is `nil`.
- `tracer_class` — class used by middleware to instantiate tracers (default: `Trifle::Traces::Tracer::Hash`).
- `serializer_class` — how block return values are serialized (default: `Trifle::Traces::Serializer::Inspect`).
- `bump_every` — seconds between flushes while tracing (default: `15`).
- `on(:liftoff|:bump|:wrapup)` — register [callbacks](/trifle-traces/callbacks) for side effects.
- `stats_config` — an optional `Trifle::Stats::Configuration` for automatic activity metrics (default: `nil`, disabled). Traces does not implicitly use the global Stats configuration.

## Recording errors

Set `config.error_mode` globally or on a per-tracer configuration.

| Value | Behavior |
| --- | --- |
| `nil` (default) | Uses the existing persistence `error_handler`. By default liftoff and wrapup failures raise, while bump failures warn and retry on the next flush. |
| `:suppress` | Continues application execution silently. |
| `:log` | Writes the operation and exception to stderr and continues application execution. |
| `:raise` | Raises tracing exceptions, including bump failures. |

An explicit mode takes precedence over `error_handler`. It covers trace startup,
capture, callbacks, persistence, artifact cleanup, and activity tracking.
Exceptions from code inside a `trace` block and from explicit read APIs
propagate as usual.

With `:suppress` or `:log`, a failed dispatcher startup or initial write disables
recording for that tracer. Failed bumps retain pending entries for the next
flush. A failed final write ends the trace and keeps local artifact sources.
Callbacks run after successful persistence, and a failed callback in either
mode leaves the remaining callbacks eligible to run.

## Activity metrics

Install and require `trifle-stats`, configure it normally, and pass its configuration to Traces. The SDK writes one activity sample at successful wrapup for live and deferred traces, independently of user callbacks.

This example reuses the existing Mongo Stats client and time buckets with a dedicated collection:

```ruby
require 'trifle/stats'

defaults = Trifle::Stats.default
trace_stats = Trifle::Stats::Configuration.new
trace_stats.driver = Trifle::Stats::Driver::Mongo.new(
  defaults.driver.client,
  collection_name: 'trifle_traces_stats',
  system_tracking: true
)
trace_stats.granularities = defaults.granularities
trace_stats.time_zone = defaults.time_zone
trace_stats.beginning_of_week = defaults.beginning_of_week
trace_stats.buffer_enabled = false

Trifle::Traces.configure do |config|
  config.stats_config = trace_stats
end
```

Traces uses the complete trace key as the Stats key and the finalized in-memory record, without querying the index. The payload contains `count`, `states.<state>`, `entries.count`, `duration.count`/`sum`/`square`, and the same duration samples under `duration.states.<state>`. Duration is measured in milliseconds. Trifle App aggregates parent paths when reading activity, so Traces does not write duplicate parent metrics.

Tracking happens after final persistence and artifact cleanup, before user wrapup callbacks. Ignored traces and failed final writes emit no metrics. Successful retries emit once. Stats failures follow `error_mode` and produce a warning by default. Tracking also works without persistence drivers, retaining entries for user callbacks. Setting `stats_config = nil` disables it, even when global Stats is configured.

The supplied Stats configuration owns its driver, granularities, timezone, week start, and buffering. Provision the [Mongo Stats driver's indexes](/trifle-stats-rb/drivers/mongo) once before starting workers. In Trifle App, connect the dedicated Stats collection with full joined identifiers and matching time settings. System tracking supplies its activity key catalog. Trace retention does not expire Stats metrics.

## Per-tracer configuration

If you want isolated behavior, pass a configuration object directly to a tracer.

```ruby
config = Trifle::Traces::Configuration.new
config.index_driver = Trifle::Traces::Driver::Index::Memory.new
config.data_driver = Trifle::Traces::Driver::Data::Memory.new

tracer = Trifle::Traces::Tracer::Hash.new(
  key: 'jobs/invoice_charge',
  config: config
)
```

## Serializer choice

See [Serializers](/trifle-traces/serializers) for built-in options and custom serializers.
