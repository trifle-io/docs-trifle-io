---
title: Usage
description: Common CLI workflows for metrics, traces, and transponders.
nav_order: 4
---

# Usage

## Quick start

:::tabs
@tab SaaS
```sh
export TRIFLE_URL="https://app.trifle.io"
export TRIFLE_TOKEN="<ORG_TOKEN>"
export TRIFLE_SOURCE_ID="<SOURCE_ID>"

trifle metrics keys --from 2026-01-24T00:00:00Z --to 2026-01-25T00:00:00Z
```

@tab Self-hosted
```sh
export TRIFLE_URL="https://trifle.example.com"
export TRIFLE_TOKEN="<ORG_TOKEN>"
export TRIFLE_SOURCE_ID="<SOURCE_ID>"

trifle metrics get --key event::signup --from 2026-01-24T00:00:00Z --to 2026-01-25T00:00:00Z --granularity 1h
```

@tab Local (sqlite example)
```sh
trifle metrics setup --driver sqlite --db ./stats.db

trifle metrics push --driver sqlite --db ./stats.db --key event::signup --values '{"count":1}'
trifle metrics get --driver sqlite --db ./stats.db --key event::signup --granularity 1h
```

@tab One-off (flags)
```sh
trifle metrics get \
  --url https://app.trifle.io \
  --token <ORG_TOKEN> \
  --source-id <SOURCE_ID> \
  --key event::signup \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```
:::

## Bootstrap (signup/login + source setup)

Use bootstrap commands to authenticate, create or configure sources, then reuse the same organization token with `--source-id` (or `TRIFLE_SOURCE_ID`) for source-bound metrics, traces, transponders, and MCP operations.

```sh
# 1) Authenticate
trifle auth login \
  --url https://app.trifle.io \
  --email user@example.com \
  --password '<password>'

# 2) Create a project source (or use `source create database`)
trifle source create project --name "Agent Project"

# Optional: create SQLite database source from a local file upload
trifle source create database \
  --display-name "SQLite Upload" \
  --driver sqlite \
  --sqlite-file ./metrics.sqlite

# 3) List available sources and pick a source ID
trifle source list

# 4) Use source-bound commands directly
trifle metrics get \
  --token <ORG_TOKEN> \
  --source-id <PROJECT_ID> \
  --key event::signup \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```

Source-bound API commands need a source ID from `--source-id`, `TRIFLE_SOURCE_ID`, or the selected API profile's `source_id`. The CLI sends it in the `X-Trifle-Source-Id` request header. You can reuse a token across sources it has access to.

`--sqlite-file` uploads a local SQLite file.  
Use `--file-path` only for manual server-side paths. On Trifle Cloud such a path is stored inside your organization's SQLite folder.

:::callout note "Which token can run which command"
- `trifle auth login` (and `signup`) returns a token with the **`manage`** permission. `trifle source` and `trifle token` commands need it.
- Tokens created in **Organization → Tokens**, or with `trifle token` commands, are for data access (`metrics`, `traces`, `transponders`, MCP) and cannot manage sources or tokens unless `manage` was granted.
- A management command run with a data-only token fails with `403` "This token cannot manage the organization". Run `trifle auth login` again.
- Changing your password ends CLI logins; log in again afterwards.
- Read commands need a token with `read` on the source; `metrics push` and transponder changes need `write`.
- `auth login` and `auth signup` are rate limited (10 per minute). On `429`, wait for the number of seconds in the `retry-after` header.
:::

## Common behaviors

For metrics commands:

- If `--from` and `--to` are omitted, the CLI uses the **last 24 hours**.
- `--from` and `--to` must be provided together (RFC3339).
- If `--granularity` is omitted, the CLI uses the source default from `/api/v1/source`.
- Value paths (`--value-path`) must be **single paths** (no wildcards).

## Local drivers

Use `--driver` with one of `sqlite`, `postgres`, `mysql`, `redis`, `mongo` for direct access to metrics storage.

:::tabs
@tab SQLite
```sh
trifle metrics setup --driver sqlite --db ./stats.db
trifle metrics push --driver sqlite --db ./stats.db --key event::signup --values '{"count":1}'
trifle metrics get --driver sqlite --db ./stats.db --key event::signup --granularity 1h
```

@tab Postgres
```sh
trifle metrics setup \
  --driver postgres \
  --host 127.0.0.1 --port 5432 \
  --user postgres --password password \
  --database trifle_stats

trifle metrics push \
  --driver postgres \
  --dsn "postgres://postgres:password@127.0.0.1:5432/trifle_stats?sslmode=disable" \
  --key event::signup --values '{"count":1}'

trifle metrics get \
  --driver postgres \
  --dsn "postgres://postgres:password@127.0.0.1:5432/trifle_stats?sslmode=disable" \
  --key event::signup --granularity 1h
```

@tab MySQL
```sh
trifle metrics setup \
  --driver mysql \
  --host 127.0.0.1 --port 3306 \
  --user root --password password \
  --database trifle_stats

trifle metrics push \
  --driver mysql \
  --dsn "root:password@tcp(127.0.0.1:3306)/trifle_stats?parseTime=true&loc=UTC" \
  --key event::signup --values '{"count":1}'

trifle metrics get \
  --driver mysql \
  --dsn "root:password@tcp(127.0.0.1:3306)/trifle_stats?parseTime=true&loc=UTC" \
  --key event::signup --granularity 1h
```

@tab Redis
```sh
trifle metrics setup --driver redis --host 127.0.0.1 --port 6379 --prefix trifle:metrics
trifle metrics push --driver redis --prefix trifle:metrics --key event::signup --values '{"count":1}'
trifle metrics get --driver redis --prefix trifle:metrics --key event::signup --granularity 1h
```

@tab Mongo
```sh
trifle metrics setup \
  --driver mongo \
  --dsn mongodb://127.0.0.1:27017 \
  --database trifle_stats \
  --collection trifle_stats

trifle metrics push \
  --driver mongo \
  --dsn mongodb://127.0.0.1:27017 \
  --database trifle_stats --collection trifle_stats \
  --key event::signup --values '{"count":1}'

trifle metrics get \
  --driver mongo \
  --dsn mongodb://127.0.0.1:27017 \
  --database trifle_stats --collection trifle_stats \
  --key event::signup --granularity 1h
```
:::

Buffering example:

```sh
trifle metrics push \
  --driver postgres \
  --database trifle_stats \
  --buffer-mode auto \
  --buffer-drivers postgres,mysql \
  --buffer-duration 2s \
  --buffer-size 500 \
  --buffer-aggregate \
  --buffer-async \
  --key event::signup \
  --values '{"count":1}'
```

Supported commands for local drivers:
- `metrics push` (with `--mode track|assert`)
- `metrics get` (with `--skip-blanks`)
- `metrics keys` (reads `__system__key__` when available)
- `metrics aggregate`
- `metrics timeline`
- `metrics category`
- `metrics setup` (`sqlite`/`postgres`/`mysql`/`mongo`; for `redis` this is a no-op)

## Metrics

All examples in this section use the `TRIFLE_URL`, `TRIFLE_TOKEN`, and `TRIFLE_SOURCE_ID` environment variables from the quick start. When using flags instead, pass both `--token` and `--source-id`. Local-driver commands are exempt.

### List keys

Fetch available metric keys from the system series.

:::tabs
@tab API
```sh
trifle metrics keys --from 2026-01-24T00:00:00Z --to 2026-01-25T00:00:00Z
```

@tab Local (sqlite example)
```sh
trifle metrics keys --driver sqlite --db ./stats.db --granularity 1h
```
:::

Output formats:

:::tabs
@tab JSON
```sh
trifle metrics keys --format json
```

```json
{
  "status": "ok",
  "timeframe": {
    "from": "2026-01-24T00:00:00Z",
    "to": "2026-01-25T00:00:00Z",
    "granularity": "1h"
  },
  "paths": [
    { "metric_key": "event::signup", "observations": 42 },
    { "metric_key": "service.latency", "observations": 18 }
  ],
  "total_paths": 2
}
```

@tab Table
```sh
trifle metrics keys --format table
```

```
metric_key      observations
----------      ------------
event::signup   42
service.latency 18
```

@tab CSV
```sh
trifle metrics keys --format csv
```

```
metric_key,observations
event::signup,42
service.latency,18
```
:::

### Fetch series

:::tabs
@tab API
```sh
trifle metrics get \
  --key event::signup \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```

@tab Local (sqlite example)
```sh
trifle metrics get \
  --driver sqlite \
  --db ./stats.db \
  --key event::signup \
  --granularity 1h \
  --skip-blanks
```
:::

Sample output:

```json
{
  "data": {
    "at": ["2026-01-24T00:00:00Z", "2026-01-24T01:00:00Z"],
    "values": [
      { "count": 1, "duration": 0.42 },
      { "count": 3, "duration": 1.09 }
    ]
  }
}
```

### Push a metric

:::tabs
@tab API
```sh
trifle metrics push \
  --key event::signup \
  --at 2026-01-24T12:00:00Z \
  --values '{"count": 1, "duration": 0.42}'
```

@tab Local (sqlite example)
```sh
trifle metrics push \
  --driver sqlite \
  --db ./stats.db \
  --mode assert \
  --key event::signup \
  --at 2026-01-24T12:00:00Z \
  --values '{"count": 5}'
```
:::

:::callout note "Values must be numeric"
- Trifle accepts nested maps, but every leaf must be numeric.
:::

Sample output:

```json
{ "data": { "created": "ok" } }
```

From a file:

```sh
trifle metrics push \
  --key checkout.completed \
  --values-file ./metric_payload.json
```

Example payload file:

```json
{
  "count": 1,
  "amount": 129.99,
  "country": { "US": 1 },
  "channel": { "organic": 1 }
}
```

### Aggregate series

:::tabs
@tab API
```sh
trifle metrics aggregate \
  --key event::signup \
  --value-path count \
  --aggregator sum \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h \
  --format table
```

@tab Local (sqlite example)
```sh
trifle metrics aggregate \
  --driver sqlite \
  --db ./stats.db \
  --key event::signup \
  --value-path count \
  --aggregator sum \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h \
  --format table
```
:::

Sample JSON output (when `--format json`):

```json
{
  "status": "ok",
  "aggregator": "sum",
  "metric_key": "event::signup",
  "value_path": "count",
  "slices": 1,
  "value": 42.0,
  "values": [42.0],
  "count": 1,
  "timeframe": {
    "from": "2026-01-24T00:00:00Z",
    "to": "2026-01-25T00:00:00Z",
    "label": "custom",
    "granularity": "1h"
  },
  "available_paths": ["count", "duration"],
  "matched_paths": ["count"],
  "table": {
    "columns": ["at", "count"],
    "rows": [
      ["2026-01-24T00:00:00Z", 1.0],
      ["2026-01-24T01:00:00Z", 2.0]
    ]
  }
}
```

### Timeline format

:::tabs
@tab API
```sh
trifle metrics timeline \
  --key service.latency \
  --value-path p95 \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```

@tab Local (sqlite example)
```sh
trifle metrics timeline \
  --driver sqlite \
  --db ./stats.db \
  --key service.latency \
  --value-path p95 \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```
:::

Sample output:

```json
{
  "status": "ok",
  "formatter": "timeline",
  "metric_key": "service.latency",
  "value_path": "p95",
  "slices": 1,
  "timeframe": {
    "from": "2026-01-24T00:00:00Z",
    "to": "2026-01-25T00:00:00Z",
    "label": "custom",
    "granularity": "1h"
  },
  "result": {
    "p95": [
      { "at": "2026-01-24T12:00:00Z", "value": 350.0 }
    ]
  },
  "available_paths": ["count", "p50", "p95", "p99"],
  "matched_paths": ["p95"]
}
```

### Category format

:::tabs
@tab API
```sh
trifle metrics category \
  --key event::signup \
  --value-path country \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```

@tab Local (sqlite example)
```sh
trifle metrics category \
  --driver sqlite \
  --db ./stats.db \
  --key event::signup \
  --value-path country \
  --from 2026-01-24T00:00:00Z \
  --to 2026-01-25T00:00:00Z \
  --granularity 1h
```
:::

Sample output:

```json
{
  "status": "ok",
  "formatter": "category",
  "metric_key": "event::signup",
  "value_path": "country",
  "slices": 1,
  "timeframe": {
    "from": "2026-01-24T00:00:00Z",
    "to": "2026-01-25T00:00:00Z",
    "label": "custom",
    "granularity": "1h"
  },
  "result": {
    "country.US": 3.0,
    "country.UK": 1.0
  },
  "available_paths": ["count", "country.US", "country.UK"],
  "matched_paths": ["country.US", "country.UK"]
}
```

## Traces

`trifle traces` requires the Trifle App API, an active database source configured for Traces, and an organization API token with `read` access to that source. With a management token, run `trifle source list` and look for a database with `capabilities.traces` set to `true`. Learn how to set up the database source in the [Traces guide](/trifle-app/guides/traces).

```sh
export TRIFLE_URL="https://app.trifle.io"
export TRIFLE_TOKEN="<ORG_TOKEN>"
export TRIFLE_SOURCE_ID="<DATABASE_SOURCE_ID>"
```

Use your own `TRIFLE_URL` for a self-hosted instance. You can also pass `--url`, `--token`, and `--source-id` or select a saved API profile with `--source`. See [CLI configuration](/trifle-cli/configuration).

### Search traces

```sh
trifle traces search \
  --path jobs/calculation \
  --tag customer:42 \
  --tag scheduled \
  --state error \
  --limit 10
```

`trifle traces list` is an alias for `search`. Results are newest first. The CLI returns one JSON page at a time. To continue, pass `pagination.next_cursor` as `--cursor` with the same source and filters. A `null` cursor marks the end.

| Flag | Purpose |
| --- | --- |
| `--path` | Case-sensitive path or slash-delimited prefix. `jobs/calculation` matches `jobs/calculation/worker`. |
| `--tag` | Exact, case-sensitive tag. Repeat for up to 20 tags. |
| `--tag-mode` | Match `all` supplied tags by default, or use `any`. |
| `--state` | `running`, `success`, `warning`, or `error`. |
| `--from`, `--to` | Inclusive lower bound and exclusive upper bound for trace start time. Use ISO 8601 with a UTC offset, such as `2026-11-22T10:00:00Z`. Set either or both bounds. Omit both to search the full trace index. |
| `--duration-min` | Inclusive minimum duration in milliseconds. |
| `--limit` | Page size from 1 to 100. Defaults to 20. |
| `--cursor` | `pagination.next_cursor` from the previous page. |

### Read trace metadata and entries

Use the `reference` from a search result. `get` returns the trace state, tags, duration, entry and part counts, and the original `meta` payload as JSON. `entries` reads the recorded steps in order.

```sh
trifle traces get --reference calc-42
trifle traces entries --reference calc-42 --part 1 --row 0 --limit 25
```

Entry pages start at `--part 1 --row 0` by default. `--limit` accepts 1 to 200 and defaults to 100. A page ends at the part boundary. When `pagination.next` contains coordinates, pass both `part` and `row` back as `--part` and `--row` with the same limit. Follow those coordinates even if the page is empty. A `null` value marks the end.

### List and download attachments

```sh
trifle traces attachments --reference calc-42
```

Each page scans up to 10 stored parts. Pass `pagination.next_after_part` as `--after-part` to continue, including when the page contains no attachments. A `null` value marks the end.

Use the `id` from the attachment list or an entry's `attachment` object to download the file.

```sh
trifle traces download \
  --reference calc-42 \
  --attachment-id AAAAAAAAAAEAAAAAAAAAAg \
  --output ./result.txt
```

Choose a new file path with `--output` or use `--output -` to stream the file bytes to stdout. Set `--timeout` for downloads that need longer than the default 30 seconds. See response fields and errors in the [Traces API reference](/trifle-app/api/traces).

## Transponders

Transponder commands are source-bound API operations. Set `TRIFLE_TOKEN` and `TRIFLE_SOURCE_ID`, select an API profile containing `source_id`, or pass `--token` and `--source-id` explicitly.

### List transponders

```sh
trifle transponders list
```

Sample output:

```json
{
  "data": [
    {
      "id": "transponder-uuid",
      "name": "Success rate",
      "key": "event::signup",
      "type": "Trifle.Stats.Transponder.Expression",
      "config": {
        "paths": ["success", "count"],
        "expression": "a / b",
        "response_path": "success_rate"
      },
      "enabled": true,
      "order": 1,
      "source_type": "database",
      "source_id": "db-uuid"
    }
  ]
}
```

### Create a transponder

```sh
trifle transponders create \
  --payload '{
    "name": "Success rate",
    "key": "event::signup",
    "paths": ["success", "count"],
    "expression": "a / b",
    "response_path": "success_rate"
  }'
```

Or from a file:

```sh
trifle transponders create --payload-file ./transponder.json
```

Example file:

```json
{
  "name": "Double count",
  "key": "event::signup",
  "paths": ["count"],
  "expression": "a * 2",
  "response_path": "double_count"
}
```

### Update a transponder

```sh
trifle transponders update \
  --id <TRANSPONDER_ID> \
  --payload '{
    "expression": "a / b"
  }'
```

### Delete a transponder

```sh
trifle transponders delete --id <TRANSPONDER_ID>
```

## Escaped value paths (unreleased)

Use shell single quotes so the path's backslash reaches the CLI. JSON payloads need an additional JSON escape:

```sh
trifle metrics push --driver sqlite --db ./stats.db --key background \
  --values '{"jobs.test\\.rb":2,"jobs.\\*":3}'
```

For commands accepting `--value-path`, pass `'jobs.test\.rb'` or `'jobs.\*'`. Real wildcard paths remain rejected by single-path operations; `\*` is a literal field. Path discovery emits escaped selectors, while returned values use literal names. The outer metric `--key` is not a value path.

Local drivers and remote API mode use the same public grammar. Upgrade the CLI's Go Stats dependency and the receiving app together. See [Value paths](/trifle-stats-go/guides/paths).
