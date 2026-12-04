---
title: Configuration
description: Helm values and internal observability environment options for Trifle App.
nav_order: 2
---

# Configuration

Helm options below correspond to `.devops/kubernetes/helm/trifle/values.yaml` in the
Trifle App repository. The internal observability section also lists environment-only
options and shows how to pass them through the chart's `app.env` map.

:::callout note "Self-hosted only"
These settings are for deployment operators. Helm values apply to the chart;
environment variables also support development and non-Helm deployments. Users of
Trifle-managed hosting don’t need to configure them.
:::

## High-impact values

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `app.secretKeyBase` | String | `""` | **Required**. 64+ char secret for Phoenix. |
| `app.host` | String | `"trifle.local"` | Public host name for links and redirects. |
| `app.deploymentMode` | String | `"self_hosted"` | `self_hosted` or `saas`. |
| `features.projects.enabled` | Boolean | `false` | Enable project sources (requires Mongo). |
| `app.mongodbUrl` | String | `""` | External Mongo URL (required if projects enabled). |
| `postgresql.enabled` | Boolean | `true` | Use bundled Postgres. Disable when using external. |
| `externalPostgresql.host` | String | `""` | External Postgres host (used when bundled DB disabled). |
| `ingress.enabled` | Boolean | `false` | Expose via ingress. |
| `initialUser.enabled` | Boolean | `true` | Create initial admin user at install. |
| `initialUser.email` | String | `""` | Email for initial admin user (set this). |
| `initialUser.password` | String | `"password"` | Initial admin password (change immediately). |
| `app.registration.enabled` | Boolean | `true` | Allow new user signups. |
| `app.timezone` | String | `"UTC"` | Default time zone for UI and exports. |
| `app.logLevel` | String | `"info"` | Log verbosity. |
| `app.observability.enabled` | Boolean | `true` | Record the app's own Oban traces and their Stats metrics. |
| `app.sqliteUpload.maxBytes` | Integer | `104857600` | Max SQLite upload size in bytes (100MB). |
| `app.sqliteUpload.rootPath` | String | `"/home/app/uploads/sqlite"` | Root path for uploaded SQLite files. |
| `app.sqliteStorage.backend` | String | `"local"` | SQLite storage backend: `local` or `s3`. |
| `app.sqliteStorage.cacheRoot` | String | `"/home/app/cache/sqlite"` | Local cache root for SQLite reads (used in `s3` mode). |
| `app.sqliteStorage.objectStore.bucket` | String | `""` | S3 bucket for SQLite objects (`s3` mode). |
| `healthCheck.enabled` | Boolean | `true` | Enable readiness/liveness probes. |
| `persistence.enabled` | Boolean | `true` | Persist uploads on a PVC. |

:::callout warn "Required secrets"
- Set `app.secretKeyBase` in production.
- If `features.projects.enabled: true`, configure Mongo (`app.mongodbUrl` or the Mongo sidecar).
:::

## Example configurations

:::tabs
@tab Minimal self-hosted
```yaml
app:
  secretKeyBase: "<your-64-char-secret>"
  host: "trifle.example.com"
  registration:
    enabled: false

initialUser:
  enabled: true
  email: "admin@trifle.example.com"
  password: "change-me"
  admin: true

ingress:
  enabled: true
  className: "nginx"
  hosts:
    - host: trifle.example.com
      paths:
        - path: /
          pathType: Prefix
```

@tab External Postgres (secret)
```yaml
postgresql:
  enabled: false

externalPostgresql:
  host: "postgres.example.com"
  port: 5432
  username: "trifle"
  database: "trifle_prod"
  existingSecret: "postgres-credentials"
  existingSecretPasswordKey: "password"

app:
  secretKeyBase: "<your-64-char-secret>"
  host: "trifle.example.com"
```

@tab Projects + external Mongo
```yaml
features:
  projects:
    enabled: true

app:
  mongodbUrl: "mongodb://mongo.example.com:27017/trifle"

mongo:
  sidecar:
    enabled: false
```

@tab SMTP mailer
```yaml
app:
  mailer:
    adapter: "smtp"
    from:
      name: "Trifle"
      email: "no-reply@example.com"
    smtp:
      relay: "smtp.example.com"
      username: "smtp-user"
      password: "smtp-password"
      port: 587
      auth: "if_available"
      tls: "if_available"
      ssl: false
```

@tab Slack + Google SSO
```yaml
app:
  slack:
    clientId: "<SLACK_CLIENT_ID>"
    clientSecret: "<SLACK_CLIENT_SECRET>"
    signingSecret: "<SLACK_SIGNING_SECRET>"
    redirectUri: "https://trifle.example.com/integrations/slack/oauth/callback"
  googleOAuth:
    clientId: "<GOOGLE_OAUTH_CLIENT_ID>"
    clientSecret: "<GOOGLE_OAUTH_CLIENT_SECRET>"
    redirectUri: "https://trifle.example.com/auth/google/callback"
```

@tab Ingress + cert-manager
```yaml
ingress:
  enabled: true
  className: "nginx"
  hosts:
    - host: trifle.example.com
      paths:
        - path: /
          pathType: Prefix
  tls:
    - secretName: trifle-tls
      hosts:
        - trifle.example.com

certManager:
  enabled: true
  kind: "Issuer"
  email: "admin@example.com"
```
:::

## Core

- `replicaCount` (int, default: `2`) Number of app replicas when autoscaling is disabled.
- `nameOverride` (string) Override the chart name.
- `fullnameOverride` (string) Override the release name.

## Image

- `image.repository` (string, default: `trifle/app`) Container image repository.
- `image.pullPolicy` (string, default: `IfNotPresent`) K8s pull policy.
- `image.tag` (string, default: `""`) Image tag. Empty means use chart `appVersion`.
- `imagePullSecrets` (list) Secrets for pulling from private registries.

## Service Account

- `serviceAccount.create` (bool, default: `true`) Create a dedicated service account.
- `serviceAccount.annotations` (map) Annotations for the service account.
- `serviceAccount.name` (string) Use an existing service account name.

## Pod + Security

- `podAnnotations` (map) Extra pod annotations.
- `podSecurityContext` (map) Pod-level security context.
- `securityContext` (map) Container-level security context.

## Service

- `service.type` (string, default: `ClusterIP`) Service type.
- `service.port` (int, default: `80`) Service port.
- `service.targetPort` (int, default: `4000`) Container port.

## Ingress

- `ingress.enabled` (bool, default: `false`) Enable ingress.
- `ingress.className` (string) Ingress class (e.g. `nginx`).
- `ingress.annotations` (map) Ingress annotations.
- `ingress.hosts` (list)
  - `host` (string) Hostname (e.g. `app.trifle.io`).
  - `paths` (list)
    - `path` (string, default: `/`) Path.
    - `pathType` (string, default: `Prefix`) Path type.
- `ingress.tls` (list)
  - `secretName` (string) TLS secret.
  - `hosts` (list) Hosts covered by the cert.

## cert-manager

- `certManager.enabled` (bool, default: `false`) Create Issuer/ClusterIssuer.
- `certManager.kind` (string, default: `Issuer`) Use `Issuer` or `ClusterIssuer`.
- `certManager.server` (string) ACME directory URL.
- `certManager.email` (string) Email for ACME registration.

## Resources

- `resources.limits.cpu` (string, default: `1000m`) CPU limit.
- `resources.limits.memory` (string, default: `1Gi`) Memory limit.
- `resources.requests.cpu` (string, default: `500m`) CPU request.
- `resources.requests.memory` (string, default: `512Mi`) Memory request.

## Autoscaling

- `autoscaling.enabled` (bool, default: `false`) Enable HPA.
- `autoscaling.minReplicas` (int, default: `2`) Minimum replicas.
- `autoscaling.maxReplicas` (int, default: `10`) Maximum replicas.
- `autoscaling.targetCPUUtilizationPercentage` (int, default: `80`) CPU utilization target.
- `autoscaling.targetMemoryUtilizationPercentage` (int, optional) Memory utilization target.

## Scheduling

- `nodeSelector` (map) Node selection.
- `tolerations` (list) Tolerations.
- `affinity` (map) Affinity/anti-affinity rules.

## App

### Core settings

- `app.secretKeyBase` (string, required) Maps to `SECRET_KEY_BASE`.
- `app.host` (string, default: `trifle.local`) Maps to `PHX_HOST`.
- `app.port` (int, default: `4000`) Maps to `PORT`.
- `app.poolSize` (int, default: `10`) Maps to `POOL_SIZE`.
- `app.timezone` (string, default: `UTC`) Maps to `TZ`.
- `app.logLevel` (string, default: `info`) Maps to `LOGGER_LEVEL`.
- `app.mongodbUrl` (string, optional) Maps to `MONGODB_URL`. If empty, Mongo defaults to `mongodb://localhost:27017/trifle` (useful with the sidecar).

### Internal observability

Internal observability records the app's own Oban jobs with Trifle.Traces and
produces Trifle.Stats metrics when each trace wraps up. It has three storage pieces:

- **Stats:** job counts, outcomes, entry counts, and duration samples in PostgreSQL
  or MongoDB.
- **Trace index:** searchable trace metadata in the same backend as Stats.
- **Trace payloads:** the detailed narrative and artifacts, stored in S3-compatible
  object storage or a filesystem, or omitted in metadata-only mode.

These settings configure the app's internal writer, not user-created database sources.
`app.observability.indexBackend` defaults to `postgres`. For `mongo`, configure
`app.observability.mongodbUrl`; Helm stores it in the chart-managed Secret. If it
is omitted, the app falls back to `app.mongodbUrl`/`MONGODB_URL`.

#### Enable or disable

Internal observability is enabled by default. Use the same flag for tracing and its
derived metrics:

:::tabs
@tab Development (.env)
```dotenv
TRIFLE_OBSERVABILITY_ENABLED=false
```

@tab Helm values
```yaml
app:
  observability:
    enabled: false
```

@tab Kubernetes container env
```yaml
env:
  - name: TRIFLE_OBSERVABILITY_ENABLED
    value: "false"
```
:::

The Helm toggle reaches the application, migration job, and initial-user job.
An explicit `app.env.TRIFLE_OBSERVABILITY_ENABLED` takes precedence over
`app.observability.enabled`, without adding duplicate environment entries. For
non-Helm Kubernetes deployments, set the flag on the app and release jobs.

In development, the runtime loads `DOTENV_PATH` (if set), `.env`, `.env.dev`, then
`.env.local`; later files override earlier values. Development Compose also loads
`.env` and `.env.local`. Tests always disable internal observability at startup,
even when a development env file enables it. Production releases read the process
environment, not `.env` directly; production Docker Compose forwards the toggle
from its `.env` file.

Restart the development app process or apply your normal production deployment/Helm
upgrade after changing these settings. They are not live toggles.

Disabling skips internal storage initialization, Oban trace recording, trace-derived
Stats metrics, new internal-source provisioning, and internal PostgreSQL/filesystem
retention cleanup. It does not delete existing source records or data. User-configured
Stats and Traces sources remain available, including their retention cleanup. Existing
S3 lifecycle rules still expire objects. Ordinary app logging and third-party monitoring
integrations have separate configuration.

#### Helm values

| Helm value | Environment variable | Default | Purpose |
|------------|----------------------|---------|---------|
| `app.observability.enabled` | `TRIFLE_OBSERVABILITY_ENABLED` | `true` | Toggle internal tracing and derived metrics. |
| `app.observability.indexBackend` | `TRIFLE_OBSERVABILITY_INDEX_BACKEND` | `postgres` | `postgres` or `mongo` for both Stats and trace metadata. |
| `app.observability.mongodbUrl` | `TRIFLE_OBSERVABILITY_MONGODB_URL` | `""` | Dedicated internal MongoDB URL; Helm stores it in its chart-managed Secret. |
| `app.observability.mongodbUrlSecretRef.name/key` | `TRIFLE_OBSERVABILITY_MONGODB_URL` | Empty name / `mongodb-url` | Optional reference to an externally managed Secret. Takes precedence over `mongodbUrl` when configured. |
| `app.observability.granularities` | `TRIFLE_OBSERVABILITY_GRANULARITIES` | `["1m", "1h", "1d", "1mo"]` | Buckets written by internal Stats and offered by newly generated sources. |
| `app.observability.defaultTimeframe` | `TRIFLE_OBSERVABILITY_DEFAULT_TIMEFRAME` | `6h` | Initial timeframe for a newly generated internal source. |
| `app.observability.defaultGranularity` | `TRIFLE_OBSERVABILITY_DEFAULT_GRANULARITY` | `1m` | Initial granularity for a newly generated internal source. |
| `app.observability.timeZone` | `TRIFLE_OBSERVABILITY_TIME_ZONE` | `UTC` | Timezone used for Stats buckets and newly generated source metadata; separate from `app.timezone`/`TZ`. |
| `app.traces.storageBackend` | `TRIFLE_TRACES_STORAGE_BACKEND` | Empty, resolving to `none` unless a storage path is set | `none`, `file`, or `s3`. |
| `app.traces.storagePath` | `TRIFLE_TRACES_STORAGE_PATH` | `""` | Payload path when using `file`. |
| `app.traces.retentionDays` | `TRIFLE_TRACES_RETENTION_DAYS` | `7` | Trace retention in days. |
| `app.traces.gzip` | `TRIFLE_TRACES_GZIP` | `true` | Compress payload parts (not artifacts). |
| `app.traces.s3.endpoint` | `TRIFLE_TRACES_S3_ENDPOINT` | `""` | Dedicated S3-compatible endpoint. |
| `app.traces.s3.buckets` | `TRIFLE_TRACES_S3_BUCKETS` | `[]` | Existing trace bucket names; one or more names. |
| `app.traces.s3.region` | `TRIFLE_TRACES_S3_REGION` | `us-east-1` | Object-store region. |
| `app.traces.s3.prefix` | `TRIFLE_TRACES_S3_PREFIX` | `traces` | Prefix within the retention directory. |
| `app.traces.s3.accessKeyId/secretAccessKey` | `TRIFLE_TRACES_S3_ACCESS_KEY_ID` / `TRIFLE_TRACES_S3_SECRET_ACCESS_KEY` | Empty | Credentials stored in the chart-managed Secret. |
| `app.traces.s3.credentialsSecretRef.name/accessKeyIdKey/secretAccessKeyKey` | `TRIFLE_TRACES_S3_ACCESS_KEY_ID` / `TRIFLE_TRACES_S3_SECRET_ACCESS_KEY` | Empty name / `s3-access-key-id` / `s3-secret-access-key` | Optional reference to an externally managed Secret. Takes precedence over inline credentials when configured. |
| `app.traces.manageS3Lifecycle` | `TRIFLE_TRACES_MANAGE_S3_LIFECYCLE` | `true` | Let Trifle install lifecycle rules; use `false` for shared buckets with separately managed rules. |

The chart passes these settings to the app, migration job, and initial-user job.
An explicit `app.env` entry for the corresponding environment variable takes precedence
without creating a duplicate. Quote values in `app.env` as strings.
Traces S3 settings are independent from `app.sqliteStorage.objectStore`. Helm
creates the chart-managed Secret, but not the S3 bucket. An external Secret is
needed only when a `*SecretRef.name` is set.

#### Environment reference

Defaults in this table are for production with no overrides. Development uses S3
and the bundled MinIO service instead; see the development example below.

| Variable | Production default | Purpose |
|----------|--------------------|---------|
| `TRIFLE_OBSERVABILITY_ENABLED` | `true` | Enable both internal Oban traces and their Stats metrics. |
| `TRIFLE_OBSERVABILITY_INDEX_BACKEND` | `postgres` | Use `postgres` or `mongo` for both internal collections/tables. |
| `TRIFLE_OBSERVABILITY_MONGODB_URL` | `MONGODB_URL` | Optional dedicated connection URL for internal MongoDB indexes and Stats; Helm `app.mongodbUrl` supplies `MONGODB_URL`. |
| `TRIFLE_OBSERVABILITY_GRANULARITIES` | `1m,1h,1d,1mo` | Comma/newline-separated Stats tracking granularities; `1w` is no longer written by default. |
| `TRIFLE_OBSERVABILITY_DEFAULT_TIMEFRAME` | `6h` | Initial timeframe on a newly generated internal source. |
| `TRIFLE_OBSERVABILITY_DEFAULT_GRANULARITY` | `1m` | Initial source granularity; falls back to the first tracked granularity if excluded. |
| `TRIFLE_OBSERVABILITY_TIME_ZONE` | `UTC` | IANA timezone for Stats buckets and new source metadata; invalid names fall back to UTC. |
| `TRIFLE_TRACES_STORAGE_BACKEND` | `none` | Payload backend: `none`, `file`, or `s3`. |
| `TRIFLE_TRACES_STORAGE_PATH` | Unset | Writable payload directory; required for `file`. |
| `TRIFLE_TRACES_RETENTION_DAYS` | `7` | Positive integer days for trace expiration, not Stats retention. |
| `TRIFLE_TRACES_GZIP` | `true` | Compress trace payload parts in File/S3 storage; does not compress artifacts. |
| `TRIFLE_TRACES_MANAGE_S3_LIFECYCLE` | `true` | Install S3 expiration rules at startup; set `false` for a shared bucket with externally managed lifecycle. |
| `TRIFLE_TRACES_S3_ENDPOINT` | Unset | S3-compatible endpoint including scheme and optional port, such as `https://objects.example.com`. Unset uses the client's normal S3 endpoint. |
| `TRIFLE_TRACES_S3_BUCKETS` | Empty list | Required for `s3`: one bucket name or a comma/newline-separated list. Buckets must already exist. |
| `TRIFLE_TRACES_S3_REGION` | `us-east-1` | Object-store region. |
| `TRIFLE_TRACES_S3_ACCESS_KEY_ID` | Unset | Optional explicit access key; otherwise use the ExAws credential configuration. |
| `TRIFLE_TRACES_S3_SECRET_ACCESS_KEY` | Unset | Optional explicit secret key; supply together with the access key. |
| `TRIFLE_TRACES_S3_PREFIX` | `traces` | Object-key prefix within the retention directory. |

For `TRIFLE_OBSERVABILITY_ENABLED`, `true`/`false` are recommended. The flag also
accepts `1`/`0`, `yes`/`no`, `on`/`off`, and `enabled`/`disabled`, ignoring case and
surrounding whitespace. Missing, empty, or unrecognized values retain the configured
default. For `TRIFLE_TRACES_GZIP`, use `true` or `false`; missing/empty values retain
the configured default, as do unrecognized values. For lifecycle management, use
`true` or `false`; unrecognized values keep the default. Granularities must be valid
Trifle.Stats intervals. Empty or entirely invalid lists fall back to the four defaults;
invalid entries in a mixed list are ignored. A source's default granularity must be
among its tracked granularities. Changing these settings does not backfill historical
buckets or update an already-created internal database source.

An unset or empty backend retains the environment's default, except that a nonempty
storage path selects `file` when the default backend is `none`. Setting a path alone
does **not** replace development's S3 backend: explicitly select `file` there.
An explicit `none` omits payloads even if a path is set. Invalid backend names retain
the configured backend. Invalid, zero, or negative retention values retain the
configured retention. Prefer explicit valid values instead of relying on fallbacks.

#### Development examples

No storage changes are needed to use the development Compose stack. Its defaults
are equivalent to:

```dotenv
TRIFLE_OBSERVABILITY_ENABLED=true
TRIFLE_OBSERVABILITY_INDEX_BACKEND=postgres
TRIFLE_OBSERVABILITY_GRANULARITIES=1m,1h,1d,1mo
TRIFLE_OBSERVABILITY_DEFAULT_TIMEFRAME=6h
TRIFLE_OBSERVABILITY_DEFAULT_GRANULARITY=1m
TRIFLE_OBSERVABILITY_TIME_ZONE=UTC
TRIFLE_TRACES_STORAGE_BACKEND=s3
TRIFLE_TRACES_S3_ENDPOINT=http://minio:9000
TRIFLE_TRACES_S3_BUCKETS=trifle-traces
TRIFLE_TRACES_S3_REGION=us-east-1
TRIFLE_TRACES_S3_ACCESS_KEY_ID=minio
TRIFLE_TRACES_S3_SECRET_ACCESS_KEY=miniosecret
TRIFLE_TRACES_S3_PREFIX=traces
TRIFLE_TRACES_RETENTION_DAYS=7
TRIFLE_TRACES_GZIP=true
TRIFLE_TRACES_MANAGE_S3_LIFECYCLE=true
```

The Compose initialization service creates the local `trifle-traces` bucket.
`minio:9000` is the endpoint inside the Docker network; the credentials above are
development-only defaults, not production credentials.

To use the filesystem instead, put these overrides in `.env` or `.env.local` and
restart the app process:

```dotenv
TRIFLE_OBSERVABILITY_ENABLED=true
TRIFLE_TRACES_STORAGE_BACKEND=file
TRIFLE_TRACES_STORAGE_PATH=/workspaces/trifle/tmp/internal-traces
```

That example path is inside the development workspace mount. Without Docker,
choose a writable path on the machine running the app.

#### Production examples

These are values-file fragments to merge into your deployment's existing values.

:::tabs
@tab PostgreSQL metadata only
```yaml
app:
  observability:
    enabled: true
    indexBackend: postgres
  traces:
    storageBackend: none
```

@tab Filesystem payloads (single replica)
```yaml
replicaCount: 1
autoscaling:
  enabled: false
persistence:
  enabled: true
  mountPath: /home/app/uploads
app:
  observability:
    enabled: true
  traces:
    storageBackend: file
    storagePath: /home/app/uploads/traces
    retentionDays: 7
    gzip: true
```

@tab MongoDB + S3-compatible store
```yaml
app:
  observability:
    enabled: true
    indexBackend: mongo
    mongodbUrl: "<mongodb-url>"
    granularities: ["1m", "1h", "1d", "1mo"]
    defaultTimeframe: "6h"
    defaultGranularity: "1m"
    timeZone: "UTC"
  traces:
    storageBackend: s3
    s3:
      endpoint: "https://objects.example.com"
      buckets: ["trifle-internal-traces"]
      region: "us-east-1"
      prefix: "traces"
      accessKeyId: "<s3-access-key-id>"
      secretAccessKey: "<s3-secret-access-key>"
    retentionDays: 7
    manageS3Lifecycle: false
```

:::

For filesystem payloads, every app replica must see the same files. Use a single
replica or configure shared ReadWriteMany storage; a local directory per replica
is not sufficient. The chart's upload PVC mount applies to the app deployment,
not the release hook jobs.

For S3, the bucket must exist before starting the app. When
`manageS3Lifecycle: true`, startup installs an expiration rule for
`<retentionDays>/<s3.prefix>/`, so credentials need lifecycle-management as well as
object read/write permissions. On shared buckets, set `manageS3Lifecycle: false`
and manage that prefix yourself; by default it is `7/traces/`. If retention or
prefix changes, update the external lifecycle rule. S3 object expiration does not
come from MongoDB's metadata TTL index. Neither Helm nor the app creates the S3 bucket.

:::callout warn "Credentials in Helm values"
With `mongodbUrl`, `accessKeyId`, and `secretAccessKey` set, Helm creates the
dedicated keys in its normal app Secret before the migration hook runs. No manual
Kubernetes Secret creation is needed. Keep real values in a private values file or
secret-managed deployment input: they remain visible in plaintext values files
and Helm release history. `*SecretRef` remains an optional externally managed
alternative, not part of this deployment flow.
:::

The bundled production Docker Compose file forwards the trace storage settings
listed above. Set `TRIFLE_TRACES_STORAGE_BACKEND=s3` and, for multiple buckets,
`TRIFLE_TRACES_S3_BUCKETS=traces-a,traces-b` in its `.env`, along with the endpoint,
region, prefix, and credentials. Its example `.env` uses filesystem payloads under
`/home/app/uploads/traces` by default. For custom Compose files, variables in
`.env` reach the container only when the service maps them or loads an `env_file`.

#### Retention and existing storage

The scheduled cleanup job removes expired PostgreSQL trace indexes and filesystem
payloads. MongoDB uses an `expires_at` TTL index for trace metadata; S3 payload
expiration is handled by bucket lifecycle rules when configured.
The retention setting does not expire internal Stats metrics, and changing it does
not rewrite existing trace records.

Each S3 trace stores its selected bucket name in `bucket_name`. The configured
bucket list selects destinations for new traces; reordering it or removing an
entry does not redirect reads of existing traces. Keep removed buckets accessible
until their retained payloads expire.

Uploaded attachment source files are removed after successful final payload and
index writes at wrapup. Pass `cleanup: false` when attaching reusable files.
This is part of the library lifecycle; it does not require a new environment
variable. Failed writes retain sources for retry, and terminated jobs may leave
local files behind.

When upgrading an app database that still has integer `bucket_id`, run the release
migrations before starting the updated app. The schema upgrade adds nullable text
`bucket_name` to existing app trace tables, preserving legacy indices without
backfilling names. The current bucket list cannot safely recover the original
mapping, so historical S3 payloads require their actual bucket names to be
populated separately before the new library can read them. PostgreSQL trace
indexes outside the app database require the same schema update by their owner.
MongoDB needs no column migration, but historical S3 records still need real names.

Changing backend, path, prefix, or gzip does not migrate existing
payloads. Keep old storage and matching source settings available if you still need
to read those traces. Editing an internal database source changes how the app reads
it; it does not reconfigure this internal writer.

#### Internal source and available metrics

In self-hosted mode, the app can create a **Trifle internal observability** database
source for the first organization. This requires observability to be enabled and
File or S3 payload storage to be configured. Metadata-only mode still records
metadata and Stats, but does not provision the combined Stats + Traces source.
In `saas` deployment mode, this managed source is not auto-provisioned; internal
tracking may still run without a corresponding source in the UI.

If the source was deleted or was not created during installation, configure storage,
restart the app, then use **Restore internal source** under **Admin → Databases**.
Restoring creates the missing source record from the current internal configuration;
it does not recover deleted trace data. An existing source is returned without
overwriting user edits. Its initial granularity list, default timeframe, default
granularity, and timezone come from the current observability configuration. Later
ENV/Helm changes alter the internal writer but do not overwrite that saved source;
update the source separately if you change tracking buckets or timezone.

For a worker named `Trifle.Monitors.Jobs.DispatchRunner`, the trace key is
`jobs/Trifle.Monitors.Jobs.DispatchRunner` and the Stats metric key is
`jobs/Trifle.Monitors.Jobs.DispatchRunner`. Worker dots are literal in these opaque
metric keys. The current metric payload provides `count`, `states.<state>`,
`entries.count`, and `duration.count`/`sum`/`square` (including per-state duration)
for Explore, dashboards, and monitors. Duration is measured in milliseconds.
The App passes its internal Stats configuration as `stats_config` to Traces;
the SDK emits these metrics after final persistence, independently of lifecycle
callbacks, using the finalized record for entry counts and duration. Deferred
traces emit at wrapup as well.

Open **Traces** to browse stored executions alongside their path-scoped activity.
New internal Oban traces retain the job's arguments unchanged directly in `meta`,
matching the Ruby integrations. Job ID, queue, worker, and attempt are stored
separately in `context`. No argument redaction is applied.
Previously recorded traces that omitted arguments cannot recover them retroactively.
The [trace browser guide](/trifle-app/guides/traces) explains filtering and parent
path aggregation. Older `jobs::...` metrics remain separate historical keys; only
new writes use `/`. Update saved Stats selections where necessary.

Run the app's normal database migrations when upgrading. The trace browser update
includes a migration aligning internal trace timestamps with the driver's
`timestamptz` schema, preserving existing values as UTC so cursor pagination works.

Internal Stats uses `trifle_internal_stats` (and, with PostgreSQL,
`trifle_internal_stats_ping`); the trace index uses `trifle_internal_traces`. Set
`indexBackend: mongo` with `app.observability.mongodbUrl` to use a dedicated Mongo
connection. Without that,
the app falls back to `app.mongodbUrl`. MongoDB collections and indexes
are set up automatically when the app starts; if MongoDB is unavailable, setup
retries every 30 seconds. Stats defaults to UTC, a Monday week start, and `1m`,
`1h`, `1d`, and `1mo` buckets; its timezone and buckets are configurable above.
Collection/table names and the week start are not ENV/Helm options. Trace bump
interval (15 seconds) and the large-message artifact-offload threshold (100 KiB)
remain Elixir app configuration defaults without ENV/Helm overrides.

See the [Oban integration](/trifle-traces-ex/integrations/oban) for the library-level
handler, which is separate from these Trifle App deployment settings.

### SQLite uploads

- `app.sqliteUpload.maxBytes` (int, default: `104857600`) Maps to `TRIFLE_SQLITE_UPLOAD_MAX_BYTES`.
- `app.sqliteUpload.rootPath` (string, default: `/home/app/uploads/sqlite`) Maps to `TRIFLE_SQLITE_UPLOAD_ROOT`.
- Use a path on persistent storage when `persistence.enabled: true`.

### SQLite object storage + cache

- `app.sqliteStorage.backend` (string, default: `local`) Maps to `TRIFLE_SQLITE_STORAGE_BACKEND` (`local` or `s3`).
- `app.sqliteStorage.cacheRoot` (string, default: `/home/app/cache/sqlite`) Maps to `TRIFLE_SQLITE_CACHE_ROOT`.
- `app.sqliteStorage.objectStore.endpoint` (string) Maps to `TRIFLE_SQLITE_OBJECT_STORE_ENDPOINT`.
- `app.sqliteStorage.objectStore.bucket` (string) Maps to `TRIFLE_SQLITE_OBJECT_STORE_BUCKET`.
- `app.sqliteStorage.objectStore.region` (string, default: `us-east-1`) Maps to `TRIFLE_SQLITE_OBJECT_STORE_REGION`.
- `app.sqliteStorage.objectStore.forcePathStyle` (bool, default: `true`) Maps to `TRIFLE_SQLITE_OBJECT_STORE_FORCE_PATH_STYLE`.
- `app.sqliteStorage.objectStore.prefix` (string, default: `sqlite-files`) Maps to `TRIFLE_SQLITE_OBJECT_STORE_PREFIX`.
- `app.sqliteStorage.objectStore.accessKeyId` (string) Maps to `TRIFLE_SQLITE_OBJECT_STORE_ACCESS_KEY_ID` (via chart secret).
- `app.sqliteStorage.objectStore.secretAccessKey` (string) Maps to `TRIFLE_SQLITE_OBJECT_STORE_SECRET_ACCESS_KEY` (via chart secret).

Behavior by backend:
- `local`: uploaded SQLite files are stored under `app.sqliteUpload.rootPath`.
- `s3`: uploaded files are stored in object storage; app pods read through the local cache at `app.sqliteStorage.cacheRoot`.

### Environment overrides

- `app.env` (map) Key-value env vars injected into the app container and jobs.
  - Defaults: `MIX_ENV=prod`, `PHX_SERVER=true`, `LOG_TO_STDOUT=auto`.
  - You can still override `TRIFLE_SQLITE_UPLOAD_MAX_BYTES`, `TRIFLE_SQLITE_UPLOAD_ROOT`, and any `TRIFLE_SQLITE_OBJECT_*` env here if needed.
  - Internal telemetry uses `TRIFLE_OBSERVABILITY_*` and `TRIFLE_TRACES_*`; see [Internal observability](#internal-observability) for defaults, precedence, and storage examples.
  - Set `TRIFLE_CLOUD_EGRESS_IPS` here to show static egress IPs in database connection forms for self-hosted or custom cloud deployments. See [Secure Connections](/trifle-app/databases/secure-connections).
  - Rate limiting, HTTPS enforcement, and the other hardening switches are environment-only; see [Security and rate limiting](#security-and-rate-limiting).

### Security and rate limiting

These options have no dedicated Helm values. Set them through `app.env`.

| Variable | Default | Description |
| --- | --- | --- |
| `RATE_LIMIT_ENABLED` | `true` | Set to `false` to turn all rate limits off. |
| `RATE_LIMIT_CLIENT_IP_HEADER` | *(unset)* | Request header that carries the visitor's IP address when the app runs behind a proxy, for example `x-forwarded-for` or `cf-connecting-ip`. Unset: the address of the TCP connection is used. |
| `RATE_LIMIT_BACKEND` | `ets` | Where rate-limit counters live. `ets` counts on each app pod separately; `redis` shares one count across all pods. See [Rate limits](#rate-limits). |
| `RATE_LIMIT_REDIS_URL` | `REDIS_URL` | Redis used when `RATE_LIMIT_BACKEND=redis`, for example `redis://:password@redis:6379`. |
| `RATE_LIMIT_TRUSTED_PROXIES` | `1` | How many proxies you control sit in front of the app. With a comma-separated header such as `x-forwarded-for`, the entry this many positions from the right is used. |
| `FORCE_SSL` | `false` | Redirect HTTP to HTTPS, send HSTS, and mark cookies `Secure`. Enable when the app is reachable only through a TLS-terminating proxy. The health check path is exempt. |
| `DATABASE_SSL` | `false` | Encrypt the connection to the application's own PostgreSQL database. |
| `DATABASE_SSL_VERIFY` | `true` | Set to `false` to keep encryption but skip certificate verification (self-signed certificates). Only used with `DATABASE_SSL=true`. |
| `ALLOW_PRIVATE_NETWORK_TARGETS` | depends on mode | Whether database sources may point at private or internal addresses. Unset: allowed in `self_hosted` mode, refused in `saas` mode. See [Private address protection](#private-address-protection). |
| `CSP_MODE` | `report_only` | Content-Security-Policy mode: `report_only`, `enforce` or `off`. See [Content Security Policy](#content-security-policy). |
| `CHROME_SANDBOX` | `false` | Keep Chrome's renderer sandbox on for PDF/PNG exports. Most containers cannot start the sandbox, so it is off by default. |

Example:

```yaml
app:
  env:
    FORCE_SSL: "true"
    RATE_LIMIT_CLIENT_IP_HEADER: "x-forwarded-for"
    RATE_LIMIT_TRUSTED_PROXIES: "1"
    DATABASE_SSL: "true"
```

#### Rate limits

Trifle App limits how often sensitive actions can be repeated. Defaults:

| Action | Limit | Counted per |
| --- | --- | --- |
| Browser sign-in | 10 per minute | Client IP |
| Sign-in attempts against one account (browser and API) | 10 per 10 minutes | Email address |
| `POST /api/v1/bootstrap/login` and `/signup` | 10 per minute | Client IP |
| Account registration | 10 per hour | Client IP |
| Password-reset and confirmation emails | 5 per hour | Client IP, and recipient |
| Invitation links | 30 per 10 minutes | Client IP |
| `/api/v1/bootstrap/*` management calls | 120 per minute | API token |
| PDF/PNG/CSV/JSON exports | 20 per minute | User |
| Chat messages | 30 per 5 minutes | User |
| SSO domain verification checks | 30 per minute | User |

Metrics ingestion and queries (`/api/v1/metrics`) are not rate limited.

A limited API request receives `429` with a `retry-after` header; see the
[API overview](/trifle-app/api#rate-limits). In the browser, the person is returned to
the page with a message.

:::callout warn "Set the client IP header behind a proxy"
Behind an ingress controller, load balancer, or CDN, every request appears to come
from the proxy. Without `RATE_LIMIT_CLIENT_IP_HEADER`, all visitors share one
counter, and ten failed sign-ins by anyone block sign-in for everyone for a minute.

- **Ingress or load balancer only**: `x-forwarded-for` with
  `RATE_LIMIT_TRUSTED_PROXIES` set to the number of proxies in front of the app.
- **Cloudflare (proxied DNS)**: `cf-connecting-ip`. It holds a single address that
  Cloudflare sets itself.

Only set the header when clients cannot reach the app directly. Anyone who can
bypass the proxy can send the header themselves and get a fresh counter on every
request. With Cloudflare, restrict the origin to Cloudflare's IP ranges.
:::

By default limits are counted per app pod, so with several replicas a client can
reach up to the limit on each replica. To make every limit exact across replicas,
keep the counters in Redis:

```yaml
app:
  env:
    RATE_LIMIT_BACKEND: "redis"
    RATE_LIMIT_REDIS_URL: "redis://:password@redis:6379"
```

Client addresses and email addresses are hashed before they are used as Redis keys,
and each key expires with its time window. If Redis cannot be reached, the app
counts per pod until it returns; requests are never blocked or failed because of a
Redis outage.

#### Private address protection

Database sources are hosts that people type in and the app then connects to. In
`saas` mode, where organizations do not trust each other, Trifle refuses hosts that
point into the app's own network:

- loopback, private (RFC 1918), link-local and cloud-metadata addresses, and their
  IPv6 equivalents
- single-label names and names ending in `.local`, `.internal`, `.svc` or
  `.cluster.local`

This applies to direct database hosts, SSH bastion hosts, and S3 endpoints for trace
payloads. Tailscale connections are not affected, and neither is the internal
observability database.

In `self_hosted` mode the check is off, because databases normally live next to the
app. Override the default either way with `ALLOW_PRIVATE_NETWORK_TARGETS`:

```yaml
app:
  env:
    # Refuse private database hosts even when self-hosted:
    ALLOW_PRIVATE_NETWORK_TARGETS: "false"
```

In `saas` mode, trace payloads also cannot use local file storage for
organization-owned database sources.

As a second layer, the Helm chart can install an egress NetworkPolicy for the app
pods that blocks private IPv4 ranges at the network level. This also covers most
cases of a host name that resolves to a public address when it is checked and to a
private one when the connection is made.

```yaml
networkPolicy:
  egress:
    enabled: true
    # In-cluster services the app itself needs, by namespace:
    allowNamespaces: ["mongo"]
    # Private addresses outside the cluster, such as a managed PostgreSQL:
    allowCidrs:
      - cidr: 10.20.0.15/32
        ports: [5432]
    # Node-local DNS cache, if your cluster uses one:
    dnsCidrs: ["169.254.20.10/32"]
```

It is off by default. Before enabling it:

- Your cluster needs a network plugin that enforces NetworkPolicy (Calico, Cilium
  and most managed offerings).
- List every private address the app itself uses, or it loses the connection.
  Check the application database and MongoDB first. DNS to resolver pods, the
  public internet and the other pods of the release (bundled PostgreSQL, network
  gateway) are always allowed.
- If the cluster runs a node-local DNS cache, add its address to `dnsCidrs`;
  otherwise name resolution stops.
- Only IPv4 is allowed out. On a dual-stack cluster add IPv6 rules under
  `extraRules`.

A NetworkPolicy cannot filter traffic inside the app pod (its loopback and the
Mongo sidecar) and, on most network plugins, traffic to the node the pod runs on.
Anything you allow-list is reachable as well.

#### Content Security Policy

Browser pages are sent with a Content-Security-Policy. `CSP_MODE` selects how:

| Mode | Behavior |
| --- | --- |
| `report_only` (default) | Nothing is blocked. Browsers report what the full policy would block to `/csp-report`, and the app logs each distinct violation once an hour as `[CSP] would block ...`. A small baseline (`object-src`, `base-uri`, `frame-ancestors`) is enforced. |
| `enforce` | The full policy is enforced. |
| `off` | No policy beyond the framework default. |

Keep the default for now. The full policy allows scripts only from the app, its
two CDNs, and inline scripts carrying a per-request nonce; parts of the interface
(Alpine.js expressions, a few inline event handlers) do not meet it yet and would
stop working under `enforce`.

#### Request size limits

Request bodies are limited to 8 MB. Only the SQLite upload endpoint
(`POST /api/v1/bootstrap/databases`) accepts bodies up to the SQLite upload limit
(`app.sqliteUpload.maxBytes`). Uploads made in the browser are not affected.

### Data retention

- `app.retention.monitorExecutionDays` (int, default: `30`) Maps to
  `MONITOR_EXECUTION_RETENTION_DAYS`. Monitor run history older than this is deleted
  by a daily job. Each monitor's most recent run and most recent successful run are
  always kept, so a report that runs less often than the retention period is not
  sent twice. `0` keeps everything.
- `app.retention.obanJobDays` (int, default: `7`) Maps to `OBAN_JOB_RETENTION_DAYS`.
  How long finished background jobs are kept. They are only useful for debugging,
  and every monitor adds one per minute, so a shorter period keeps the jobs table
  small.

### Registration + deployment mode

- `app.registration.enabled` (bool, default: `true`) Maps to `REGISTRATION_ENABLED`.
- `app.deploymentMode` (string, default: `self_hosted`) Maps to `TRIFLE_DEPLOYMENT_MODE` (`self_hosted` or `saas`).

### Honeybadger

- `app.honeybadger.apiKey` (string) Maps to `HONEYBADGER_API_KEY`.

### AppSignal

- `app.appsignal.enabled` (bool, default: `false`)
- `app.appsignal.otpApp` (string, default: `trifle`) Maps to `APPSIGNAL_OTP_APP`.
- `app.appsignal.appName` (string, default: `Trifle App`) Maps to `APPSIGNAL_APP_NAME`.
- `app.appsignal.appEnv` (string, default: `prod`) Maps to `APPSIGNAL_APP_ENV`.
- `app.appsignal.pushApiKey` (string) Maps to `APPSIGNAL_PUSH_API_KEY`.

### New Relic

- `app.newrelic.enabled` (bool, default: `false`)
- `app.newrelic.appName` (string, default: `Trifle App`) Maps to `NEW_RELIC_APP_NAME`.
- `app.newrelic.appEnv` (string, default: `prod`) Maps to `NEW_RELIC_APP_ENV`.
- `app.newrelic.licenseKey` (string) Maps to `NEW_RELIC_LICENSE_KEY`.

### OpenAI (chat)

- `app.openai.apiKey` (string) Maps to `OPENAI_API_KEY`.
- `app.openai.model` (string, default: `gpt-5`) Maps to `OPENAI_MODEL`.

### Slack

- `app.slack.clientId` (string) Maps to `SLACK_CLIENT_ID`.
- `app.slack.clientSecret` (string) Maps to `SLACK_CLIENT_SECRET`.
- `app.slack.signingSecret` (string) Maps to `SLACK_SIGNING_SECRET`.
- `app.slack.redirectUri` (string) Maps to `SLACK_REDIRECT_URI`.
- `app.slack.scopes` (string, default: `chat:write,chat:write.public,channels:read,groups:read,incoming-webhook`) Maps to `SLACK_SCOPES`.

### Google OAuth (SSO)

- `app.googleOAuth.clientId` (string) Maps to `GOOGLE_OAUTH_CLIENT_ID`.
- `app.googleOAuth.clientSecret` (string) Maps to `GOOGLE_OAUTH_CLIENT_SECRET`.
- `app.googleOAuth.redirectUri` (string) Maps to `GOOGLE_OAUTH_REDIRECT_URI`.

### Mailer

- `app.mailer.adapter` (string, default: `local`) Supported: `local`, `smtp`, `postmark`, `sendgrid`, `mailgun`, `sendinblue`/`brevo`.
- `app.mailer.from.name` (string, default: `Trifle`) Maps to `MAILER_FROM_NAME`.
- `app.mailer.from.email` (string, default: `contact@example.com`) Maps to `MAILER_FROM_EMAIL`.

SMTP:
- `app.mailer.smtp.relay` (string) Maps to `SMTP_RELAY`.
- `app.mailer.smtp.username` (string) Maps to `SMTP_USERNAME` (secret).
- `app.mailer.smtp.password` (string) Maps to `SMTP_PASSWORD` (secret).
- `app.mailer.smtp.port` (int, default: `587`) Maps to `SMTP_PORT`.
- `app.mailer.smtp.auth` (string, default: `if_available`) Maps to `SMTP_AUTH`.
- `app.mailer.smtp.tls` (string, default: `if_available`) Maps to `SMTP_TLS`.
- `app.mailer.smtp.ssl` (bool, default: `false`) Maps to `SMTP_SSL`.
- `app.mailer.smtp.retries` (int, default: `2`) Maps to `SMTP_RETRIES`.

Postmark:
- `app.mailer.postmark.apiKey` (string) Maps to `POSTMARK_API_KEY`.

SendGrid:
- `app.mailer.sendgrid.apiKey` (string) Maps to `SENDGRID_API_KEY`.

Mailgun:
- `app.mailer.mailgun.apiKey` (string) Maps to `MAILGUN_API_KEY`.
- `app.mailer.mailgun.domain` (string) Maps to `MAILGUN_DOMAIN`.
- `app.mailer.mailgun.baseUrl` (string) Maps to `MAILGUN_BASE_URL`.

Sendinblue/Brevo:
- `app.mailer.sendinblue.apiKey` (string) Maps to `SENDINBLUE_API_KEY`.

## Features

- `features.projects.enabled` (bool, default: `false`) Maps to `TRIFLE_PROJECTS_ENABLED`. Enables project-level metrics and Mongo support.

:::callout note "Project sources require Mongo"
- Enable `features.projects.enabled` **and** provide Mongo (sidecar or `app.mongodbUrl`).
- Without this, the UI hides Projects and API ingestion is disabled.
:::

## Initial User

- `initialUser.enabled` (bool, default: `true`) Run the init-user job on install.
- `initialUser.email` (string) Email for the initial user.
- `initialUser.password` (string, default: `password`) Password for the initial user.
- `initialUser.admin` (bool, default: `true`) Make the user an admin.

## Health Checks

- `healthCheck.enabled` (bool, default: `true`) Enable readiness/liveness.
- `healthCheck.path` (string, default: `/api/v1/health`) Health path.
- `healthCheck.initialDelaySeconds` (int, default: `30`)
- `healthCheck.periodSeconds` (int, default: `10`)
- `healthCheck.timeoutSeconds` (int, default: `5`)
- `healthCheck.failureThreshold` (int, default: `3`)

## Persistence (uploads)

- `persistence.enabled` (bool, default: `true`) Enable PVC for uploads.
- `persistence.storageClass` (string) Storage class.
- `persistence.accessMode` (string, default: `ReadWriteOnce`) Access mode.
- `persistence.size` (string, default: `10Gi`) PVC size.
- `persistence.mountPath` (string, default: `/home/app/uploads`) Mount path inside the container.

## PostgreSQL (internal)

- `postgresql.enabled` (bool, default: `true`) Deploy internal Postgres.
- `postgresql.image.repository` (string, default: `postgres`)
- `postgresql.image.tag` (string, default: `17.6`)
- `postgresql.image.pullPolicy` (string, default: `IfNotPresent`)
- `postgresql.auth.username` (string, default: `trifle`)
- `postgresql.auth.password` (string, default: `changeme`)
- `postgresql.auth.database` (string, default: `trifle_prod`)
- `postgresql.auth.existingSecret` (string) Use an existing secret for the password.
- `postgresql.auth.existingSecretPasswordKey` (string, default: `postgres-password`)
- `postgresql.service.port` (int, default: `5432`)
- `postgresql.persistence.enabled` (bool, default: `true`)
- `postgresql.persistence.storageClass` (string)
- `postgresql.persistence.size` (string, default: `20Gi`)
- `postgresql.persistence.accessModes` (list, default: `[ReadWriteOnce]`)
- `postgresql.resources` (map) Resource requests/limits.
- `postgresql.nodeSelector` (map)
- `postgresql.tolerations` (list)
- `postgresql.affinity` (map)

## PostgreSQL (external)

- `externalPostgresql.host` (string)
- `externalPostgresql.port` (int, default: `5432`)
- `externalPostgresql.username` (string)
- `externalPostgresql.password` (string)
- `externalPostgresql.database` (string)
- `externalPostgresql.existingSecret` (string) Use a secret instead of plain password.
- `externalPostgresql.existingSecretPasswordKey` (string)

Set `postgresql.enabled: false` when using external Postgres.

## Mongo (sidecar)

- `mongo.sidecar.enabled` (bool, default: `true`) Run Mongo sidecar (only used when `features.projects.enabled: true`).
- `mongo.image.repository` (string, default: `mongo`)
- `mongo.image.tag` (string, default: `7.0`)
- `mongo.image.pullPolicy` (string, default: `IfNotPresent`)
- `mongo.resources` (map) Resource requests/limits.
- `mongo.persistence.enabled` (bool, default: `false`)
- `mongo.persistence.storageClass` (string)
- `mongo.persistence.size` (string, default: `10Gi`)
- `mongo.persistence.accessModes` (list, default: `[ReadWriteOnce]`)

:::callout note "Secrets and env vars"
- The Helm chart stores secrets (like API keys and passwords) in a Kubernetes Secret and wires them into env vars automatically.
- Anything under `app.env` is injected directly with no extra opinionated logic.
:::

## Tailscale network gateway

Self-hosted defaults set `networkGateway.enabled: false`. SaaS deployments use `values-saas.yaml` to enable one persistent gateway independently of App autoscaling; self-hosted operators can opt in with `networkGateway.enabled: true`. Helm generates and preserves the state encryption key and private server/client certificates unless all three existing Secret references are supplied. GitOps deployments should use existing Secrets. See [Network gateway deployment](/trifle-app/deployment/network-gateway) for routing, values, credential renewal and environment variables.
