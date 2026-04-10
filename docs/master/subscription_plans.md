# Table: subscription_plans

## Overview
Defines available subscription tiers. Each plan specifies pricing, platform identifiers (Google/Apple), duration, and credit allocation rules including rollover behaviour. Global static data.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| title | varchar(255) | NOT NULL | — | Display name of the plan |
| mode | subscription_platform_mode | NOT NULL | — | `google` or `apple` |
| amount | numeric(10,2) | NOT NULL | — | Price of the plan |
| currency | varchar(255) | NOT NULL | `'INR'` | Currency code (`INR` or `USD`) |
| google_plan_id | varchar(255) | UNIQUE, nullable | — | Google Play subscription product ID |
| apple_plan_id | varchar(255) | UNIQUE, nullable | — | App Store subscription product ID |
| is_display | boolean | nullable | true | Controls visibility to users via RLS |
| duration_days | integer | NOT NULL | — | Subscription validity in days |
| credits | integer | nullable | 0 | Credits granted per billing cycle |
| allow_rollover | boolean | nullable | false | Whether unused credits roll over |
| rollover_expiry_strategy | rollover_expiry_strategy | nullable | `'noExpiry'` | `noExpiry` or `NextCycleOnly` |
| max_rollover_credits_per_cycle | integer | nullable | — | Cap on credits that can roll over per cycle |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `subscription_plans_pkey` | PRIMARY | `id` |
| `idx_subscription_plans_google_plan_id_unique` | UNIQUE | `google_plan_id` |
| `idx_subscription_plans_apple_plan_id_unique` | UNIQUE | `apple_plan_id` |
| `idx_subscription_plans_is_display` | Index | `is_display` |
| `idx_subscription_plans_mode` | Index | `mode` |
| `idx_subscription_plans_mode_display` | Index | `mode, is_display` |
| `idx_subscription_plans_google_plan_id` | Index | `google_plan_id` |
| `idx_subscription_plans_apple_plan_id` | Index | `apple_plan_id` |

## Relationships

No outgoing foreign keys. Referenced by:

| Table | Column | Constraint Name | On Delete |
|-------|--------|----------------|-----------|
| `user_subscriptions` | `subscription_id` | `user_subscriptions_subscription_id_fkey` | RESTRICT |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Anyone can view active subscription plans | `public` | SELECT | `is_display = true` |
| *(none)* | — | INSERT / UPDATE / DELETE | No policies — admin/migrations only |

## Dependencies

- **Triggers:** `update_subscription_plans_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None
- **Edge Functions:** None — managed via migrations or admin interface only

## Usage in Application
- Subscription/pricing screen in the app
- In-app purchase flows on Android (Google) and iOS (Apple)
- Drives credit allocation logic on subscription creation or renewal

## Notes
- Only plans where `is_display = true` are visible to clients via RLS.
- `google_plan_id` and `apple_plan_id` must match product IDs registered in Google Play Console / App Store Connect.
- Constraint `check_platform_ids_match_mode`: if `mode = 'google'` then `google_plan_id` NOT NULL; if `mode = 'apple'` then `apple_plan_id` NOT NULL.
- Cannot be deleted while `user_subscriptions` rows reference it (RESTRICT).
- Default currency is `INR`; constraint allows `INR` or `USD` only.
