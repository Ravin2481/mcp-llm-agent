# find_user_by_phone

## Purpose
Looks up a user in `auth.users` by phone number and returns the full user record as JSONB.

## When to Use
- Edge functions need to resolve a user's identity from a phone number (e.g., invitation acceptance, phone-based lookups).

## Input Parameters

| Name | Type | Description |
|------|------|-------------|
| phone_number | text | Phone number to search for |

## Output
Returns `jsonb` — the full `auth.users` row serialised as JSON, or `NULL` if not found.

## Tables Used

| Table | Operation |
|-------|-----------|
| `auth.users` | READ — queries by `phone` column |

## Used By
- Edge functions (`alertbox`, `hooks`) — phone-based user identity resolution

## Side Effects
None — read-only.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.find_user_by_phone(phone_number text)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'auth', 'public'
AS $function$
  select to_jsonb(u.*)
  from auth.users u
  where u.phone = phone_number
  limit 1;
$function$
```

## Notes
- `SECURITY DEFINER` — required to access `auth.users` which is not directly accessible to `anon` or `authenticated` roles.
- Returns only the first match (`LIMIT 1`).
- Returns all columns of `auth.users` including sensitive fields — callers should select only what they need.
