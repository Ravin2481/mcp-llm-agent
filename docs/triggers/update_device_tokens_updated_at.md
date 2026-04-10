# update_device_tokens_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `device_tokens` row before it is updated.

## Trigger Event
- **Table:** `device_tokens`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `device_tokens`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- Push notification token management — tracks when a device token was last refreshed.

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- SQL: `CREATE TRIGGER update_device_tokens_updated_at BEFORE UPDATE ON device_tokens FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
