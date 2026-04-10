# Table: user_subscriptions

## Overview
Records active and historical subscription purchases per user. Stores platform-specific payment identifiers, subscription period, payment state, and rollover credit state.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| user_id | uuid | NOT NULL, FK | — | Auth user who purchased the subscription |
| subscription_id | uuid | NOT NULL, FK | — | Linked subscription plan |
| platform | varchar | NOT NULL | — | `google` or `apple` |
| purchase_token | varchar | UNIQUE, nullable | — | Google Play purchase token |
| order_id | varchar | nullable | — | Platform order ID |
| receipt_data | text | nullable | — | Apple receipt data (base64) |
| original_transaction_id | varchar | UNIQUE, nullable | — | Apple original transaction ID |
| transaction_id | varchar | nullable | — | Platform transaction ID |
| subscription_start_at | timestamptz | NOT NULL | — | Start of the subscription period |
| subscription_end_at | timestamptz | NOT NULL | — | End of the subscription period |
| is_active | boolean | nullable | true | Whether this subscription is currently active |
| payment_state | payment_state | nullable | — | `PENDING`, `PAID`, or `FREE_TRIAL` |
| rollover_credits_left | integer | nullable | 0 | Remaining rollover credits from previous cycle |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `user_subscriptions_pkey` | PRIMARY | `id` |
| `idx_user_subscriptions_purchase_token_unique` | UNIQUE | `purchase_token` |
| `idx_user_subscriptions_original_transaction_id_unique` | UNIQUE | `original_transaction_id` |
| `idx_user_subscriptions_user_id` | Index | `user_id` |
| `idx_user_subscriptions_user_active` | Index | `user_id, is_active` |
| `idx_user_subscriptions_subscription_id` | Index | `subscription_id` |
| `idx_user_subscriptions_is_active` | Index | `is_active` |
| `idx_user_subscriptions_platform` | Index | `platform` |
| `idx_user_subscriptions_purchase_token` | Index | `purchase_token` |
| `idx_user_subscriptions_original_transaction_id` | Index | `original_transaction_id` |
| `idx_user_subscriptions_transaction_id` | Index | `transaction_id` |
| `idx_user_subscriptions_subscription_start_at` | Index | `subscription_start_at` |
| `idx_user_subscriptions_subscription_end_at` | Index | `subscription_end_at` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `user_id` | — (auth schema) | `auth.users.id` | — |
| `subscription_id` | `user_subscriptions_subscription_id_fkey` | `subscription_plans.id` | RESTRICT |

Referenced by: `credits.subscription_id` → ON DELETE SET NULL

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Users can view their own subscriptions | `public` | SELECT | `user_id = (SELECT auth.uid())` |
| Users can create their own subscriptions | `public` | INSERT | `user_id = (SELECT auth.uid())` |
| Users can update their own subscriptions | `public` | UPDATE | `user_id = (SELECT auth.uid())` |
| *(none)* | — | DELETE | No policy — subscription history is retained |

## Dependencies

- **Triggers:** `update_user_subscriptions_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None — policies use `auth.uid()` directly
- **Edge Functions:**
  - `alertbox` — subscription purchase initiation and client-side status updates
  - `hooks` — Google Play RTDN and Apple App Store Server Notifications (renewal, cancellation, payment state changes)

## Usage in Application
- In-app purchase flow (Google Play / App Store)
- Displaying active subscription status
- Credit allocation on subscription activation or renewal

## Notes
- Multiple rows can exist per user — `is_active` flags the current active subscription.
- `purchase_token` (Google) and `original_transaction_id` (Apple) are both UNIQUE — enforces no duplicate purchases.
- Platform constraints: `platform IN ('google', 'apple')`. If `google`: `purchase_token` + `order_id` required. If `apple`: `receipt_data` + `original_transaction_id` required.
- Cannot delete a `subscription_plans` row while subscriptions reference it (RESTRICT).
