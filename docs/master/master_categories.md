# Table: master_categories

## Overview
Defines the top-level service categories available on the platform (e.g., Healthcare Providers, Personal Care & Grooming). Global static data — not user-specific.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| key | text | NOT NULL, UNIQUE | — | Machine-readable slug (e.g., `healthcare_providers`) |
| label | text | NOT NULL | — | Human-readable display name |
| image | text | nullable | — | URL to category icon/image (stored in `Master_Category` bucket) |
| description | text | nullable | — | Short description of the category |
| is_active | boolean | NOT NULL | true | Whether the category is currently active |
| created_at | timestamptz | NOT NULL | now() | Record creation timestamp |
| updated_at | timestamptz | NOT NULL | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `master_categories_pkey` | PRIMARY | `id` |
| `master_categories_key_key` | UNIQUE | `key` |

## Relationships

No outgoing foreign keys. Referenced by:

| Table | Column | Constraint Name | On Delete |
|-------|--------|----------------|-----------|
| `master_services` | `category_id` | `master_services_category_id_fkey` | RESTRICT |
| `services` | `master_category_id` | `services_master_category_id_fkey` | RESTRICT |
| `profiles` | `category_id` | `profiles_category_id_fkey` | SET NULL |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Public can read master categories | `anon`, `authenticated` | SELECT | `true` |
| *(none)* | — | INSERT / UPDATE / DELETE | No policies — admin/migrations only |

## Dependencies

- **Triggers:** None
- **DB Functions:** None
- **Edge Functions:** None — managed via migrations or admin interface only

## Usage in Application
- Provider onboarding — category selection
- Service picker/dropdown grouped by category
- Read by anonymous and authenticated users (public-facing)

## Notes
- `key` is globally unique and used as a stable identifier in application code.
- `is_active = false` soft-disables a category without deletion.
- Cannot be deleted while `master_services` or provider `services` rows reference it (RESTRICT).
- Images stored in the `Master_Category` Supabase Storage bucket (public).
