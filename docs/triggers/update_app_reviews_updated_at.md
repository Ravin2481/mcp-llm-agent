# update_app_reviews_updated_at

## Purpose
Automatically sets `updated_at = now()` on any `app_reviews` row before it is updated.

## Trigger Event
- **Table:** `app_reviews`
- **Event:** UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every UPDATE.

## When It Runs
Before every UPDATE on any row in `app_reviews`.

## Action
Sets `NEW.updated_at = now()`, overriding any client-supplied value.

## Function Called
`update_updated_at_column()`

## Tables Affected
None — modifies the `NEW` row in memory; the change is committed as part of the UPDATE.

## Used By
- Any feature reading or sorting by `app_reviews.updated_at`.

## Side Effects
None.

## Notes
- Client-supplied `updated_at` values are always overridden.
- SQL: `CREATE TRIGGER update_app_reviews_updated_at BEFORE UPDATE ON app_reviews FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
