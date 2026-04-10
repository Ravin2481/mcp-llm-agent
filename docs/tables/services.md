# Table: services

## Overview
Stores provider-specific service offerings. Each record is a service configured by a provider, linked to a master service type and category.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| provider_profile_id | uuid | NOT NULL, FK | — | Profile ID of the owning provider |
| master_service_id | uuid | NOT NULL, FK | — | Linked master service type |
| master_category_id | uuid | NOT NULL, FK | — | Linked master category |
| name | text | NOT NULL | — | Provider-defined service name |
| description | text | nullable | — | Optional service description |
| duration | integer | NOT NULL | — | Service duration in minutes |
| price | integer | nullable | — | Price in smallest currency unit |
| is_active | boolean | NOT NULL | true | Whether the service is currently offered |
| created_at | timestamptz | NOT NULL | now() | Record creation timestamp |
| updated_at | timestamptz | NOT NULL | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `services_pkey` | PRIMARY | `id` |
| `idx_services_master_category_id` | Index | `master_category_id` |

> No explicit index on `provider_profile_id` or `master_service_id` beyond FK enforcement.

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `provider_profile_id` | `services_provider_profile_id_fkey` | `profiles.id` | CASCADE |
| `master_service_id` | `services_master_service_id_fkey` | `master_services.id` | RESTRICT |
| `master_category_id` | `services_master_category_id_fkey` | `master_categories.id` | RESTRICT |

Referenced by: `appointments.service_id` → ON DELETE SET NULL

## RLS Policies

RLS is **enabled**. All policies scope to the owning provider via `get_my_profile_id()`.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Providers can view their own services | `authenticated` | SELECT | `provider_profile_id = get_my_profile_id()` |
| Providers can insert their own services | `authenticated` | INSERT | `provider_profile_id = get_my_profile_id()` |
| Providers can update their own services | `authenticated` | UPDATE | `provider_profile_id = get_my_profile_id()` |
| Providers can delete their own services | `authenticated` | DELETE | `provider_profile_id = get_my_profile_id()` |

## Dependencies

- **Triggers:** `update_services_updated_at` (BEFORE UPDATE) → `update_updated_at_column()`
- **DB Functions:** `get_my_profile_id()` — scopes all operations to the owning provider
- **Edge Functions:** `alertbox` — provider service CRUD (create, update, activate/deactivate, delete)

## Usage in Application
- Provider service setup during onboarding
- Service listing on provider's booking page
- Service selection during appointment booking

## Notes
- No customer-facing SELECT policy — services are surfaced via provider profile or booking flow, not queried directly by customers.
- `is_active = false` soft-disables a service without deletion.
- Both `master_service_id` and `master_category_id` are stored directly for query performance (category can be derived from master service).
- Cannot delete a `master_services` or `master_categories` row while provider services reference it (RESTRICT).
