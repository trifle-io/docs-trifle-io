# Stats path contract, version 1

Implementation status: implemented locally, unreleased. The user waived historical compatibility; all updated drivers use one codec directly, without metadata or opt-in.

`stats-paths-v1.json` contains the common fixtures. Identical copies are checked into the Ruby, Elixir, Go, and app JavaScript test directories so their tests do not depend on a network request.

## Public path syntax

- An unescaped dot separates segments. Existing `a.b` input still means nested `a → b`.
- `\.` produces a literal dot, `\*` produces a literal star, and `\\` produces a literal backslash.
- Percent sequences such as `%2E` have no special public meaning.
- Unknown escapes and trailing backslashes are preserved literally.
- The low-level parser preserves empty segments in a nonempty path. An empty input represents no segments. Higher-level operations retain their existing empty-path validation policies.
- Parsing does not trim names or normalize Unicode. Callers retain their existing whitespace policies.
- Concrete paths contain literal names. Selector tokens additionally record whether a whole-star segment is a wildcard and whether the original segment contains an unescaped star.
- Formatters expand only whole-star wildcard segments, as before. Expression transponders will continue rejecting unescaped stars, including partial globs, while accepting escaped literal stars.
- The renderer escapes every dot, star, and backslash in literal names. Wildcard-generated concrete paths use this literal renderer so a discovered `*` field does not become a wildcard when selected again.

JSON and source-code literals have their own escaping layer. For example, public path text `jobs.test\.rb` is represented by the JSON string `"jobs.test\\.rb"`.

The parser, literal-key escaping helper, and driver encoder are separate operations. Public input keys are path expressions; decoded output keys are literal names. Internal code must not parse decoded names a second time. The recursive key-escaping helper prepares decoded trees for resubmission to a path-shaped input API.

## Segment codec

The version 1 codec encodes one literal field-name segment at a time:

| Literal | Stored sequence |
| --- | --- |
| NUL | `%00` |
| `"` | `%22` |
| `$` | `%24` |
| `%` | `%25` |
| `*` | `%2A` |
| `.` | `%2E` |
| backslash | `%5C` |

Encoding/decoding performs one pass, uses exactly these uppercase sequences, and preserves other characters. Double quotes are encoded because SQLite JSON paths cannot reliably address every quoted field name. Decoding is not URL decoding and must never recursively decode its own output. Drivers apply native query/JSON-path quoting separately and join encoded names using structural separators.

## Upgrade scope

Updated drivers always encode writes and decode reads with this codec. No record marker, opt-in flag, migration, automatic conversion, or separate storage scope is involved.

New literal `test%2Erb` is stored as `test%252Erb`; new literal `test.rb` is stored as `test%2Erb`. These names stay distinct for updated writers/readers.

Historical names containing these percent sequences or saved paths containing newly recognized backslash escapes may be interpreted differently. The user explicitly accepted this tradeoff because the libraries are mostly unused. Upgrade readers and writers sharing a storage scope together; old readers do not understand encoded names.
