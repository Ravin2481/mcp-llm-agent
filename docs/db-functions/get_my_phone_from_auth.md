# get_my_phone_from_auth

## Purpose
Returns the phone number of the currently authenticated user directly from `auth.users`, with a fallback to `raw_user_meta_data.phone` if the phone column is empty.

## When to Use
- Inside RLS policies that need the caller's phone from the auth layer (not the profiles layer).
- When `get_my_phone()` may not be reliable — e.g., before `user_profile_lookup` is populated after signup.

## Input Parameters
None.

## Output
Returns `text` — `auth.users.phone` or `auth.users.raw_user_meta_data->>'phone'`, or `NULL` if neither is set.

## Tables Used

| Table | Operation |
|-------|-----------|
| `auth.users` | READ — fetches `phone` and `raw_user_meta_data` by `auth.uid()` |

## Used By
- RLS policy on `profiles`: `"Customers can view their provider profiles"` — `invited_phone = get_my_phone_from_auth()`
- `get_provider_profile_by_invitation()` — calls this internally to verify the caller's phone

## Side Effects
None — read-only.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.get_my_phone_from_auth()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$
  SELECT COALESCE(phone::text, raw_user_meta_data->>'phone') FROM auth.users WHERE id = auth.uid() LIMIT 1;
$function$
```

## Notes
- `SECURITY DEFINER` — required to access `auth.users` from within RLS policies.
- `COALESCE` handles users who signed up with a phone stored only in metadata (not in `auth.users.phone` directly).
