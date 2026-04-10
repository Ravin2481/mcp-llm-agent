# update_referrals_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `referrals` row before it is updated.

## Trigger Event
- **Table:** `referrals`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `referrals`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- Referral tracking — any feature reading `referrals.updated_at`.

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- `referrals` has no client-facing UPDATE RLS policy — this trigger fires for service-role/backend updates only.
- SQL: `CREATE TRIGGER update_referrals_updated_at BEFORE UPDATE ON referrals FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
