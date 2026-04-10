# Table: profiles

## Overview
Central identity record for all users. Stores role, contact info, scheduling config, and booking preferences for both providers and customers.

## Schema

| Column | Type | Constraints | Default | Description |
|--------|------|-------------|---------|-------------|
| id | uuid | PRIMARY KEY | gen_random_uuid() | Unique profile identifier |
| user_id | uuid | UNIQUE, nullable | — | Linked auth user (`auth.users.id`) |
| name | text | nullable | — | Full name |
| role | profile_role | NOT NULL | `'PROVIDER'` | `PROVIDER` or `CUSTOMER` |
| business_name | text | nullable | — | Business name (providers only) |
| phone | text | nullable | — | Contact phone number |
| email | text | nullable | — | Contact email |
| timezone | text | nullable | — | User's timezone |
| default_language | text | nullable | — | Preferred language |
| category_id | uuid | nullable, FK | — | Provider's service category |
| universal_booking_slug | text | UNIQUE, nullable | — | Public URL slug for booking page |
| default_slot_duration | integer | nullable | 30 | Appointment slot length in minutes |
| schedule_config | jsonb | nullable | — | Weekly availability schedule |
| booking_config | jsonb | nullable | — | Booking rules and preferences |
| service_usage_count | integer | NOT NULL | 0 | Count of services used |
| created_at | timestamptz | NOT NULL | now() | Record creation timestamp |
| updated_at | timestamptz | NOT NULL | now() | Last updated timestamp |

## Indexes

| Index | Type | Columns |
|-------|------|---------|
| `profiles_pkey` | PRIMARY | `id` |
| `profiles_user_id_key` | UNIQUE | `user_id` |
| `profiles_universal_booking_slug_key` | UNIQUE | `universal_booking_slug` |
| `idx_profiles_category_id` | Index | `category_id` |

## Relationships

| Column | Constraint Name | References | On Delete |
|--------|----------------|------------|-----------|
| `user_id` | — (auth schema) | `auth.users.id` | — |
| `category_id` | `profiles_category_id_fkey` | `master_categories.id` | SET NULL |

Referenced by:
- `appointments.provider_profile_id` → ON DELETE CASCADE
- `appointments.customer_profile_id` → ON DELETE SET NULL
- `customer_invitations.provider_profile_id` → ON DELETE CASCADE
- `services.provider_profile_id` → ON DELETE CASCADE

## RLS Policies

RLS is **enabled**.

| Policy | Role | Cmd | Condition |
|--------|------|-----|-----------|
| Anon can view profiles | `anon` | SELECT | `true` |
| Users can view their own profile | `authenticated` | SELECT | `user_id = auth.uid()` |
| Customers can view their provider profiles | `authenticated` | SELECT | `role = 'PROVIDER' AND id IN (SELECT provider_profile_id FROM customer_invitations WHERE invited_phone = get_my_phone_from_auth())` |
| Users can update their own profile | `authenticated` | UPDATE | `user_id = auth.uid()` |
| Users can delete their own profile | `authenticated` | DELETE | `user_id = auth.uid()` |
| *(none)* | — | INSERT | No policy — created via trigger only |

## Dependencies

- **Triggers:**
  - `on_auth_user_created_profile` (AFTER INSERT on `auth.users`) → `handle_new_user_profile()`
  - `on_auth_user_confirmed_profile` (AFTER UPDATE on `auth.users`) → `handle_new_user_profile()`
  - `sync_profile_to_user_profile_lookup` (AFTER INSERT/UPDATE/DELETE) → `sync_user_profile_lookup()`
- **DB Functions:** `get_my_phone_from_auth()` — used in customer-viewing-provider SELECT policy
- **Edge Functions:** `alertbox` — profile update routes

## Usage in Application
- Provider onboarding and profile setup
- Customer profile creation on signup
- Public booking page via `universal_booking_slug`
- Schedule and availability configuration

## Notes
- No INSERT RLS policy — profile creation happens exclusively via auth trigger.
- `anon` can SELECT all rows — consider if full public profile exposure is intentional.
- `updated_at` has **no trigger** — must be set manually by the application on every UPDATE.
- `schedule_config` JSONB structure: weekly availability per day with `generalStartTime`, `generalEndTime`, `breakStartTime`, `breakEndTime`. Empty strings mean the day is unavailable.
