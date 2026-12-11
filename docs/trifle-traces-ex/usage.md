---
title: Usage
description: Trace messages, results, state, tags, and artifacts.
nav_order: 4
---

# Usage

## Lines and nested results

```elixir
Trifle.Traces.trace("Starting")
Trifle.Traces.trace("Validation", head: true)
Trifle.Traces.trace("Gateway timeout", state: :warning)

response =
  Trifle.Traces.trace("POST /payments", fn ->
    Gateway.create_payment(payload)
  end)
```

A function trace records an opening line, closing line, and serialized result.
Nested calls increase the `level` for the calling process. It returns the
original result unchanged.

## Trace state

```elixir
Trifle.Traces.warn()
Trifle.Traces.fail()
Trifle.Traces.success()
Trifle.Traces.ignore()
```

A running trace becomes successful automatically at wrapup. Ignored live
traces delete already-written data; ignored deferred traces never write.

## Tags and artifacts

```elixir
Trifle.Traces.tag("invoice:42")
Trifle.Traces.artifact("response.json", "/tmp/gateway-response.json")
```

Tags are searchable metadata. Artifacts retain the explicit public name even
when it differs from the source filename.

With automated persistence, source files are deleted after successful `wrapup`,
once the final payload and index writes finish, before wrapup callbacks. Live
uploads retain their sources until then, and failed uploads or final writes keep
the files for retry. To retain a source file, use:

```elixir
Trifle.Traces.artifact("report.csv", "/var/reports/report.csv", cleanup: false)
```

Any `cleanup: false` attachment preserves the path even if attached again.
Callback-only setups, the Null data driver, and direct driver `write_artifact`
calls leave source files under your control. Ignored live traces clean
already-uploaded sources; ignored deferred traces retain their sources.
Cleanup failures produce a warning by default and follow the configured
[`error_mode`](/trifle-traces-ex/configuration#recording-errors). Jobs terminated
before wrapup may leave files behind; there is no background sweep.

Messages over `payload_size_limit` are automatically stored as text artifacts
and replaced inline by a `:media` entry with the original byte size. Serialization,
gzip, and message offload use memory and do not create local temporary files.

## Manual lifecycle

```elixir
{:ok, tracer} = Trifle.Traces.start_tracer("services/sync")

Trifle.Traces.trace("Started", tracer: tracer)
Trifle.Traces.tag("store:42", tracer: tracer)

snapshot = Trifle.Traces.wrapup(tracer: tracer)
```

`wrapup` returns the final immutable snapshot and terminates the supervised
tracer process.

## In-memory trace metadata

With persistence configured, read the dispatcher's metadata from an active
tracer without querying the index:

```elixir
record = Trifle.Traces.Tracer.trace_record(tracer)
```

The record reflects the last persistence operation. Deferred traces finalize
their metadata at wrapup. The final snapshot and callback snapshots retain the
record, so it remains available after the tracer process stops:

```elixir
snapshot = Trifle.Traces.wrapup(tracer: tracer)
record = Trifle.Traces.Tracer.trace_record(snapshot)
# Also available as snapshot.trace_record
```

After successful wrapup, `duration` is in milliseconds, `length` counts persisted
entries, and `parts`, `counters`, `tags`, and `bucket_name` match the stored
record. Callback-only setups retain entries in `snapshot.data` instead.
