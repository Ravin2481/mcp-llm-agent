# Table: system_parameters

## Overview
Stores global application configuration and versioning parameters. Used for app version enforcement, tester feature flags, and other system-wide settings. Global static data.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| app_id | varchar(255) | nullable | — | Application bundle/package identifier |
| version | varchar(255) | nullable | — | App version string (e.g., `1.2.0`) |
| is_check_for_tester | boolean | nullable | false | Whether this config applies only to testers |
| is_active | boolean | nullable | true | Whether this parameter set is active |
| category | system_parameter_category | NOT NULL | — | `VERSION` or `TEST_USER` |
| created_at | timestamptz | nullable | now() | Record creation timestamp |
| updated_at | timestamptz | nullable | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `system_parameters_pkey` | PRIMARY | `id` |

## Relationships

No foreign keys. No tables reference this table.

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Anyone can view system parameters | `public` | SELECT | `true` |
| Authenticated users can insert system parameters | `public` | INSERT | `auth.role() = 'authenticated'` |
| Authenticated users can update system parameters | `public` | UPDATE | `auth.role() = 'authenticated'` |
| Authenticated users can delete system parameters | `public` | DELETE | `auth.role() = 'authenticated'` |

> **Note:** The live policies allow **any authenticated user** to write to this table via `auth.role() = 'authenticated'`. The originally intended JWT claim check (`auth.jwt() ->> 'role' = 'admin'`) is **not applied** in the current live schema. Admin-only enforcement is not yet active.

## Dependencies

- **Triggers:** `update_system_parameters_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** None
- **Edge Functions:** None — read by `alertbox` for version/config checks; writes are admin-only

## Usage in Application
- Read on app startup to enforce minimum version requirements
- Toggle features or configurations across app releases
- Consumed by both anonymous and authenticated users (public SELECT)

## Notes
- Multiple rows can exist per `app_id` (different versions or categories).
- `is_active = false` soft-disables a parameter without deletion.
- `is_check_for_tester = true` marks a parameter as applicable only during QA/testing.
- Enum `system_parameter_category`: `VERSION`, `TEST_USER`.
