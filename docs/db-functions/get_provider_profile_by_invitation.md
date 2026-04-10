# get_provider_profile_by_invitation

## Purpose
Returns the provider's full `profiles` row for a given invitation, only if the caller's phone matches the invitation's `invited_phone`.

## When to Use
- Customer accepts an invitation and the app fetches the provider profile to display.
- Any RPC call requiring the provider profile scoped to an invitation the caller was invited to.

## Input Parameters

| Name | Type | Description |
|------|------|-------------|
| p_invitation_id | uuid | ID of the customer invitation |

## Output
Returns `SETOF profiles` — zero rows if the caller's phone does not match `invited_phone`, or if the invitation does not exist.

## Tables Used

| Table | Operation |
|-------|-----------|
| `profiles` | READ — fetches provider profile where `role = 'PROVIDER'` |
| `customer_invitations` | READ — joins to validate invitation and phone match |

## Used By
- `alertbox` edge function — post-invitation acceptance flow
- Direct RPC calls from the frontend

## Side Effects
None — read-only.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.get_provider_profile_by_invitation(p_invitation_id uuid)
 RETURNS SETOF profiles
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT p.*
  FROM profiles p
  JOIN customer_invitations ci ON ci.provider_profile_id = p.id
  WHERE ci.id = p_invitation_id
    AND p.role = 'PROVIDER'
    AND ci.invited_phone = public.get_my_phone_from_auth();
$function$
```

## Notes
- Callers whose phone does not match `invited_phone` receive zero rows — implicit access restriction, no error raised.
- Only returns profiles with `role = 'PROVIDER'`.
- Calls `get_my_phone_from_auth()` internally — both functions must be `SECURITY DEFINER` to access `auth.users`.
