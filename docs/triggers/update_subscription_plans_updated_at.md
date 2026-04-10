# update_subscription_plans_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `subscription_plans` row before it is updated.

## Trigger Event
- **Table:** `subscription_plans`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `subscription_plans`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- Subscription plan administration — tracks when a plan was last modified.

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- `subscription_plans` has no client-facing UPDATE RLS policy — fires for admin/service-role updates only.
- SQL: `CREATE TRIGGER update_subscription_plans_updated_at BEFORE UPDATE ON subscription_plans FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
