# update_system_parameters_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `system_parameters` row before it is updated.

## Trigger Event
- **Table:** `system_parameters`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `system_parameters`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- System configuration management — tracks when a parameter was last changed.

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- Live RLS allows any `authenticated` user to UPDATE `system_parameters` (intended admin-only restriction is not yet enforced — see `system_parameters` table doc).
- SQL: `CREATE TRIGGER update_system_parameters_updated_at BEFORE UPDATE ON system_parameters FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
