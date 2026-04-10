# get_my_profile_phone

## Purpose
Returns the phone number of the currently authenticated user from the `profiles` table.

## When to Use
- When the profile's phone is the required source of truth (as opposed to `user_profile_lookup` or `auth.users`).
- Available for RLS policies or backend queries, though `get_my_phone()` is preferred for RLS use.

## Input Parameters
None.

## Output
Returns `text` — `profiles.phone` for the current user, or `NULL` if not found.

## Tables Used

| Table | Operation |
|-------|-----------|
| `profiles` | READ — looks up `phone` by matching `user_id = auth.uid()` |

## Used By
- Not currently used in any active RLS policy — available as a utility function.

## Side Effects
None — read-only.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.get_my_profile_phone()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT phone FROM profiles WHERE user_id = auth.uid() LIMIT 1;
$function$
```

## Notes
- Slightly slower than `get_my_phone()` for RLS use since it queries `profiles` directly instead of the lightweight `user_profile_lookup`.
- Prefer `get_my_phone()` in RLS policies.
