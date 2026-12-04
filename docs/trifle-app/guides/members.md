---
title: Manage Members and Roles
description: Invite people, assign roles, and understand what happens when access changes.
nav_order: 5
---

# Manage Members and Roles

Members are managed in **Organization → Users**. This page covers roles, invitations,
seat limits, and what Trifle does when someone's access changes.

## Roles

| Role | Can do |
| --- | --- |
| **Owner** | Everything, including granting or removing the owner role, and creating database sources. |
| **Admin** | Invite and remove members, change roles between member and admin, manage tokens, SSO, connections, billing, and project settings. |
| **Member** | Use sources, dashboards, and monitors they have access to. |

The owner role sits above admin:

- Only an owner can invite someone as owner, promote someone to owner, change an
  owner's role, or remove an owner.
- An organization always keeps at least one owner.
- Nobody can change their own role or remove themselves.

## Invite someone

1. Go to **Organization → Users** and choose **Invite**.
2. Enter the email address and pick a role.
3. The person receives an email with a link that is valid for 3 days.

Things to know:

- **The link works only for the invited email address.** The person must sign in
  (or register) with that exact address. If they use a different account, they see
  "This invitation was sent to a different email address."
- **Re-sending** an invitation issues a new link and makes the previous one stop
  working.
- Only owners and admins can send, re-send, or cancel invitations.
- Opening invitation links is rate limited to slow down guessing.

## Seat limits

On plans with a seat limit:

- Every member takes a seat, and so does every **pending** invitation.
- When all seats are taken, new invitations are refused. Cancel a pending
  invitation, remove a member, or upgrade the plan to free a seat.
- Accepting an invitation and joining through Google SSO are also checked, so an
  organization cannot go over its limit.

Self-hosted deployments have no seat limit.

## Remove a member

Removing a member ends their access immediately:

- Their open sessions are disconnected.
- **API tokens they created in the organization are revoked.**

:::callout warn "Check tokens before removing someone"
If a service sends metrics with a token that person created, it stops working when
they are removed. Before removing someone, look at **Organization → Tokens**, and
recreate any token still in use under an account that is staying.
:::

## Role changes

Changing someone's role takes effect at once. Their open pages reconnect so the new
permissions apply without waiting for them to sign in again.

## Password changes

When someone changes or resets their password, Trifle signs them out everywhere,
and also ends CLI logins (`trifle auth login`) and every token of theirs that has
**Organization management** (shown with a "Manages organization" badge under
**Organization → Tokens**). Tokens that only send or read metrics keep working.

New passwords must be at least 12 characters. Existing shorter passwords keep
working until they are changed.
