# Table: appointments

## Overview
Tracks scheduled appointments between providers and customers. Stores time slots, status, and denormalised snapshots of provider details at the time of booking.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique identifier |
| provider_profile_id | uuid | NOT NULL, FK | — | Profile ID of the service provider |
| customer_profile_id | uuid | nullable, FK | — | Profile ID of the customer |
| service_id | uuid | nullable, FK | — | Master service selected for the appointment |
| customer_name | text | NOT NULL | — | Customer name at time of booking |
| customer_phone | text | NOT NULL | — | Customer phone at time of booking |
| provider_name_snapshot | text | nullable | — | Provider name captured at booking time |
| provider_category_snapshot | text | nullable | — | Provider category captured at booking time |
| start_time | timestamptz | NOT NULL | — | Appointment start time |
| end_time | timestamptz | NOT NULL | — | Appointment end time |
| timezone | text | NOT NULL | — | Timezone for the appointment |
| status | appointment_status | NOT NULL | `'pending'` | `pending` → `confirmed` → `completed` / `cancelled` / `no-show` |
| rescheduled_start_time | timestamptz | nullable | — | New start time if rescheduled |
| rescheduled_end_time | timestamptz | nullable | — | New end time if rescheduled |
| created_at | timestamptz | NOT NULL | now() | Record creation timestamp |
| updated_at | timestamptz | NOT NULL | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `appointments_pkey` | PRIMARY | `id` |
| `idx_appointments_provider_date` | Index | `provider_profile_id, start_time` |

> No dedicated index on `customer_profile_id` — customer-side queries use the composite RLS condition via `get_my_profile_id()`.

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `provider_profile_id` | `appointments_provider_profile_id_fkey` | `profiles.id` | CASCADE |
| `customer_profile_id` | `appointments_customer_profile_id_fkey` | `profiles.id` | SET NULL |
| `service_id` | `appointments_service_id_fkey` | `master_services.id` | SET NULL |

## RLS Policies

RLS is **enabled**. All policies resolve identity via `get_my_profile_id()`.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Users can view their own appointments | `authenticated` | SELECT | `provider_profile_id = get_my_profile_id() OR customer_profile_id = get_my_profile_id()` |
| Users can create their own appointments | `authenticated` | INSERT | `provider_profile_id = get_my_profile_id() OR customer_profile_id = get_my_profile_id()` |
| Users can update their own appointments | `authenticated` | UPDATE | `provider_profile_id = get_my_profile_id() OR customer_profile_id = get_my_profile_id()` |
| Providers can delete their own appointments | `authenticated` | DELETE | `provider_profile_id = get_my_profile_id()` |

## Dependencies

- **Triggers:** None
- **DB Functions:** `get_my_profile_id()` — resolves current user's profile ID for all RLS policies
- **Edge Functions:** `alertbox` — appointment booking, status updates, rescheduling, cancellations

## Usage in Application
- Provider calendar and schedule management
- Customer appointment booking and tracking
- Appointment status transitions (confirm, complete, cancel, reschedule)

## Notes
- `provider_name_snapshot` and `provider_category_snapshot` are denormalised — preserved even if the provider profile changes later.
- Rescheduling writes to `rescheduled_start_time` / `rescheduled_end_time` without overwriting the originals.
- Only providers can DELETE; both parties can UPDATE.
- `updated_at` has **no trigger** — must be set manually by the application on every update.
