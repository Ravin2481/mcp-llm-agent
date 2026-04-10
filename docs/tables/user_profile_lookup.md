# Table: user_profile_lookup

## Overview
Lightweight lookup table mapping `auth.users` IDs to their profile ID and phone number. Enables fast identity resolution without joining the full `profiles` table.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| user_id | uuid | PRIMARY KEY, FK | — | Auth user ID |
| profile_id | uuid | NOT NULL | — | Corresponding profile ID |
| phone | text | nullable | — | User's phone number |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `user_profile_lookup_pkey` | PRIMARY | `user_id` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `user_id` | — (auth schema) | `auth.users.id` | — |

> `profile_id` has no FK constraint to `profiles.id` — consistency is managed at the trigger level.

## RLS Policies

RLS is **DISABLED** on this table.

> Access is secured by the fact that `get_my_profile_id()` and `get_my_phone()` are `SECURITY DEFINER` functions — clients query through these functions, not directly against this table.

## Dependencies

- **Triggers:** `sync_profile_to_user_profile_lookup` (AFTER INSERT/UPDATE/DELETE on `profiles`) → `sync_user_profile_lookup()`
- **DB Functions (read this table):**
  - `get_my_profile_id()` — returns `profile_id` for the current user (used in most RLS policies)
  - `get_my_phone()` — returns `phone` for the current user (used in `customer_invitations` RLS)
  - `get_invitation_with_provider()` — reads `profile_id` and `phone` for access control
- **Edge Functions:** None — treat as read-only

## Usage in Application
- Fast `profile_id` resolution from `user_id` (called on every authenticated request via RLS)
- Phone-based lookups without hitting the full `profiles` table

## Notes
- Written exclusively by the `sync_profile_to_user_profile_lookup` trigger. Do not write directly.
- RLS is confirmed DISABLED — do not enable without verifying SECURITY DEFINER functions still work.
- Upsert uses `ON CONFLICT (user_id) DO UPDATE` — safe to re-run.
- No FK on `profile_id` → `profiles.id` is intentional; consistency is trigger-managed.
