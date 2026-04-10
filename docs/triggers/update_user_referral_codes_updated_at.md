# update_user_referral_codes_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `user_referral_codes` row before it is updated.

## Trigger Event
- **Table:** `user_referral_codes`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `user_referral_codes`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- Referral code management — tracks when a referral code record was last modified.

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- `user_referral_codes` has no client INSERT/UPDATE/DELETE RLS policies — writes are server-side only.
- SQL: `CREATE TRIGGER update_user_referral_codes_updated_at BEFORE UPDATE ON user_referral_codes FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
