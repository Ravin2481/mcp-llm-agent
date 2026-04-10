# update_user_subscriptions_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `user_subscriptions` row before it is updated.

## Trigger Event
- **Table:** `user_subscriptions`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `user_subscriptions`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- Subscription lifecycle management — tracks when a subscription record was last modified (e.g., on renewal, cancellation, payment state change).

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- Fires on every subscription status update from the `hooks` edge function (Google Play RTDN, Apple ASN, Razorpay webhook events).
- SQL: `CREATE TRIGGER update_user_subscriptions_updated_at BEFORE UPDATE ON user_subscriptions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
