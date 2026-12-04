---
title: Callbacks
description: Learn how to hook into the tracer lifecycle.
nav_order: 7
---

# Callbacks

Callbacks are notification hooks into the tracer lifecycle. Persistence is handled by [drivers](/trifle-traces/drivers) — use callbacks for side effects: emitting metrics, notifications, logging.

Each callback receives the tracer. Return values are ignored.

## Liftoff

Executed for live traces when a tracer is initialized, after the drivers created the trace entry. Deferred traces skip this callback.

## Bump

Executed every `bump_every` seconds for live traces, after the drivers flushed a payload part. Useful for live progress side effects. Deferred traces skip this callback, even when the bump interval elapses.

## Wrapup

Executed for both live and deferred traces when you call `tracer.wrapup`, after the drivers finalized the trace. This is the only lifecycle callback executed in deferred mode.

## Example: emit metrics on wrapup

```ruby
Trifle::Traces.configure do |config|
  config.on(:wrapup) do |tracer|
    next if tracer.ignore

    tracer.keys.each do |key|
      Trifle::Stats.track(
        key: "traces::#{key}",
        at: Time.now,
        values: { count: 1, state: { tracer.state => 1 } }
      )
    end
  end
end
```

`tracer.keys` splits the tracer key into cumulative prefixes (`jobs/invoice_charge` → `["jobs", "jobs/invoice_charge"]`), which pairs nicely with `Trifle::Stats` key hierarchies.

## What callbacks see

Inside callbacks you can access `tracer.key`, `tracer.meta`, `tracer.tags`, `tracer.state`, `tracer.reference`, `tracer.ignore` and `tracer.mode`.

With persistence configured, `tracer.trace_record` gives you the dispatcher's in-memory record without querying the index. Wrapup callbacks can use the finalized `duration` (milliseconds), `length`, `counters`, `tags`, and `bucket_name` directly. Treat this record as read-only.

```ruby
config.on(:wrapup) do |tracer|
  next if tracer.ignore

  record = tracer.trace_record
  Trifle::Stats.track(
    key: 'traces', at: Time.now,
    values: { count: 1, duration: record.duration, lines: record.length }
  )
end
```

:::callout note "Trace data is drained by drivers"
When drivers are configured, the dispatcher drains `tracer.data` into payload parts as the trace runs — callbacks should not rely on it. Read the persisted payload back with `Trifle::Traces.payload(record)` instead. Without configured drivers, `tracer.data` keeps accumulating and is yours to use.
:::

## Activity metrics for Trifle App

Pass a Stats configuration as `config.stats_config` to enable the SDK's built-in activity tracking. It runs after final persistence for live and deferred traces without installing or replacing callbacks. See [Activity metrics](/trifle-traces/configuration#activity-metrics) for configuration, the metric payload, and dedicated Mongo collection setup. The callback examples above are for custom metrics.

## Custom persistence

If the built-in drivers don't fit your storage, implement a custom driver rather than persisting in callbacks — you get the lifecycle handling, write modes, and error handling for free. See [Drivers](/trifle-traces/drivers#writing-your-own-driver).

## Literal job names in Stats paths (unreleased)

When recording metrics from a trace callback, keep the original class name and construct the Stats value path from literal segments:

```ruby
path = Trifle::Stats::Path.join(['internal', 'traces', 'jobs', 'MyApp::Jobs::SendEmail', 'count'])
Trifle::Stats.track(key: 'background', at: Time.now, values: { path => 1 })
```

The helper also handles names containing dots, backslashes, or stars from other languages. It applies to custom metric value paths; built-in activity tracking uses the complete trace key as an opaque Stats key. See [Value paths](/trifle-stats-rb/guides/paths).
