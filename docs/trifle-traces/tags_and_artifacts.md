---
title: Tags and Artifacts
description: Learn how to tag and add attachments to tracer.
nav_order: 10
---

# Tags

Tags are simple strings stored on the tracer. They end up on the trace record, indexed for search.

```ruby
Trifle::Traces.tag("invoice:42")
Trifle::Traces.tag('billing')
```

## Searching by tags

```ruby
Trifle::Traces.search(tags: { any: ['invoice:42', 'invoice:43'] })
```

Use `any` when at least one tag must match, `all` when every tag must match, or
combine them:

```ruby
Trifle::Traces.search(
  tags: {
    any: ['invoice:42', 'invoice:43'],
    all: ['billing', 'failed']
  }
)
```

This means `(invoice:42 OR invoice:43) AND billing AND failed`. Empty groups
are ignored. Search accepts only the structured hash; `tags: 'invoice:42'` and
`tags: ['invoice:42']` are not supported.

# Artifacts

Artifacts are files attached to a trace. Each call adds a line with `type: :media` and queues the file for upload — the [data driver](/trifle-traces/drivers) stores it next to the trace payload on the next flush.

```ruby
file = '/tmp/screenshot.png'
Trifle::Traces.artifact(File.basename(file), file)
```

## Local file cleanup

With automated persistence, artifact source files are deleted after successful
`wrapup`, once the final payload and index writes finish, before wrapup callbacks.
In `:live` mode, earlier uploads keep their local sources until then. Failed
uploads or final writes retain the files for retry.

Pass `cleanup: false` for a file that should remain on disk, including files
needed by wrapup callbacks:

```ruby
Trifle::Traces.artifact('report.csv', '/var/reports/report.csv', cleanup: false)
```

If the same path is attached more than once, any `cleanup: false` attachment
preserves it. Callback-only setups, the Null data driver, and direct driver
`write_artifact` calls leave source files under your control. Ignored live traces
clean already-uploaded sources at wrapup; ignored deferred traces keep their
sources because nothing was uploaded.

Cleanup failures produce a warning by default and follow the configured
[`error_mode`](/trifle-traces/configuration#recording-errors). Jobs
terminated before wrapup may leave source files behind; there is no background
sweep. Payload serialization, gzip, and oversized-message offload use memory
and do not create local temporary files.

## Reading artifacts back

```ruby
record = Trifle::Traces.find(reference)
Trifle::Traces.read_artifact(record, 'screenshot.png')
```

## Oversized messages

Trace messages larger than `config.payload_size_limit` (default 100KB) are automatically offloaded as artifacts and replaced inline with a `type: :media` entry carrying the artifact name and original `size`. This keeps payload parts small while preserving the full output.
