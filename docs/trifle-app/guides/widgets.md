---
title: Widget Cookbook
description: Practical layout patterns for Trifle dashboards.
nav_order: 4
---

# Widget Cookbook

This is the pragmatic stuff: layouts that read fast, survive real data, and match how widgets work in Trifle today.

## Grid basics

- Grid is **12 columns** wide.
- Widgets use `x`, `y`, `w`, `h`.
- Missing values default to `w: 3`, `h: 2`, `x: 0`, `y: 0`.

## Metric widgets now use `series`

All metric widgets use the same ordered `series` model:

- `kpi`
- `timeseries`
- `category`
- `table`
- `list`
- `distribution`
- `heatmap`

`text` widgets are the exception. They do not use metric series.

Each `series` row is either:

- a `path` row that reads one metric path
- an `expression` row that computes from previous rows

```json
{
  "series": [
    { "kind": "path", "path": "orders", "label": "Orders", "visible": false },
    { "kind": "path", "path": "revenue", "label": "Revenue", "visible": false },
    { "kind": "expression", "expression": "b / a", "label": "Average order value", "visible": true }
  ]
}
```

### How series rows behave

- Order matters. Expression rows can reference previous rows as `a`, `b`, `c`, and so on.
- Hidden rows still evaluate. Use hidden source rows to feed one visible derived row.
- Path rows can use wildcards such as `country.*` or `latency.*.count`.
- Expression rows share arithmetic and scalar function syntax with transponders. Timeline formulas also support the smoothing and trend functions below.
- Each row can also set `label`, `visible`, and `color_selector`.
- For wildcard path rows, leave `label` blank if you want the emitted binding names to stay unchanged.

:::callout note "Widget-specific behavior"
- KPI widgets display the **first visible resolved series**. Keep source rows hidden when you want one derived expression row to drive the KPI.
- Table widgets render configured series as **rows**, while timestamps stay the **columns**.
- List widgets behave like category widgets. Wildcard paths can fan out into many items, and expression rows can rank or combine those items.
- Distribution and heatmap widgets apply expressions bucket-by-bucket after matching bindings and compatible bucket layouts.
:::

:::callout note "Good formula examples"
- `b / a`
- `(a / b) * 100`
- `sum(a, b, c)`
- `mean(a, b, c)`
- `max(a, b)`
:::

## Timeline formula functions

Use these functions in Timeseries, Table, and KPI formula rows, and in monitor source series. Each function returns a derived series; it does not change the original row. Category, List, Distribution, and Heatmap formulas do not support timeline functions. These functions are not available in transponders.

| Function | Arguments | Result |
| --- | --- | --- |
| `moving_avg(a, n)` | Positive integer constant `n` | Mean of the current bucket and the preceding `n - 1` buckets. |
| `moving_median(a, n)` | Positive integer constant `n` | Median over the same trailing window. Useful for reducing the effect of spikes. |
| `ewma(a, alpha)` | Constant `0 < alpha <= 1` | Exponentially weighted average. Smaller alpha produces more smoothing. |
| `trend_line(a)` | One input series | Ordinary least squares linear regression against elapsed time over the selected range. |

Windows count **buckets**, not minutes or numeric samples. `moving_avg(a, 5)` uses five hourly buckets at `1h` granularity and five minute buckets at `1m` granularity. The current bucket is included, and partial windows are used at the start of the selected range without fetching earlier history.

Missing input points remain gaps in the result. Rolling statistics ignore missing values inside the window while retaining their bucket positions. EWMA starts with the first numeric value and retains its state across gaps. A trend line fits numeric samples using their actual timestamps, preserves input gaps, and requires at least two numeric timestamps.

Changing the selected range or granularity can change the result. KPI formulas apply these transformations before the KPI aggregation. Monitor formulas use the monitor's evaluation range and granularity.

### Show an original line alongside its moving average

Add a path row `a`, then a formula row `b` containing `moving_avg(a, 5)`. Keep both visible to compare them, or hide `a` to display only the smoothed result.

The formula input suggests available functions as you type, including inside nested expressions. Suggestions show the signature and description. Use the arrow keys to highlight a function, then Enter or Tab to insert it, or click a suggestion. Escape dismisses the list. Completion inserts parentheses and places the cursor inside them; completing an existing call preserves its arguments.

```json
{
  "id": "orders-smoothed",
  "type": "timeseries",
  "title": "Orders and moving average",
  "chart_type": "line",
  "legend": true,
  "series": [
    { "kind": "path", "path": "orders", "label": "Orders", "visible": true },
    { "kind": "expression", "expression": "moving_avg(a, 5)", "label": "5-bucket average", "visible": true }
  ],
  "w": 12,
  "h": 4
}
```

### Smooth wildcard series independently

Wildcards keep their existing binding and label behavior. This example calculates a separate median for each host. A binding named `web-1` is displayed as `Median: web-1`.

```json
{
  "series": [
    { "kind": "path", "path": "hosts.*.load", "visible": false },
    { "kind": "expression", "expression": "moving_median(a, 5)", "label": "Median", "visible": true }
  ]
}
```

### Combine functions and formulas

Functions accept expressions as their input and can be nested:

- `moving_avg(a * 10, 5)` smooths a scaled series.
- `moving_avg(a, 5) / b` combines a rolling average with another earlier row.
- `ewma(moving_avg(a, 5), 0.3)` applies EWMA to a rolling average.
- `trend_line(a)` adds a fitted trend for the selected range.

Later formula rows can reference these derived rows by letter. Formula errors identify unknown functions, invalid parameters, or use outside a timeline context. Hampel and CUSUM remain alert strategies; they are not formula functions in this release.

## Pattern: KPI strip + trend

Good for exec overviews or status boards.

```json
{
  "grid": [
    {
      "id": "kpi-1",
      "type": "kpi",
      "title": "Total Orders",
      "function": "sum",
      "series": [
        { "kind": "path", "path": "orders", "label": "Orders", "visible": true }
      ],
      "x": 0,
      "y": 0,
      "w": 3,
      "h": 2
    },
    {
      "id": "kpi-2",
      "type": "kpi",
      "title": "Failed Orders",
      "function": "sum",
      "series": [
        { "kind": "path", "path": "failed", "label": "Failed", "visible": true }
      ],
      "x": 3,
      "y": 0,
      "w": 3,
      "h": 2
    },
    {
      "id": "kpi-3",
      "type": "kpi",
      "title": "Average Order Value",
      "function": "sum",
      "series": [
        { "kind": "path", "path": "orders", "label": "Orders", "visible": false },
        { "kind": "path", "path": "revenue", "label": "Revenue", "visible": false },
        { "kind": "expression", "expression": "b / a", "label": "AOV", "visible": true }
      ],
      "x": 6,
      "y": 0,
      "w": 3,
      "h": 2
    },
    {
      "id": "kpi-4",
      "type": "kpi",
      "title": "Revenue",
      "function": "sum",
      "series": [
        { "kind": "path", "path": "revenue", "label": "Revenue", "visible": true }
      ],
      "x": 9,
      "y": 0,
      "w": 3,
      "h": 2
    },
    {
      "id": "ts-1",
      "type": "timeseries",
      "title": "Order Volume",
      "chart_type": "area",
      "stacked": true,
      "legend": true,
      "series": [
        { "kind": "path", "path": "orders", "label": "Orders", "visible": true },
        { "kind": "path", "path": "failed", "label": "Failed", "visible": true }
      ],
      "x": 0,
      "y": 2,
      "w": 12,
      "h": 4
    }
  ]
}
```

:::callout note "Why `function: sum` for AOV?"
For KPI widgets, each path row is aggregated first and the expression runs on those aggregated values. That makes `sum(revenue) / sum(orders)` a good fit for average order value across the selected timeframe.
:::

## Pattern: Goal progress + split KPI

Great for leadership scorecards with targets and change deltas.

```json
{
  "grid": [
    {
      "id": "goal-1",
      "type": "kpi",
      "title": "ARR Target",
      "function": "sum",
      "subtype": "goal",
      "goal_target": 100000,
      "goal_progress": true,
      "goal_invert": false,
      "series": [
        { "kind": "path", "path": "revenue", "label": "Revenue", "visible": true }
      ],
      "x": 0,
      "y": 0,
      "w": 4,
      "h": 2
    },
    {
      "id": "kpi-2",
      "type": "kpi",
      "title": "New Logos",
      "function": "sum",
      "subtype": "split",
      "diff": true,
      "timeseries": true,
      "series": [
        { "kind": "path", "path": "logos", "label": "Logos", "visible": true }
      ],
      "x": 4,
      "y": 0,
      "w": 4,
      "h": 2
    },
    {
      "id": "ts-1",
      "type": "timeseries",
      "title": "Revenue Trend",
      "chart_type": "line",
      "legend": false,
      "series": [
        { "kind": "path", "path": "revenue", "label": "Revenue", "visible": true }
      ],
      "x": 0,
      "y": 2,
      "w": 12,
      "h": 4
    }
  ]
}
```

## Pattern: Breakdown board

Great when you need to explain why the number is moving.

```json
{
  "grid": [
    {
      "id": "kpi-1",
      "type": "kpi",
      "title": "Total",
      "function": "sum",
      "series": [
        { "kind": "path", "path": "count", "label": "Count", "visible": true }
      ],
      "x": 0,
      "y": 0,
      "w": 4,
      "h": 3
    },
    {
      "id": "ts-1",
      "type": "timeseries",
      "title": "Trend",
      "chart_type": "line",
      "legend": false,
      "series": [
        { "kind": "path", "path": "count", "label": "Count", "visible": true }
      ],
      "x": 4,
      "y": 0,
      "w": 8,
      "h": 3
    },
    {
      "id": "cat-1",
      "type": "category",
      "title": "By Country",
      "chart_type": "donut",
      "series": [
        { "kind": "path", "path": "country.*", "visible": true }
      ],
      "x": 0,
      "y": 3,
      "w": 4,
      "h": 3
    },
    {
      "id": "list-1",
      "type": "list",
      "title": "Top Channels",
      "limit": 6,
      "series": [
        { "kind": "path", "path": "channel.*", "visible": true }
      ],
      "x": 4,
      "y": 3,
      "w": 4,
      "h": 3
    },
    {
      "id": "tbl-1",
      "type": "table",
      "title": "Raw Data",
      "series": [
        { "kind": "path", "path": "count", "label": "Count", "visible": true },
        { "kind": "path", "path": "failed", "label": "Failed", "visible": true },
        { "kind": "path", "path": "duration", "label": "Duration", "visible": true }
      ],
      "x": 8,
      "y": 3,
      "w": 4,
      "h": 3
    }
  ]
}
```

## Pattern: Ops board (alerts + latency)

```json
{
  "grid": [
    {
      "id": "text-1",
      "type": "text",
      "title": "Service Health",
      "subtype": "header",
      "alignment": "left",
      "x": 0,
      "y": 0,
      "w": 12,
      "h": 1
    },
    {
      "id": "kpi-1",
      "type": "kpi",
      "title": "p95 Latency",
      "function": "mean",
      "series": [
        { "kind": "path", "path": "p95", "label": "p95", "visible": true }
      ],
      "x": 0,
      "y": 1,
      "w": 3,
      "h": 2
    },
    {
      "id": "kpi-2",
      "type": "kpi",
      "title": "Error Rate",
      "function": "sum",
      "series": [
        { "kind": "path", "path": "errors", "label": "Errors", "visible": false },
        { "kind": "path", "path": "requests", "label": "Requests", "visible": false },
        { "kind": "expression", "expression": "(a / b) * 100", "label": "Error Rate", "visible": true }
      ],
      "x": 3,
      "y": 1,
      "w": 3,
      "h": 2
    },
    {
      "id": "ts-1",
      "type": "timeseries",
      "title": "Latency",
      "chart_type": "line",
      "legend": true,
      "series": [
        { "kind": "path", "path": "p50", "label": "p50", "visible": true },
        { "kind": "path", "path": "p95", "label": "p95", "visible": true },
        { "kind": "path", "path": "p99", "label": "p99", "visible": true }
      ],
      "x": 6,
      "y": 1,
      "w": 6,
      "h": 4
    },
    {
      "id": "dist-1",
      "type": "distribution",
      "title": "Latency Dist",
      "mode": "2d",
      "chart_type": "bar",
      "designators": {
        "horizontal": { "type": "linear", "min": 0, "max": 1200, "step": 100 }
      },
      "series": [
        { "kind": "path", "path": "duration", "label": "Duration", "visible": true }
      ],
      "x": 0,
      "y": 3,
      "w": 6,
      "h": 4
    }
  ]
}
```

## Pattern: Channel mix board

Useful for marketing and growth teams that care about composition, not just totals.

```json
{
  "grid": [
    {
      "id": "ts-mix",
      "type": "timeseries",
      "title": "Channel Mix",
      "chart_type": "line",
      "normalized": true,
      "legend": true,
      "y_label": "%",
      "series": [
        { "kind": "path", "path": "channel.organic", "label": "Organic", "visible": true },
        { "kind": "path", "path": "channel.paid", "label": "Paid", "visible": true },
        { "kind": "path", "path": "channel.referral", "label": "Referral", "visible": true }
      ],
      "x": 0,
      "y": 0,
      "w": 8,
      "h": 4
    },
    {
      "id": "list-1",
      "type": "list",
      "title": "Top Channels",
      "limit": 8,
      "sort": "desc",
      "empty_message": "No channels yet.",
      "series": [
        { "kind": "path", "path": "channel.*", "visible": true }
      ],
      "x": 8,
      "y": 0,
      "w": 4,
      "h": 4
    },
    {
      "id": "tbl-1",
      "type": "table",
      "title": "Raw Breakdown",
      "series": [
        { "kind": "path", "path": "channel.*", "visible": true },
        { "kind": "path", "path": "count", "label": "Count", "visible": true }
      ],
      "x": 0,
      "y": 4,
      "w": 12,
      "h": 3
    }
  ]
}
```

## Pattern: Widget-only derived metrics

Use this when you want a computed metric in one widget without creating a source-level transponder.

```json
{
  "id": "ts-avg",
  "type": "timeseries",
  "title": "Average Revenue per Order",
  "chart_type": "bar",
  "series": [
    { "kind": "path", "path": "orders", "label": "Orders", "visible": false },
    { "kind": "path", "path": "revenue", "label": "Revenue", "visible": false },
    { "kind": "expression", "expression": "b / a", "label": "AOV", "visible": true }
  ],
  "x": 0,
  "y": 0,
  "w": 6,
  "h": 4
}
```

This pattern works especially well for:

- KPI widgets driven by one visible formula row
- list widgets that rank a computed ratio
- table widgets that show raw rows plus one derived row
- timeseries widgets where source rows stay hidden and only the derived line or bars are plotted

## Segment-aware dashboards

If you use segments, keep widget paths stable and let segments drive filtering. It keeps your dashboard readable and avoids path spaghetti.

:::callout warn "Edge case"
- If your metric payload is missing paths, widgets render empty. That is not a bug.
- If an expression depends on missing values or divides by zero, that result is empty for that binding or timestamp.
:::

## Fields containing dots or stars (unreleased)

Enter `jobs.test\.rb.count` to select the literal job name `test.rb`. Enter `jobs.\*.count` for a job literally named `*`, or `jobs.*.count` to expand wildcard jobs. Autocomplete inserts escaped selectors while annotated labels show literal names. The editable input retains its escape characters.

Use the same paths in Explore, dashboards, monitors, and transponder inputs/outputs. Group `jobs.*` expands each immediate child, including a dotted or literal-star name; generated child selectors stay escaped when saved or reused. A literal-star group such as `jobs.\*` does not expand other jobs.

JSON dashboard exports need transport escaping, for example `{"kind":"path","path":"jobs.test\\.rb.count"}`. Storage names such as `test%2Erb` are not UI selectors. See [Value paths](/trifle-stats-ex/guides/paths).
