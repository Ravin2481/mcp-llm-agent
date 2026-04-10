# Supabase System Overview

## Extensions

Installed extensions only (others are available but not enabled):

| Extension | Schema | Purpose |
|-----------|--------|---------|
| `plpgsql` | pg_catalog | PL/pgSQL procedural language — required for all stored functions and triggers |
| `pgcrypto` | extensions | Cryptographic functions — used for secure token/hash generation (`sha224` in OTP preset) |
| `uuid-ossp` | extensions | UUID generation (`gen_random_uuid()` alternative) |
| `pg_stat_statements` | extensions | Tracks query execution statistics for performance monitoring |
| `pg_graphql` | graphql | Exposes the database schema as a GraphQL API (Supabase built-in) |
| `supabase_vault` | vault | Encrypted secret storage — actively used by `preset_phone_otp` trigger for test OTP config |
| `pgmq` | pgmq | Lightweight Postgres-native message queue — installed, currently unused |
| `pg_cron` | pg_catalog | PostgreSQL job scheduler — installed, no active jobs defined |

---

## Storage

| Bucket | Visibility | Purpose |
|--------|-----------|---------|
| `Master_Category` | Public | Stores category icons/images for `master_categories`. No file size limit or MIME type restriction configured. |

---

## Scheduled Jobs

None — `pg_cron` is installed but no jobs are currently defined.

---

## Integrations

| Service | Purpose |
|---------|---------|
| Google Play API | Purchase token verification for Android subscriptions; receives Real-time Developer Notifications (RTDN) for subscription lifecycle events |
| Apple App Store API | Receipt verification for iOS subscriptions; receives App Store Server Notifications (v2 JWT) for subscription lifecycle events |
| Razorpay | One-time payment orders and recurring subscription creation; receives payment/subscription webhooks (HMAC-verified) |
| Truecaller | OAuth-based phone login/signup and call-based phone verification |
| 2factor.in | Production SMS OTP delivery (primary SMS provider) |
| Firebase Cloud Messaging (FCM) | Push notifications to registered device tokens; secondary SMS relay in some environments |
| Sentry | Error tracking across all edge functions (active when `SENTRY_DSN` is set and `ENVIRONMENT != local`) |
| Slack | OTP mock relay — in local/development environments, OTP payloads are posted to a Slack webhook instead of sending real SMS |

---

## Vault Secrets

Used by the `preset_phone_otp` trigger function (read from `vault.decrypted_secrets`):

- `test_phone_enabled` — flag (`'true'` / `'false'`) to activate test OTP mode
- `test_phone_number` — JSON array or comma-separated list of test phone numbers
- `test_otp` — the preset OTP code injected for test phones (default fallback: `240693`)

---

## Table Creation Order

Ordered by FK dependency for safe migration. `auth.users` is managed by Supabase Auth and always exists before public tables.

1. `master_categories` — no FK dependencies
2. `subscription_plans` — no FK dependencies
3. `system_parameters` — no FK dependencies
4. `master_services` → depends on `master_categories`
5. `profiles` → depends on `master_categories`; `auth.users` FK is auth-managed
6. `user_profile_lookup` → depends on `auth.users` (auth-managed); `profile_id` is a logical ref (no FK constraint to `profiles`)
7. `user_referral_codes` → depends on `auth.users` (auth-managed)
8. `services` → depends on `profiles`, `master_services`, `master_categories`
9. `customer_invitations` → depends on `profiles`
10. `referrals` → depends on `user_referral_codes`, `auth.users` (auth-managed)
11. `appointments` → depends on `profiles`, `master_services`
12. `user_subscriptions` → depends on `subscription_plans`, `auth.users` (auth-managed)
13. `credits` → depends on `user_subscriptions`, `auth.users` (auth-managed)
14. `device_tokens` → depends on `auth.users` (auth-managed)
15. `app_reviews` → depends on `auth.users` (auth-managed)
16. `payment_history` **(pending)** — referenced by `hooks` edge function; schema not yet documented
17. `team_members` **(pending)** — referenced by `hooks` edge function; schema not yet documented

> After creating tables, deploy in this order: enums → tables → indexes → functions → triggers → RLS policies → storage policies.

---

## System Behavior

- **Dual credit storage:** User credit balance is stored in two places — the `credits` table (append-only ledger for history) and `auth.users.user_metadata.credits` (live balance for fast reads). Both must stay in sync; edge functions handle this.

- **Credit gate flag:** All credit check/deduct/add operations are skipped entirely when the `CREDIT_ENABLED` environment variable is `false`. The handler still runs — only DB writes are skipped.

- **Profile creation is trigger-only:** No INSERT RLS policy on `profiles`. New profiles are created exclusively by `on_auth_user_created_profile` / `on_auth_user_confirmed_profile` triggers on `auth.users`.

- **`user_profile_lookup` is trigger-maintained:** RLS is disabled on this table. Written exclusively by `sync_profile_to_user_profile_lookup` trigger. All application code must treat it as read-only.

- **`updated_at` on `profiles` and `appointments` has no trigger:** Unlike all other tables, these two require the application to set `updated_at` manually on every UPDATE.

- **Edge functions bypass RLS via `service_role`:** `alertbox` and `hooks` use a `supabaseAdmin` client (service role key) for all server-side writes, bypassing all RLS policies entirely.

- **`alertbox` JWT verification is disabled at gateway level:** `verify_jwt: false`. Authentication is enforced internally via an `auth` middleware on protected routes.

- **Anonymous users can UPDATE `customer_invitations`:** Intentional — supports token-based invitation acceptance before the customer logs in. The `invitation_token` UUID is the access control mechanism.

- **SMS OTP is fire-and-forget:** In `hooks/send-sms`, the SMS send is not awaited. Returns HTTP 200 immediately to stay within Supabase's 5-second auth hook timeout.

- **Webhook endpoints always return HTTP 200:** All external webhook routes (`hooks/razorpay`, `hooks/google`, `hooks/apple`) return 200 even on business logic errors to prevent retry storms.

- **Referral codes are auto-generated on signup:** Created exclusively by `on_auth_user_created_referral_code` / `on_auth_user_confirmed_referral_code` triggers. No edge function or client should INSERT into `user_referral_codes`.

- **`sync_profile_to_user_profile_lookup` is column-filtered:** Only fires on UPDATE when `user_id`, `id`, or `phone` changes — not on every profile update.

---

## Notes

- **`system_parameters` write access is incorrectly open:** Live RLS policies use `auth.role() = 'authenticated'` (any logged-in user can write). The intended `auth.jwt() ->> 'role' = 'admin'` JWT claim check is not yet enforced.
- **`payment_history` and `team_members` tables are undocumented** — referenced by the `hooks` edge function but schema is unknown. These must be documented before a full migration can be performed.
- **`pgmq` and `pg_cron` are provisioned but unused** — likely reserved for future background job infrastructure.
- **Enum types must be created before tables** — all custom enums (`profile_role`, `appointment_status`, `invitation_status`, `credit_category_enum`, `credit_transaction_type_enum`, `payment_state`, `platform_enum`, `app_platform_enum`, `subscription_platform_mode`, `rollover_expiry_strategy`, `system_parameter_category`) must exist before any table that references them.
