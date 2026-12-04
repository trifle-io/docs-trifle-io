---
title: Configure Google SSO
description: Enable Google Workspace SSO.
nav_order: 3
---

# Configure Google SSO

Trifle App supports Google OAuth for organization SSO.

## 1) Create OAuth credentials

- Create an OAuth 2.0 **Web application** in Google Cloud Console.
- Add this redirect URI:

:::tabs
@tab SaaS
```
https://app.trifle.io/auth/google/callback
```

@tab Self-hosted
```
https://<your-host>/auth/google/callback
```
:::

## 2) Set environment variables

```yaml
app:
  googleOAuth:
    clientId: "<GOOGLE_OAUTH_CLIENT_ID>"
    clientSecret: "<GOOGLE_OAUTH_CLIENT_SECRET>"
    redirectUri: "https://<your-host>/auth/google/callback"
```

If `redirectUri` is not set, Trifle builds it from `PHX_HOST` and `PORT`.

## 3) Enable SSO in the UI

- Go to **Organization → SSO**.
- Add allowed domains (e.g. `example.com`).
- Toggle **Enable**.

Only organization owners and admins can manage SSO settings.

## 4) Verify each domain

A newly added domain shows as **Not verified** and does nothing until you prove
that your organization owns it. Verification uses a DNS TXT record.

1. In **Organization → SSO**, find the domain in the **Allowed domains** list. It
   shows the DNS record to create.
2. Add that record at your DNS provider. Some providers want only the part before
   your domain in the name field (`_trifle-verification`).
3. Back in Trifle, choose **Verify** next to the domain.

The record looks like this:

| Field | Value |
| --- | --- |
| Type | `TXT` |
| Name | `_trifle-verification.<your-domain>` |
| Value | `trifle-verification=<token shown in the UI>` |

Check the record from a terminal before choosing Verify:

```sh
dig +short TXT _trifle-verification.example.com
# "trifle-verification=Qm9x..."
```

Once the domain shows **Verified**, Google sign-in works for it. You can remove the
TXT record afterwards; the domain stays verified until you delete it from the list.

:::callout note "What verification changes"
- Only **verified** domains route Google sign-ins to your organization.
- A domain can be verified by one organization. If another organization had added
  the same domain without verifying it, their entry is removed when you verify.
- Public mailbox providers such as `gmail.com` or `outlook.com` cannot be added.
- Editing the domain list keeps existing domains verified. Removing a domain and
  adding it again requires a new verification.
:::

:::callout note "Auto-provisioning"
- Users from verified domains can auto-join when SSO is enabled.
- Existing members can still sign in even if their domain is not listed.
- Auto-join respects your plan's seat limit. When no seat is free, the person sees
  a message asking an administrator to free a seat or upgrade.
- If someone had registered an account with one of your addresses but never
  confirmed the email, the first Google sign-in for that address takes the account
  over: its old password, sessions, and API tokens are discarded.
:::

## Troubleshooting verification

| Symptom | Check |
| --- | --- |
| "The TXT record was not found yet" | DNS changes can take minutes to hours. Confirm with `dig` that the record is visible, and that the name is `_trifle-verification.<domain>`, not the bare domain. |
| Record is visible but verification fails | The value must match exactly, including the `trifle-verification=` prefix. Remove surrounding spaces; quotes added by the DNS provider are fine. |
| "Already verified by another organization" | The domain is in use by a different Trifle organization. Contact support (SaaS) or your administrator (self-hosted). |
| "Too many checks" | Verification attempts are rate limited. Wait a minute and try again. |

:::callout note "Self-hosted URLs"
- For self-hosted, make sure the redirect URI matches your `PHX_HOST` + HTTPS.
- For SaaS, use the `app.trifle.io` URL shown above.
:::

## Example: allowed domains

Typical lists look like:

```
example.com
example.org
partners.example.com
```
