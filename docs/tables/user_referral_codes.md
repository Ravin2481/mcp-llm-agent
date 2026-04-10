# Table: user_referral_codes

## Overview
Stores one unique referral code per user, generated automatically at signup. Used to track referrals when a new user signs up via a shared code.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| user_id | uuid | NOT NULL, FK, UNIQUE | — | Auth user this code belongs to (one per user) |
| referral_code | varchar | NOT NULL, UNIQUE | — | The unique referral code string |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `user_referral_codes_pkey` | PRIMARY | `id` |
| `user_referral_codes_user_id_key` | UNIQUE | `user_id` |
| `user_referral_codes_referral_code_key` | UNIQUE | `referral_code` |
| `idx_user_referral_codes_user_id` | Index | `user_id` |
| `idx_user_referral_codes_referral_code` | Index | `referral_code` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `user_id` | — (auth schema) | `auth.users.id` | — |

Referenced by: `referrals.referral_code_id` → ON DELETE CASCADE

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Users can view their own referral code | `public` | SELECT | `user_id = (SELECT auth.uid())` |
| *(none)* | — | INSERT | No policy — created via trigger only |
| *(none)* | — | UPDATE | No policy |
| *(none)* | — | DELETE | No policy |

## Dependencies

- **Triggers:**
  - `on_auth_user_created_referral_code` (AFTER INSERT on `auth.users`) → `handle_new_user_referral_code()`
  - `on_auth_user_confirmed_referral_code` (AFTER UPDATE on `auth.users`) → `handle_new_user_referral_code()`
  - `update_user_referral_codes_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None — SELECT policy uses `auth.uid()` directly
- **Edge Functions:** None — codes are created exclusively via auth triggers

## Usage in Application
- Displaying a user's referral code for sharing
- Referral code lookup during signup when a new user enters a code

## Notes
- No INSERT policy — code generation is handled server-side by auth trigger only. Do not insert directly.
- `referral_code` is 7 characters from `[1-9a-zA-Z]` (no `0` or `O`), globally unique.
- One code per user enforced by UNIQUE on `user_id`.
- Idempotent — trigger checks for an existing code before inserting.
