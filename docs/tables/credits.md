# Table: credits

## Overview
Append-only credit ledger. Each row represents a single credit event (allocation or deduction) per user.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| user_id | uuid | NOT NULL, FK | — | Auth user this credit entry belongs to |
| subscription_id | uuid | nullable, FK | — | Subscription that generated this credit entry |
| credits | integer | NOT NULL | — | Total credits in this transaction (non-zero) |
| remaining_credits | integer | NOT NULL | — | Credits remaining from this entry after deductions (≥ 0) |
| rollover_credit | integer | nullable | 0 | Rolled-over credits carried from previous cycle |
| category | credit_category_enum | NOT NULL | — | `PURCHASE` or `SUBSCRIPTION` |
| transaction_type | credit_transaction_type_enum | NOT NULL | — | `CREDIT` or `DEBIT` |
| reason | text | nullable | — | Human-readable reason for the transaction |
| expiry_date | timestamptz | nullable | — | When these credits expire |
| createdby | uuid | nullable, FK | — | Auth user who created the record |
| updatedby | uuid | nullable, FK | — | Auth user who last updated the record |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `credits_pkey` | PRIMARY | `id` |
| `idx_credits_user_created` | Index | `user_id, created_at` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `user_id` | — (auth schema) | `auth.users.id` | — |
| `subscription_id` | `credits_subscription_id_fkey` | `user_subscriptions.id` | SET NULL |
| `createdby` | — (auth schema) | `auth.users.id` | — |
| `updatedby` | — (auth schema) | `auth.users.id` | — |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Users can view their own credits | `public` | SELECT | `user_id = (SELECT auth.uid())` |
| *(none)* | — | INSERT | No policy — server-side only |
| *(none)* | — | UPDATE | No policy — server-side only |
| *(none)* | — | DELETE | No policy — server-side only |

## Dependencies

- **Triggers:** `update_credits_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None — SELECT policy uses `auth.uid()` directly
- **Edge Functions:**
  - `credits` — all credit operations via `@CheckCredit`, `@DeductCredit`, `@AddCredit` decorators
  - `alertbox` — credit purchase and task-gating routes
  - `hooks` — credit allocation on subscription charge events

## Usage in Application
- Display user credit balance and transaction history
- Credit allocation on subscription purchase or renewal
- Credit deduction on service usage

## Notes
- Append-only — balances are never updated in-place; each event adds a new row.
- Live balance is cached in `auth.users.user_metadata.credits` for fast reads; both must stay in sync.
- `check_credits_not_zero`: `credits <> 0` — zero-value transactions are rejected.
- `check_remaining_credits_not_negative`: `remaining_credits >= 0` — balance can never go below zero.
- All writes go through edge functions or service role — no client INSERT/UPDATE/DELETE.
