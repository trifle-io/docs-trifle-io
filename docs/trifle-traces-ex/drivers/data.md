---
title: File and S3 Data
description: Store payload parts and artifacts locally or in object storage.
nav_order: 3
---

# File and S3 Data

## File

```elixir
driver = Trifle.Traces.Driver.Data.File.new(path: "/var/lib/trifle-traces", gzip: true)
Trifle.Traces.Driver.Data.File.setup!(path: "/var/lib/trifle-traces")
```

Schedule `Trifle.Traces.Driver.Data.File.cleanup!/1` to remove expired trace
directories according to their retention prefix.

## S3-compatible storage

```elixir
driver =
  Trifle.Traces.Driver.Data.S3.new(
    buckets: ["traces-a", "traces-b"],
    prefix: "traces",
    gzip: true,
    client: [region: "us-east-1"]
  )
```

The included adapter uses ExAws. Pass `adapter:` and `client:` to inject
another implementation of `Trifle.Traces.Driver.Data.S3Client`.

Each trace randomly selects a bucket at liftoff and stores its name in
`record.bucket_name`. Reads, subsequent writes, and deletes use that name
directly. You can reorder, add, or remove buckets from the configured list
without redirecting existing traces; the list selects destinations for new
traces. Keep removed buckets accessible until their retained payloads expire.

The data driver contract uses `generate_bucket_name/1`, returning an S3 bucket
name or `nil` for File, Memory, and Null.

Configure retention lifecycle rules once:

```elixir
Trifle.Traces.Driver.Data.S3.setup!(
  buckets: ["traces-a", "traces-b"],
  retentions: [3, 7, 30, 90]
)
```

Both drivers use `retention/key/reference` directories. S3 inserts the
configured prefix after retention. Payload files are named `data_N.json` or
`data_N.json.gz`; artifacts live below `artifacts/`.

Automated persistence deletes uploaded artifact source files after final payload
and index writes succeed at wrapup. Pass `cleanup: false` to `Trifle.Traces.artifact/3`
to retain a source. See [usage](/trifle-traces-ex/usage#tags-and-artifacts) for
retry and ignore behavior. Direct driver `write_artifact` calls retain their
sources. Retention cleanup separately expires stored traces.
