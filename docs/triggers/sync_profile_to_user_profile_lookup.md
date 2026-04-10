# sync_profile_to_user_profile_lookup

## Purpose
Keeps `user_profile_lookup` in sync with `profiles` whenever `user_id`, `id`, or `phone` is written or a profile row is deleted.

## Trigger Event
- **Table:** `profiles`
- **Event:** INSERT OR DELETE OR UPDATE OF user_id, id, phone
- **Timing:** AFTER

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every qualifying event. For UPDATE, Postgres only fires if `user_id`, `id`, or `phone` actually changed (column-level trigger).

## When It Runs
- After a new profile is inserted.
- After `user_id`, `id`, or `phone` is updated on an existing profile.
- After a profile row is deleted.

Does **not** fire on UPDATEs that change other columns (e.g., `name`, `schedule_config`, `booking_config`).

## Action
Calls `sync_user_profile_lookup()`:
- INSERT / UPDATE → upserts `(user_id, profile_id, phone)` into `user_profile_lookup` using `ON CONFLICT (user_id) DO UPDATE`.
- DELETE → removes the matching row from `user_profile_lookup` by `OLD.user_id`.

## Function Called
`sync_user_profile_lookup()`

## Tables Affected
- `user_profile_lookup` — UPSERT on INSERT/UPDATE, DELETE on DELETE

## Used By
- All RLS policies calling `get_my_profile_id()` or `get_my_phone()` — both depend on `user_profile_lookup` being accurate.
- Any feature that resolves a user's profile or phone (appointments, customer invitations, services).

## Side Effects
None beyond the `user_profile_lookup` write.

## Notes
- Column-level UPDATE filter (`UPDATE OF user_id, id, phone`) avoids unnecessary syncs on unrelated profile field changes.
- `user_profile_lookup` is treated as read-only everywhere else — this trigger is its only writer.
- SQL: `CREATE TRIGGER sync_profile_to_user_profile_lookup AFTER INSERT OR DELETE OR UPDATE OF user_id, id, phone ON profiles FOR EACH ROW EXECUTE FUNCTION sync_user_profile_lookup()`
