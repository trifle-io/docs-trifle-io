---
title: Secure Connections
description: Choose how Trifle App reaches private database sources.
nav_order: 1
---

# Secure Connections

Trifle App supports several ways to reach database sources. Pick the smallest connection surface that works for your deployment.

:::callout note "Rule of thumb"
- **Self-hosted, same cluster/VPC**: use direct connection.
- **Trifle Cloud with a public firewall**: use direct connection plus IP allowlist.
- **Private network with a bastion**: use SSH tunnel.
- **No inbound network path, multiple clusters, or stronger isolation**: use Tailscale.
:::

## Options at a glance

| Option | Best for | Inbound access required? | Operational shape |
| --- | --- | --- | --- |
| Direct | Self-hosted Trifle App near the database | No, if already on the same private network | Trifle App connects to the database host directly. |
| Direct + IP allowlist | Trifle Cloud to a database with a controlled public endpoint | Yes, from Trifle Cloud egress IPs | Add Trifle egress IPs to the database firewall or security group. |
| SSH tunnel | Private database behind a bastion host | Yes, SSH to the bastion | Trifle App opens an SSH tunnel, then connects to the private database through it. |
| Tailscale | Databases and storage in a private tailnet | No public database endpoint | Trifle enrolls a device in your tailnet and streams requests through its shared gateway. |

## Direct connection

Use direct connection when Trifle App can already resolve and reach the database host.

This is usually the right choice for:

- Self-hosted Trifle App and database in the same Kubernetes cluster.
- Self-hosted Trifle App and database in the same VPC or private network.
- Development and staging environments where the database is intentionally reachable.

When creating or editing a database source, set **Connection Method** to **Direct + IP allowlist** and enter the normal database host, port, database name, and credentials. If Trifle App already runs on the same private network as the database, no allowlist step is needed.

:::callout note "Trifle Cloud accepts public hosts only"
On Trifle Cloud, a direct connection must use a public address. Hosts that point
into a private or internal network are rejected when you save the source, with
"must be a public host":

- private, loopback, link-local and metadata addresses (`10.x`, `172.16–31.x`,
  `192.168.x`, `127.x`, `169.254.x`, and IPv6 equivalents)
- names without a dot, and names ending in `.local`, `.internal`, `.svc` or
  `.cluster.local`

The same rule applies to the **Bastion Host** of an SSH tunnel and to the S3
endpoint for trace payloads.

A direct **MongoDB** source on Trifle Cloud talks only to the host you enter and
does not discover other replica-set members. Enter a mongos or the primary; if the
primary changes, update the source. To reach a private network from Trifle Cloud, use an
SSH tunnel through a publicly reachable bastion, or [Tailscale](#tailscale).

Self-hosted deployments allow private hosts by default. Operators can change this
with `ALLOW_PRIVATE_NETWORK_TARGETS`; see
[Private address protection](/trifle-app/deployment/configuration#private-address-protection).
:::

:::callout warn "Avoid public-by-default databases"
Direct does not mean unauthenticated. Keep database authentication, TLS, firewall rules, and least-privilege database users in place.
:::

## Direct + IP allowlist

Use IP allowlisting when Trifle Cloud needs to connect to a database endpoint that is reachable from the internet but protected by a firewall, cloud security group, or database access list.

Flow:

1. In Trifle App, open the database form and choose **Direct + IP allowlist**.
2. Copy the Trifle Cloud egress IPs shown in the form.
3. Add those IPs to your database firewall, security group, or provider access list.
4. Save the database source and test the connection.

If the form says static egress IPs are not configured, the current deployment cannot show a fixed allowlist. For self-hosted deployments, set `TRIFLE_CLOUD_EGRESS_IPS` in the app environment if you want the UI to display your own egress addresses.

Example:

```sh
TRIFLE_CLOUD_EGRESS_IPS="203.0.113.10,203.0.113.11"
```

## SSH tunnel

Use an SSH tunnel when the database is private but a bastion host is intentionally reachable from Trifle.

The tunnel keeps the database itself off the public internet. Trifle connects to the bastion over SSH, then opens a local tunnel to the database host and port you configured.

Required fields:

| Field | Meaning |
| --- | --- |
| Bastion Host | Public or private hostname of the SSH bastion. |
| Bastion Port | SSH port. Defaults to `22`. |
| SSH Username | User Trifle should authenticate as on the bastion. |
| Trifle Public Key | Add this generated key to the bastion user's `authorized_keys`. |
| Host Key Fingerprint | Expected bastion host key fingerprint, such as `SHA256:...`. |

Recommended bastion setup:

- Create a dedicated SSH user for Trifle.
- Restrict that user to port forwarding where possible.
- Allow forwarding only to the database hosts and ports Trifle needs.
- Pin the bastion host key fingerprint in Trifle.
- Rotate the key if access is no longer needed.

## Tailscale

Trifle connects directly to database protocols through a shared network gateway. Each named organization connection has its own Tailscale device identity. Customers do not run a separate Trifle gateway container. You need Tailscale on the destination host, or an approved subnet router for services such as managed databases.

### Add a connection

1. In Tailscale, create a dedicated tag for Trifle and grant it access to only the database and storage ports you need.
2. Generate a tagged **auth key** with ephemeral mode off. A single-use, preapproved key is suitable. See [Tailscale auth keys](https://tailscale.com/docs/features/access-control/auth-keys).
3. Open **Organization → Connections**, enter a name and paste the `tskey-auth-*` key. Owners and admins can manage connections.
4. Approve the device in Tailscale if required. Use **Refresh status** to check immediately. Background health checks also finish enrollment and clear the saved key after the device connects.
5. Edit the database source, choose **Tailscale**, select the connection and enter the destination's Tailscale IP or MagicDNS hostname and normal database credentials.

An API access token is a management credential; it cannot join a tailnet. You can generate an auth key through the Tailscale API and supply the resulting key to Trifle. Browser OAuth enrollment is not part of this version.

### Addresses and supported sources

PostgreSQL, MySQL, MongoDB and Redis Stats sources work through the gateway. PostgreSQL and MongoDB trace indexes use the same database connection. For private S3/MinIO payloads and attachments, choose the separate **Storage network** in the Traces section and provide its explicit HTTP(S) endpoint. Public S3 may keep **Direct / public** even when the index is private.

Use a Tailscale peer IP, MagicDNS hostname, or a literal IP behind an approved subnet router. Custom/split DNS names and exit-node routes are unsupported. Identical addresses in different organizations stay separate. MongoDB uses one configured endpoint; replica-set/SRV discovery and automatic topology failover are unsupported, as are Redis Cluster/Sentinel. Database TLS continues to verify the original hostname. Private S3 retains its hostname, TLS verification and request signing.

Filesystem payloads and SQLite remain local to the App. A Tailscale connection does not make a remote directory available.

### Disconnect and reauthorize

**Disconnect** stops active streams and prevents further connections. Remove the old Trifle device in the Tailscale admin console as well. **Reauthorize** enrolls a new device with a fresh auth key. A connection can only be deleted after its database and storage sources are reassigned.

### Self-hosted deployment

Enable the shared gateway and configure App-to-gateway mutual TLS. The gateway needs durable encrypted state and runs as one replica; App replicas can scale independently. See [Network gateway deployment](/trifle-app/deployment/network-gateway).

### Upgrade from Private Connector

Private Connector has been retired. Upgrades preserve database sources and credentials, but mark former connector sources as requiring setup. Choose and test a connection explicitly to restore access. Old connector tokens and jobs are removed, old endpoints return HTTP 410, and old customer connector containers should be stopped. This migration cannot be rolled back without a database backup.

### Troubleshooting

| Symptom | Check |
| --- | --- |
| Enrollment pending | Auth key validity, gateway outbound connectivity and Tailscale device approval/signing. |
| Connected but queries fail | Grants for the destination port, approved subnet routes, database listener and credentials. |
| "must be a public host" when saving | A direct or SSH host points at a private address while private targets are not allowed. Use Tailscale, or see [Private address protection](/trifle-app/deployment/configuration#private-address-protection). |
| Hostname cannot be reached | Use a MagicDNS peer name or the subnet destination's literal IP; custom DNS is unsupported. |
| TLS failure | Certificate trust and original hostname; the gateway does not disable verification. |
| Gateway unavailable | Self-hosted gateway URL, certificates, state key, persistent volume and service health. |
| Slow requests | Database execution time and Tailscale direct versus relay connectivity. Query traffic has no polling interval. |
