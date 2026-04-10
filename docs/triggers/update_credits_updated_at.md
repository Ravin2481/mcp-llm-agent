# update_credits_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `credits` row before it is updated.

## Trigger Event
- **Table:** `credits`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `credits`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- Credit ledger audit trail — any consumer sorting or filtering by `credits.updated_at`.

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- `credits` has no client UPDATE/DELETE RLS policy — writes are server-side only.
- SQL: `CREATE TRIGGER update_credits_updated_at BEFORE UPDATE ON credits FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
