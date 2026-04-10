# Table: master_services

## Overview
Defines individual service types within each master category (e.g., "Doctor", "Dentist" under "Healthcare Providers"). Global static data — not user-specific.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| category_id | uuid | NOT NULL, FK | — | Parent category |
| key | text | NOT NULL, UNIQUE | — | Machine-readable slug (e.g., `doctor`, `dentist`) |
| label | text | NOT NULL | — | Human-readable display name |
| description | text | nullable | — | Optional description |
| is_active | boolean | NOT NULL | true | Whether the service type is active |
| created_at | timestamptz | NOT NULL | now() | Record creation timestamp |
| updated_at | timestamptz | NOT NULL | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `master_services_pkey` | PRIMARY | `id` |
| `master_services_key_key` | UNIQUE | `key` |
| `idx_master_services_category_id` | Index | `category_id` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `category_id` | `master_services_category_id_fkey` | `master_categories.id` | RESTRICT |

Referenced by:

| Table | Column | Constraint Name | On Delete |
|-------|--------|----------------|-----------|
| `services` | `master_service_id` | `services_master_service_id_fkey` | RESTRICT |
| `appointments` | `service_id` | `appointments_service_id_fkey` | SET NULL |

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Public can read master services | `anon`, `authenticated` | SELECT | `true` |
| *(none)* | — | INSERT / UPDATE / DELETE | No policies — admin/migrations only |

## Dependencies

- **Triggers:** None
- **DB Functions:** None
- **Edge Functions:** None — managed via migrations or admin interface only

## Usage in Application
- Provider onboarding — service type selection grouped by category
- Service picker dropdowns
- Referenced when providers define their specific offerings in `services`

## Notes
- `key` is globally unique across all services (not just within a category).
- `is_active = false` soft-disables without deletion.
- Cannot be deleted while provider `services` rows reference it (RESTRICT).
- Cannot delete a `master_categories` row while services reference it (RESTRICT).
