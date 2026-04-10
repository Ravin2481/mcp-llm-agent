# get_invitation_with_provider

## Purpose
Fetches a customer invitation and the associated provider profile in a single call, enforcing that only the provider or the invited customer can access the data.

## When to Use
- Customer opens an invitation link — app needs both invitation details and provider profile in one query.
- Provider views details of a specific invitation they sent.

## Input Parameters

| Name | Type | Description |
|------|------|-------------|
| p_invitation_id | uuid | ID of the customer invitation to retrieve |

## Output
Returns `jsonb` with structure:
```json
{
  "invitation": { ...customer_invitations row... },
  "provider": {
    "id", "user_id", "name", "business_name", "phone", "email",
    "role", "timezone", "default_language", "category_id",
    "universal_booking_slug", "default_slot_duration",
    "schedule_config", "booking_config"
  }
}
```
Returns `NULL` if the invitation is not found or the caller is not authorised.

## Tables Used

| Table | Operation |
|-------|-----------|
| `customer_invitations` | READ — fetches invitation by ID |
| `profiles` | READ — fetches provider profile linked to the invitation |
| `user_profile_lookup` | READ — resolves caller's `profile_id` and `phone` via `auth.uid()` |

## Used By
- `alertbox` edge function — invitation acceptance and provider discovery flow
- Direct RPC calls from the frontend when opening an invite link

## Side Effects
None — read-only.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.get_invitation_with_provider(p_invitation_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_invitation record;
  v_provider    record;
  v_my_pid     uuid;
  v_my_phone   text;
BEGIN
  v_my_pid   := (SELECT profile_id FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1);
  v_my_phone := (SELECT phone FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1);

  SELECT * INTO v_invitation
  FROM customer_invitations
  WHERE id = p_invitation_id
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  -- Allow if caller is the provider or the invited customer
  IF v_invitation.provider_profile_id <> v_my_pid AND (v_my_phone IS NULL OR v_invitation.invited_phone <> v_my_phone) THEN
    RETURN NULL;
  END IF;

  SELECT id, user_id, name, business_name, phone, email, role, timezone, default_language,
         category_id, universal_booking_slug, default_slot_duration, schedule_config, booking_config
  INTO v_provider
  FROM profiles
  WHERE id = v_invitation.provider_profile_id
  LIMIT 1;

  RETURN jsonb_build_object(
    'invitation', to_jsonb(v_invitation),
    'provider',   to_jsonb(v_provider)
  );
END;
$function$
```

## Notes
- Access control is enforced inside the function — returns `NULL` (not an error) for unauthorised callers.
- Provider fields are explicitly selected — no sensitive data leakage from `profiles`.
- Queries `user_profile_lookup` directly (not via `get_my_profile_id()`) to fetch both `profile_id` and `phone` in two statements.
