# get_my_profile_id

## Purpose
Returns the `profiles.id` (profile UUID) of the currently authenticated user via a fast lookup against `user_profile_lookup`.

## When to Use
- Inside RLS policies to scope row access to the current user's profile.
- Any query needing the caller's profile ID without joining `profiles` directly.

## Input Parameters
None.

## Output
Returns `uuid` — the `profile_id` of the current user, or `NULL` if not found.

## Tables Used

| Table | Operation |
|-------|-----------|
| `user_profile_lookup` | READ — looks up `profile_id` by `auth.uid()` |

## Used By
- RLS policies on: `appointments` (SELECT, INSERT, UPDATE, DELETE), `services` (all), `customer_invitations` (INSERT, UPDATE, DELETE, SELECT)

## Side Effects
None — read-only.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.get_my_profile_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT profile_id FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1;
$function$
```

## Notes
- `SECURITY DEFINER` + `STABLE` — safe and efficient for repeated calls within a single RLS evaluation.
- Accuracy depends entirely on `user_profile_lookup` being in sync — maintained by the `sync_profile_to_user_profile_lookup` trigger.
- Most widely used RLS helper in the schema.
