# Roles

## Available Roles

| Role | Type | Description |
|------|------|-------------|
| `anon` | Supabase | Unauthenticated users with no JWT. Default for public/pre-login access. |
| `authenticated` | Supabase | Any user with a valid Supabase JWT. Covers all logged-in users. |
| `public` | Supabase | PostgreSQL group role that includes both `anon` and `authenticated`. Policies assigned to `public` apply to all callers. |
| `service_role` | Supabase | Backend-only role used by edge functions. Bypasses RLS entirely. |
| `PROVIDER` | Application | A service provider. Manages their own services, appointments, and invites customers. Stored as `profiles.role = 'PROVIDER'`. |
| `CUSTOMER` | Application | A customer. Books appointments and views providers they've been invited to. Stored as `profiles.role = 'CUSTOMER'`. |
| `admin` | Application (planned) | Privileged user with write access to system-level data. Derived from JWT custom claim (`auth.jwt() ->> 'role' = 'admin'`). Not yet active. |

---

## Role Permissions Overview

### `anon`
- Can read publicly available master/static data.
- Can read and update `customer_invitations` — supports token-based invitation acceptance without login.
- Cannot write any user-specific data.

### `authenticated`
- Can read and write their own data across all user-specific tables.
- Can view a provider's profile only if they have been invited by that provider.
- Cannot access or modify other users' data.

### `service_role`
- Full read/write access to all tables.
- Bypasses all RLS policies.
- Used exclusively by edge functions (`alertbox`, `hooks`) for server-side operations.

### `PROVIDER` (application)
- Can create and manage their own services and appointments.
- Can invite customers and view invitations they sent.
- Cannot access data of other providers.

### `CUSTOMER` (application)
- Can book and view their own appointments.
- Can view the profile of a provider who has invited them.
- Cannot access provider-only features.

### `admin` (planned)
- Intended for write access to `system_parameters` and other admin-only data.
- Not currently enforced — live RLS policies still allow any `authenticated` user to write. Pending JWT claim implementation.

---

## Auth Configuration

### Providers Enabled

Confirmed from live `auth.identities` data:

| Provider    | Type            | Users |
|-------------|-----------------|-------|
| Phone (OTP) | Native Supabase | 32    |
| Google      | OAuth 2.0       | 1     |
| Email       | -               | 0     |

> **Truecaller** is also used for phone login/signup but is handled at the application layer via the `alertbox` and `hooks` edge functions — it is **not** a native Supabase auth provider.

### OTP Settings

- **Delivery method:** SMS via `2factor.in` (primary) or FCM relay (secondary), controlled by `SMS_PROVIDER` env var in the `hooks` edge function
- **Phone format:** E.164 (e.g., `+91XXXXXXXXXX`) — inferred from `preset_phone_otp` logic which strips `+` for comparison
- **OTP expiry:** Not documented — Supabase default applies. The `preset_phone_otp` trigger sets `confirmation_sent_at = NOW() - 2 minutes` to bypass expiry for test phones, implying the live window is at least 2 minutes.
- **OTP length:** Not documented
- **Test OTP:** Configurable via `vault.decrypted_secrets` (`test_otp`, `test_phone_enabled`, `test_phone_number`) — see `docs/system/supabase.md`
- **SMS in local/dev:** Mocked via Slack webhook — real SMS is not sent

### OAuth Configuration

| Provider | Status | Notes |
|----------|--------|-------|
| Google | Active | 1 user confirmed in `auth.identities` |

- **Redirect URLs:** Not documented
- **Google Client ID / Secret:** Configured in Supabase dashboard (not stored in vault or schema)

---

## Used In

### RLS Policies
- `anon` — master/static tables and the `customer_invitations` acceptance flow
- `authenticated` — all user-specific tables (appointments, services, profiles, etc.)
- `public` — tables where both anon and authenticated users need access, with row-level ownership conditions
- `service_role` — bypasses RLS; not targeted by any policy

### Edge Functions
- `service_role` — `alertbox` and `hooks` use `supabaseAdmin` (service role client) for all server-side writes
- `authenticated` — enforced by the internal `auth` middleware in `alertbox` and `credits` for protected routes
- `PROVIDER` / `CUSTOMER` — checked in application logic for booking and invitation flows

### DB Functions
- `auth.uid()` — used in all `SECURITY DEFINER` functions and RLS conditions to identify the current user
- `auth.role()` — used in `system_parameters` write policies (currently checks `= 'authenticated'`)

---

## Notes

- **`PROVIDER` and `CUSTOMER` are not database roles.** They are values of the `profile_role` enum stored in `profiles.role`. Access control is enforced at the application layer, not via PostgreSQL grants.
- **`public` ≠ unauthenticated.** In PostgreSQL, `public` is a group containing all roles. A policy on `public` applies to everyone — the `USING` / `WITH CHECK` clause is what restricts actual row access.
- **`service_role` bypasses RLS.** Any operation via `supabaseAdmin` in edge functions is not subject to RLS policies.
- **`admin` is planned, not live.** Live `system_parameters` policies use `auth.role() = 'authenticated'`, not the intended JWT claim check. Any authenticated user can currently write to that table.
- **Default app role on signup:** `profiles.role` defaults to `CUSTOMER` unless `raw_user_meta_data.role = 'PROVIDER'` is passed at signup.
- **Email provider** is not confirmed as enabled — no users with `email` provider exist in `auth.identities`. May be enabled in dashboard but unused.
- **OTP and OAuth dashboard config** (expiry, redirect URLs, Google credentials) are not queryable from the database — must be verified in the Supabase dashboard.
