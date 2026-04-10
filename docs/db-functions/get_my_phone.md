# get_my_phone

## Purpose
Returns the phone number of the currently authenticated user from `user_profile_lookup`.

## When to Use
- Inside RLS policies that need to match on the caller's phone (e.g., `customer_invitations.invited_phone`).
- Any query needing the current user's phone without joining `profiles` or `auth.users`.

## Input Parameters
None.

## Output
Returns `text` — the phone number of the current user, or `NULL` if not found.

## Tables Used

| Table | Operation |
|-------|-----------|
| `user_profile_lookup` | READ — looks up `phone` by `auth.uid()` |

## Used By
- RLS policy on `customer_invitations`: `invited_phone = get_my_phone()` (combined SELECT policy)

## Side Effects
None — read-only.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.get_my_phone()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT phone FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1;
$function$
```

## Notes
- Faster than joining `profiles` directly; relies on `user_profile_lookup` being kept in sync via the `sync_user_profile_lookup` trigger.
- Prefer this over `get_my_profile_phone()` for RLS use.
