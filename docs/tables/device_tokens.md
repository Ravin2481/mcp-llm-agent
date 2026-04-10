# Table: device_tokens

## Overview
Stores push notification device tokens per user. Each user is limited to one active token record (enforced by UNIQUE on `user_id`).

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| user_id | uuid | NOT NULL, FK, UNIQUE (composite) | — | Auth user this token belongs to |
| device_token | varchar | NOT NULL, UNIQUE (composite) | — | Platform-specific push notification token |
| platform | platform_enum | nullable | — | `ANDROID`, `IOS`, or `WEB` |
| is_active | boolean | nullable | false | Whether this token is currently active |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `device_tokens_pkey` | PRIMARY | `id` |
| `device_tokens_user_id_device_token_key` | UNIQUE | `user_id, device_token` |
| `idx_device_tokens_user_id` | Index | `user_id` |
| `idx_device_tokens_device_token` | Index | `device_token` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `user_id` | — (auth schema) | `auth.users.id` | — |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Users can view their own device tokens | `public` | SELECT | `user_id = (SELECT auth.uid())` |
| Users can insert their own device tokens | `public` | INSERT | `user_id = (SELECT auth.uid())` |
| Users can update their own device tokens | `public` | UPDATE | `user_id = (SELECT auth.uid())` |
| Users can delete their own device tokens | `public` | DELETE | `user_id = (SELECT auth.uid())` |

## Dependencies

- **Triggers:** `update_device_tokens_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None — policies use `auth.uid()` directly
- **Edge Functions:**
  - `alertbox` — device token registration and update on app launch or login
  - `hooks` — reads token to deliver FCM push notifications

## Usage in Application
- Registering or updating device token on app launch or login
- Target for FCM push notifications
- Token cleanup on logout (DELETE)

## Notes
- UNIQUE constraint on `(user_id, device_token)` — apps should upsert, not blindly insert.
- `is_active = false` is the default — tokens must be explicitly activated after insertion.
- `device_token` is also independently unique via the composite key.
