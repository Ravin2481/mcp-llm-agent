# update_updated_at_column

## Purpose
Generic trigger function that automatically sets `updated_at = now()` on any row before it is updated.

## When to Use
Fired automatically — not called directly. Attached as a BEFORE UPDATE trigger on tables with an `updated_at` column.

## Input Parameters
None — operates on the trigger's `NEW` record.

## Output
Returns `trigger` — the `NEW` record with `updated_at` set to the current timestamp.

## Tables Used
None directly. Modifies the in-memory `NEW` record for whichever table the trigger is attached to.

## Used By

| Trigger | Table |
|---------|-------|
| `update_app_reviews_updated_at` | `app_reviews` |
| `update_credits_updated_at` | `credits` |
| `update_device_tokens_updated_at` | `device_tokens` |
| `update_referrals_updated_at` | `referrals` |
| `update_services_updated_at` | `services` |
| `update_subscription_plans_updated_at` | `subscription_plans` |
| `update_system_parameters_updated_at` | `system_parameters` |
| `update_user_referral_codes_updated_at` | `user_referral_codes` |
| `update_user_subscriptions_updated_at` | `user_subscriptions` |

## Side Effects
- Sets `NEW.updated_at = now()` — always overrides any client-supplied value.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$function$
```

## Notes
- `SECURITY INVOKER` (no `SECURITY DEFINER`) — runs with caller's privileges; no elevated access needed since it only modifies the in-memory `NEW` record.
- Client-supplied `updated_at` values are always ignored on UPDATE.
- `profiles` and `appointments` do NOT use this function — they require manual `updated_at` management in application code.
