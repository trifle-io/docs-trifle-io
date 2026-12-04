---
title: /traces
description: Search traces, read metadata and entries, and download attachments.
nav_order: 1.5
---

# /api/v1/traces

Use the Traces API to read from an active database source configured for Traces.
Every request needs an organization API token with `read=true` for the database
named in `X-Trifle-Source-Id`. Use `https://app.trifle.io` or your self-hosted
URL as `TRIFLE_APP_URL` in the examples.

With a token that has `manage` permission, use `GET /api/v1/bootstrap/sources`
to find database IDs with `capabilities.traces` set to `true`. See the
[bootstrap API](/trifle-app/api/bootstrap#endpoints).

For command-line examples, see [Traces CLI usage](/trifle-cli/usage#traces).

## Search traces

:::signature GET /api/v1/traces
path | String | optional | | Case-sensitive path or slash-delimited prefix. `jobs/calculation` matches `jobs/calculation/worker` and `jobs/calculation`.
tags | String | optional | | Up to 20 exact, case-sensitive tags. Send a comma-separated string or use `tags[]=value` for each tag.
tag_mode | String | optional | `all` | Match `all` or `any` supplied tags.
state | String | optional | | `running`, `success`, `warning`, or `error`.
from | ISO 8601 | optional | | Inclusive trace start time with a UTC offset.
to | ISO 8601 | optional | | Exclusive trace start time with a UTC offset.
duration_min | Integer | optional | | Minimum duration in milliseconds, inclusive.
limit | Integer | optional | `20` | Page size from 1 to 100.
cursor | String | optional | | `pagination.next_cursor` from the previous page.
:::

Results are newest first by start time, then by reference in descending order
when start times tie. Omit both time bounds to browse all records in the trace
index. Send the same source and filters with each `cursor` value. A `null`
`next_cursor` marks the end of the results.

```sh
curl --get "$TRIFLE_APP_URL/api/v1/traces" \
  -H "Authorization: Bearer $TRIFLE_TOKEN" \
  -H "X-Trifle-Source-Id: $TRIFLE_SOURCE_ID" \
  --data-urlencode 'path=jobs/calculation' \
  --data-urlencode 'tags=customer:42' \
  --data-urlencode 'limit=5'
```

```json
{
  "data": [
    {
      "reference": "calc-42",
      "path": "jobs/calculation/worker",
      "state": "success",
      "tags": ["customer:42"],
      "first_at": "2026-11-22T10:00:00Z",
      "last_at": "2026-11-22T10:00:00.125Z",
      "duration_ms": 125,
      "entry_count": 3,
      "part_count": 1
    }
  ],
  "pagination": { "next_cursor": null }
}
```

## Retrieve trace metadata

:::signature GET /api/v1/traces/{reference}
reference | String | required | | Exact trace reference from search. URL-encode it as a path segment.
:::

```sh
curl "$TRIFLE_APP_URL/api/v1/traces/calc-42" \
  -H "Authorization: Bearer $TRIFLE_TOKEN" \
  -H "X-Trifle-Source-Id: $TRIFLE_SOURCE_ID"
```

`data` contains the search summary fields plus `meta`, `context`, `counters`,
`retention_days`, and `expires_at`. The `meta` field preserves the stored
arguments, including arrays and objects. Metadata can be retrieved independently
of the trace payload.

## Read trace entries

:::signature GET /api/v1/traces/{reference}/entries
reference | String | required | | Exact trace reference.
part | Integer | optional | `1` | Stored part number, starting at 1.
row | Integer | optional | `0` | Row offset within the part, starting at 0.
limit | Integer | optional | `100` | Maximum entries in the page, from 1 to 200.
:::

```sh
curl "$TRIFLE_APP_URL/api/v1/traces/calc-42/entries?limit=2" \
  -H "Authorization: Bearer $TRIFLE_TOKEN" \
  -H "X-Trifle-Source-Id: $TRIFLE_SOURCE_ID"
```

```json
{
  "data": [
    { "part": 1, "row": 0, "type": "head", "state": "success", "level": 0,
      "at": 1795341600.01, "message": "Starting calculation", "size": null },
    { "part": 1, "row": 1, "type": "raw", "state": "success", "level": 1,
      "at": 1795341600.11, "message": "Result 42", "size": null }
  ],
  "pagination": { "next": { "part": 1, "row": 2 } }
}
```

Read the next page using both coordinates in `pagination.next`, with the same
`limit`. A page ends at the part boundary, even when fewer entries were
returned. Continue through an empty page if it supplies next coordinates.
`pagination.next: null` marks the end. Entry timestamps are returned as stored,
typically Unix seconds with fractional precision. Entries that reference files
include an `attachment` object with the same fields as the attachment list.
Follow its `download_url` to retrieve the file.

## List attachments

:::signature GET /api/v1/traces/{reference}/attachments
reference | String | required | | Exact trace reference.
after_part | Integer | optional | `0` | Start scanning after this part.
:::

```sh
curl "$TRIFLE_APP_URL/api/v1/traces/calc-42/attachments" \
  -H "Authorization: Bearer $TRIFLE_TOKEN" \
  -H "X-Trifle-Source-Id: $TRIFLE_SOURCE_ID"
```

```json
{
  "data": [
    {
      "id": "AAAAAAAAAAEAAAAAAAAAAg",
      "name": "result.txt",
      "size": 9,
      "download_url": "/api/v1/traces/calc-42/attachments/AAAAAAAAAAEAAAAAAAAAAg"
    }
  ],
  "pagination": { "next_after_part": null }
}
```

Each request scans up to 10 stored parts. Use `pagination.next_after_part` as
the next `after_part` value, even when a page has no attachments, until the
value is `null`. The size is in bytes when available. Treat the attachment ID
as opaque and use the returned URL with the same source and authorization
headers.

## Download an attachment

:::signature GET /api/v1/traces/{reference}/attachments/{attachment_id}
reference | String | required | | Exact trace reference.
attachment_id | String | required | | Opaque file ID from a listed attachment or a trace entry.
:::

```sh
curl --fail --output result.txt "$TRIFLE_APP_URL/api/v1/traces/calc-42/attachments/AAAAAAAAAAEAAAAAAAAAAg" \
  -H "Authorization: Bearer $TRIFLE_TOKEN" \
  -H "X-Trifle-Source-Id: $TRIFLE_SOURCE_ID" \
  -H 'Accept: application/octet-stream'
```

The response body contains the file bytes, with `Content-Type` set to
`application/octet-stream` and the stored filename in `Content-Disposition`.
The file is streamed, and `Content-Length` carries its full size. The default
download limit is 1 GiB.

## Errors

| HTTP status | Meaning |
| --- | --- |
| `400` | Invalid parameter or missing or invalid source header. |
| `401` | Authentication failed for the token and source. |
| `403` | The token lacks read permission, or the source is inactive. |
| `404` | Traces are unavailable for the source, or the trace, part, row, or attachment is missing. |
| `413` | The attachment exceeds the download limit, or a trace part exceeds the part size limit. |
| `503` | The trace index or payload store could not be read. |

Error bodies use the standard `errors.detail` field. See the [API overview](/trifle-app/api).
