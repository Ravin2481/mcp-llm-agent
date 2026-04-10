# Table: customer_invitations

## Overview
Manages invitations sent by providers to customers via phone number. Tracks invitation status, tokens, and the acceptance flow.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| provider_profile_id | uuid | NOT NULL, FK | — | Profile ID of the inviting provider |
| invited_phone | text | NOT NULL | — | Phone number of the invited customer |
| invited_name | text | nullable | — | Name of the invited customer |
| status | invitation_status | NOT NULL | `'pending'` | `pending`, `accepted`, or `revoked` |
| invitation_token | uuid | NOT NULL, UNIQUE | gen_random_uuid() | Token used to accept the invitation |
| generation_count | integer | NOT NULL | 1 | How many times the invite link has been regenerated |
| is_blocked | boolean | NOT NULL | false | Whether the invitation is blocked |
| accepted_at | timestamptz | nullable | — | Timestamp when invitation was accepted |
| phone_verification_snapshot | jsonb | nullable | — | Snapshot of phone verification state at acceptance |
| created_at | timestamptz | NOT NULL | now() | Record creation timestamp |
| updated_at | timestamptz | NOT NULL | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `customer_invitations_pkey` | PRIMARY | `id` |
| `customer_invitations_invitation_token_key` | UNIQUE | `invitation_token` |
| `idx_customer_invitations_invited_phone` | Index | `invited_phone` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `provider_profile_id` | `customer_invitations_provider_profile_id_fkey` | `profiles.id` | CASCADE |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Anon can read customer invitations | `anon` | SELECT | `true` |
| Providers can view their own customer invitations | `authenticated` | SELECT | `provider_profile_id IN (SELECT id FROM profiles WHERE user_id = auth.uid())` |
| Invited customers can view invitations sent to them | `authenticated` | SELECT | `invited_phone = (SELECT phone FROM profiles WHERE user_id = auth.uid())` |
| Users can view their own customer invitations | `authenticated` | SELECT | `provider_profile_id = get_my_profile_id() OR (invited_phone IS NOT NULL AND invited_phone = get_my_phone())` |
| Users can create their own customer invitations | `authenticated` | INSERT | `provider_profile_id = get_my_profile_id()` |
| Anon can update customer invitations | `anon` | UPDATE | `true` (USING and WITH CHECK) |
| Users can update their own customer invitations | `authenticated` | UPDATE | `provider_profile_id = get_my_profile_id()` |
| Users can delete their own customer invitations | `authenticated` | DELETE | `provider_profile_id = get_my_profile_id()` |

> Multiple SELECT policies exist and are evaluated with OR logic (permissive). The `anon` UPDATE is intentional — supports token-based acceptance before the customer is logged in.

## Dependencies

- **Triggers:** None
- **DB Functions:**
  - `get_my_profile_id()` — used in provider INSERT/UPDATE/DELETE policies
  - `get_my_phone()` — used in combined authenticated SELECT policy
- **Edge Functions:** `alertbox` — provider sends/manages invitations; token-based acceptance flow

## Usage in Application
- Provider invites a customer by phone number
- Customer receives an invite link (SMS/deep link) and accepts it without needing to log in first
- Post-acceptance, customer can view the provider profile and book appointments

## Notes
- `invitation_token` is the sole access control mechanism for unauthenticated acceptance.
- `generation_count` increments each time the provider regenerates the invite link.
- `phone_verification_snapshot` JSONB structure at acceptance: `{ "is_verified": true, "verified_at": "<epoch_ms>" }`.
- `anon` SELECT exposes all invitation rows — access to sensitive fields (`invited_phone`, `invited_name`) is unrestricted for unauthenticated callers.
