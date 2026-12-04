---
title: Value paths
description: Nested paths, literal dots, escaped stars, and driver storage encoding.
nav_order: 1
---

# Value paths

Unreleased: use the matching updated Stats libraries, app, and CLI together. Release versions will be assigned when the packages are published.

An unescaped dot separates nested fields. Escape a dot when it belongs to a field name. These rules apply to map keys supplied to `track`/`assert` as well as paths used to query the result.

| Path text | Meaning |
| --- | --- |
| `jobs.test.rb` | Nested `jobs → test → rb` |
| `jobs.test\.rb` | `jobs → test.rb` |
| `jobs.*.count` | Wildcard selector, where supported |
| `jobs.\*.count` | `jobs → literal * → count` |
| `jobs.file\\name` | A field containing one backslash |

`\.` means a literal dot, `\*` a literal star, and `\\` a literal backslash. Unknown escapes and trailing backslashes are preserved. Percent sequences are ordinary public text: `%2E` does not mean a dot in a public path. JSON needs its own escaping layer: path text `jobs.test\.rb` becomes the JSON string `"jobs.test\\.rb"`.

## Writing and selecting literal fields
```elixir
values = %{"jobs.test.rb" => 1, ~S(jobs.test\.rb) => 2, ~S(jobs.\*) => 3}
Trifle.Stats.track("background", DateTime.utc_now(), values)

# With a series loaded for this metric:
Trifle.Stats.Series.format_category(series, ~S(jobs.test\.rb))
Trifle.Stats.Series.transform_expression(
  series,
  [~S(jobs.test\.rb), ~S(jobs.\*)],
  "a * b",
  ~S(derived.\*\.rb)
 )
```

Build paths from literal names instead of manually adding backslashes:

```elixir
worker = "Trifle.Monitors.Jobs.DispatchRunner"
path = Trifle.Stats.Path.join(["internal", "traces", "jobs", worker, "count"])
Trifle.Stats.track("background", DateTime.utc_now(), %{path => 1})

# Reuse a decoded result as input without reinterpreting literal dotted keys:
input = Trifle.Stats.Path.escape_keys(decoded_values)
# Enumerate public selector paths (not storage fields):
paths = decoded_values |> Trifle.Stats.Packer.pack_tree() |> Map.keys()
```

Reads return decoded literal names. The first payload above returns `{"jobs":{"test":{"rb":1},"test.rb":2,"*":3}}`. A decoded tree is not path-shaped input: use the recursive escaping helper when writing it back. Do not send the same logical leaf under multiple spellings in one payload; use one canonical path per field.

Metric identifiers (the outer `key` argument) are not value paths. Leave language-native names intact. Automatic system key tracking escapes identifiers when embedding them inside its `keys` values, so dotted identifiers remain discoverable as single keys.

## Wildcards and expressions

Formatters expand whole unescaped `*` segments. A literal `*` found during expansion is returned as `\*` in its concrete selector, so selecting the result again does not expand it.

Expression transponders accept escaped dots and stars in both input and response paths. They continue to reject unescaped stars, including partial globs such as `test*rb`. The multiplication operator in `a * b` is unrelated and unchanged. Concrete aggregators do not gain wildcard expansion.

## Storage is a separate representation

All database and in-memory drivers use the same field-name codec. Literal `.`, `%`, `*`, `$`, `"`, backslash, and NUL become `%2E`, `%25`, `%2A`, `%24`, `%22`, `%5C`, and `%00`. Encode/decode happens once; it is not URL encoding. Encoding double quotes avoids SQLite JSON-path limitations. Other characters retain their spelling, and drivers quote native SQL/JSON paths separately.

| Logical field | Physical field |
| --- | --- |
| `test.rb` | `test%2Erb` |
| `test%2Erb` | `test%252Erb` |
| `*` | `%2A` |

Mongo stores a nested document, so `jobs.test\.rb` updates `data.jobs.test%2Erb`. SQL/Redis packed representations join encoded segments with structural dots. API drivers send public payloads unchanged; the receiving app encodes them for its selected database. Percent-encoded storage names must not be used in dashboards or API selectors.

## Upgrading

The codec is used directly, with no source flag, record metadata, schema migration, separate storage scope, or automatic rewrite. Upgrade all readers and writers sharing storage together. Older readers do not understand the new encoding. Historical percent-containing field names and backslash-containing selectors can change interpretation; compatibility with that data is not provided.

The low-level parser preserves empty segments in nonempty paths and does not normalize Unicode or trim names. Use nonempty segments for database-backed metrics; native database restrictions and each operation's empty-path validation still apply.
