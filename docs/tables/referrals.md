# Table: referrals

## Overview
Records referral relationships between users — tracks who referred whom and via which referral code. Immutable once created.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| referral_code_id | uuid | NOT NULL, FK | — | The referral code used |
| referrer | uuid | NOT NULL, FK | — | Auth user who sent the referral |
| referred | uuid | NOT NULL, FK | — | Auth user who was referred |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `referrals_pkey` | PRIMARY | `id` |
| `idx_referrals_referrer` | Index | `referrer` |
| `idx_referrals_referred` | Index | `referred` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `referral_code_id` | `referrals_referral_code_id_fkey` | `user_referral_codes.id` | CASCADE |
| `referrer` | — (auth schema) | `auth.users.id` | — |
| `referred` | — (auth schema) | `auth.users.id` | — |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Users can view their own referrals | `public` | SELECT | `referrer = (SELECT auth.uid()) OR referred = (SELECT auth.uid())` |
| Authenticated users can create referrals | `public` | INSERT | `referrer = (SELECT auth.uid())` |
| *(none)* | — | UPDATE | No policy |
| *(none)* | — | DELETE | No policy |

## Dependencies

- **Triggers:** `update_referrals_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None — policies use `auth.uid()` directly
- **Edge Functions:** `alertbox` — referral submission during signup flow

## Usage in Application
- Referral tracking on user signup
- Displaying referral history to the user
- Triggering referral rewards or credits

## Notes
- No UPDATE or DELETE policies — referral records are immutable once created.
- Both the referrer and referred user can view the referral record.
- Deleting a `user_referral_codes` row cascades to delete its associated referral records.
