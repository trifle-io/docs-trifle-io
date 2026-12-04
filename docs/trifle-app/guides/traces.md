---
title: Traces
description: Browse execution traces alongside path- and state-scoped Stats activity.
nav_order: 6
---

# Traces

The **Traces** page combines activity from Trifle Stats with the execution logs
stored by Trifle Traces. Select an active database with its optional Traces section
configured. PostgreSQL and MongoDB indexes are supported through direct, SSH or
Tailscale connections; payloads come from the source's File or S3 storage. Private
S3/MinIO uses the separately selected **Storage network**. File storage remains
local to the App, even when the database is reached through Tailscale. Project
sources are not supported yet. See [Secure Connections](/trifle-app/databases/secure-connections).

For S3 payload storage, the database's **Buckets** field accepts a comma-separated
list. Each new trace selects one bucket and stores its name as `bucket_name` in
its PostgreSQL index row or MongoDB document. Existing traces read their payloads
and attachments from that stored name, so reordering the list or replacing an
entry does not redirect them. Removing a bucket from the list stops new traces
from choosing it; keep the bucket accessible while its retained traces are needed.

When producer jobs use automated Trifle Traces persistence, uploaded attachment
source files are removed locally after final payload and index writes succeed
at wrapup. The stored File or S3 copy remains available to the App. Failed writes
retain sources for retry; pass `cleanup: false` when attaching a reusable file.
Jobs terminated before wrapup may leave local files behind. See the
[Ruby artifact lifecycle](/trifle-traces/tags_and_artifacts#local-file-cleanup) or
[Elixir usage](/trifle-traces-ex/usage#tags-and-artifacts) for details.
The App's trace seeding retains its reusable bundled and custom media fixtures.

## Activity and trace paths

Use the FilterBar for source, timeframe, and granularity. Select one **Trace path**,
or leave it empty for **All traces**. Suggestions include full Stats keys and their
parent paths. You can also enter a path with no recorded activity in the current
timeframe.

Use `/` as the hierarchy separator, with identical trace names and Stats metric
keys. For example:

- `procurement/orders/refresh_job`
- `procurement/orders/import_job`
- `procurement/fetch`

Selecting `procurement` includes that exact key and every `procurement/...` key.
Selecting `procurement/orders` narrows both activity and the trace list to that
subtree. It does not match `procurement-other`.

Store metrics only for full trace paths. The app combines their activity counters
at read time, retaining a separate series for each path/state pair in the stacked
chart. Do not emit extra parent rollup metrics: they would be counted as additional
events. Colors are fixed by state: **Success** is teal, **Warning** is orange,
**Error** is red, and **Running** is blue.

Hover a time bucket to see counts labeled with both the trace path and state.
Select a **State** to restrict the chart and trace list, together with the selected
path. Clearing the state returns to all recorded states.

Activity uses the same read-only timeseries widget as Explore. Hover over the
widget and choose **Expand widget** for a large chart and a sortable per-path
summary for each path/state pair: **Mean**, **Sum**, **Max**, **Min**, **Oldest**, and
**Latest** bucket values. These summarize activity counts, not trace durations.
Toggle a trace path in the expanded legend to hide or show all its states together;
the summary still lists the series in the current query. This chart-only selection
does not change the trace list. The expanded view keeps the same source, timeframe,
granularity, path/state scope, and source timezone. Closing it returns to the
unchanged trace list and selected trace.

The first version assumes **Stats storage for a trace-enabled source is dedicated
to trace metrics**, with system tracking enabled and one tracking event per trace.
It uses system-key counters to discover paths, then reads each full path's
`states.success`, `states.warning`, `states.error`, and `states.running` counters.
For example, wrapping up one successful trace records
`%{count: 1, states: %{success: 1}}` under its full trace key. Unrelated metrics in
that storage would also appear as paths; mixed-purpose storage is not supported.
The Traces library does not automatically populate Stats: configure your wrapup
callback to track the matching key. The app's internal Oban integration already
does this. Metric reads use bounded concurrency; changing path or state reuses
the loaded Stats data rather than fetching it again.

Older activity without recognized state counters appears as gray **Unclassified**
activity when no state is selected, rather than being assumed successful or
silently dropped. Selecting a state excludes unclassified counts.

Dots, literal stars, Unicode, and other characters within a path segment remain
literal; `/` alone determines the trace hierarchy. When accessing a metric name
as a nested Stats value path, use the library's path-escaping helpers.

Older `jobs::Worker` metrics are not rewritten or merged with `jobs/Worker`. They
remain separate historical Stats keys. New internal writes use `/`; update saved
dashboard or monitor selections if they should follow the new keys.

## Filters and time semantics

The activity heading always identifies its scope, such as **Activity · procurement
(including descendants) · Warning**. Path and state filter both the activity chart
and trace list. Tags and minimum duration filter **only the trace list**:

- State is an exact match.
- Comma-separated tags can match **Any** or **All** of the supplied tags.
- Minimum duration is inclusive, in milliseconds.
- The trace timeframe filters start time, including the lower bound and excluding
  the upper bound.

Stats activity follows the timestamp used by your tracking callback. Internal
job activity is recorded at wrapup, so a job spanning a timeframe boundary—or one
still running—can appear differently in the list and chart. Stats retention and
trace retention can also differ.

**Running** represents recorded `states.running` activity, not a live count of
in-flight jobs. The internal Oban callback currently records at wrapup and emits
finished states only. Do not add an extra running event for every trace unless
you intend activity to count state transitions rather than one event per trace.

Pause fixes the timeframe to specific timestamps; Play returns to a relative
timeframe. Neither enables polling. Use **Refresh** to reload activity, the list,
and the selected trace. Relative ranges are recalculated on refresh.

## Reading a trace

Traces are listed newest first, with **Load more** for pagination. Click one to
open its detail beside the list, or enter its exact reference. Reference lookup
is scoped to the source but independent of list filters. The URL preserves source,
filters, and selection for sharing with authorized colleagues and browser history.

**Expand detail** hides the list; **Show list** restores it. On small screens,
the selected trace replaces the list and **Back to list** returns to browsing.

Detail includes state, duration, timestamps, tags, metadata, context, counters,
and chronological log entries. Stored arguments appear below the trace reference.
Arguments are stored directly in `meta`, as either an array of positional values
or a map of named arguments, using the same convention across Ruby and Elixir.
The display preserves this structure. Long values have a compact, 240-character JSON preview.
Choose **Expand all** to see the full structured arguments, or **Collapse** to
return to the preview. This only shortens the display: Metadata and copied trace
text retain the complete stored values. Traces without arguments omit this row.

The FilterBar sits above a shared scrolling area for activity and traces. The
activity chart scrolls away, then the detail header stays immediately below the
FilterBar using native CSS stickiness. Copy, expand and close actions stay with
the header in both split and expanded detail views. The split-view list scrolls
independently. Large expanded header sections scroll within the header so they
do not cover the entire log area.

The first 100 stored parts load automatically, one
after another, with a widget-style loading bar at the top of the detail panel.
Entries appear as each part arrives. If more parts remain, **Load next part**
loads one additional part per click. Loading stops on an error, leaving already
loaded entries visible; use **Retry** to reload the trace.
Image and video attachments display inline by default. Images load near the
viewport, and videos show native playback controls without autoplay. Use **Hide
image** or **Hide video** to collapse a preview, or **Download** to save the file.
Failed previews offer **Retry**. Supported formats are PNG, JPEG, GIF, WebP, MP4
and WebM; video codec support depends on your browser. SVG, HTML and other formats
are not embedded.

For large messages stored as attachments, choose **Read text** for a preview or
**Download** for the original. Text previews are limited to 32,768 characters.
Attachments are streamed from storage in chunks, so a download does not load the
file into server memory. A text preview reads only the start of the file, and
inline delivery supports single HTTP byte ranges, so seeking in a video fetches
only the requested bytes from storage.
Attachments are limited to 1 GiB by default. Configure
`config :trifle, Trifle.Traces.Reader, max_artifact_bytes: 1024 * 1024 * 1024`
to change this limit. The limit is checked against the size of the stored file
before any content is read; the size recorded in the trace entry is used for
display only. Oversized download and inline requests return HTTP 413.
Payload parts are limited separately, to 16 MiB as stored and 64 MiB after
decompression (`max_part_bytes` and `max_part_inflated_bytes` under the same
configuration key). A part over either limit cannot be read.
Attachment sizes appear beside the filename in both log rows and the Attachments
list, independently of content loading. Sizes use B/KiB/MiB/GiB/TiB; hover for the exact
byte count. This is the full attachment size, not the truncated preview size.
Older entries without recorded sizes show **Size unknown**. Displaying a size
uses stored row metadata and does not download the attachment.

Log messages and raw results are rendered as text, not executable HTML. Inline
media is restricted to supported file types with matching file headers. Reads,
inline previews and downloads enforce source access and never expose File paths
or S3 credentials. Missing or expired
payloads do not hide available index metadata.

This first version does not include full-text log search, distributed-span
waterfalls, previews for other attachment formats, or automatic updates of running traces.
