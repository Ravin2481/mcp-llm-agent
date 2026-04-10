# Table: app_reviews

## Overview
Stores user-submitted ratings and reviews for the app. Visibility is controlled per-record via `is_visible`.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| user_id | uuid | nullable, FK | — | Reviewer's auth user ID |
| rating | integer | NOT NULL | — | Numeric rating (1–5) |
| review_text | text | nullable | — | Optional written review |
| platform | app_platform_enum | nullable | — | `GOOGLE` or `APPLE` |
| is_visible | boolean | nullable | true | Controls public visibility of the review |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `app_reviews_pkey` | PRIMARY | `id` |
| `idx_app_reviews_user_id` | Index | `user_id` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `user_id` | — (auth schema) | `auth.users.id` | — |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Users can view visible reviews | `public` | SELECT | `is_visible = true` |
| Users can view their own reviews | `public` | SELECT | `user_id = (SELECT auth.uid())` |
| Authenticated users can create their own reviews | `public` | INSERT | `user_id = (SELECT auth.uid())` |
| *(none)* | — | UPDATE | No policy |
| *(none)* | — | DELETE | No policy |

> Two SELECT policies are evaluated with OR logic — users always see their own reviews regardless of `is_visible`.

## Dependencies

- **Triggers:** `update_app_reviews_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None — policies use `auth.uid()` directly
- **Edge Functions:** `alertbox` — review submission endpoint

## Usage in Application
- App feedback and rating screen
- In-app review prompts after key actions

## Notes
- No UPDATE or DELETE policies — reviews are immutable once submitted via the client.
- `is_visible` is toggled by a backend process or admin, not by the user directly.
- `app_reviews_rating_check`: `rating >= 1 AND rating <= 5`.
