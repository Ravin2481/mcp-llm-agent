# on_auth_user_created_profile

## Purpose
Creates a `profiles` record for every new user immediately after they are inserted into `auth.users`.

## Trigger Event
- **Table:** `auth.users`
- **Event:** INSERT
- **Timing:** AFTER

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every INSERT into `auth.users`.

## When It Runs
Every time a new user record is created in Supabase Auth (signup via phone, email, OAuth, etc.).

## Action
Calls `handle_new_user_profile()` which inserts a new row into `profiles` if `confirmed_at` is not NULL and no profile already exists for that user.

## Function Called
`handle_new_user_profile()`

## Tables Affected
- `profiles` — INSERT
- `user_profile_lookup` — upserted via the cascading `sync_profile_to_user_profile_lookup` trigger

## Used By
- User signup flow (all auth methods)

## Side Effects
- Triggers `sync_profile_to_user_profile_lookup` on `profiles` AFTER INSERT, which upserts `user_profile_lookup`.

## Notes
- If `confirmed_at IS NULL` at INSERT time (unconfirmed signup), no profile is created — `on_auth_user_confirmed_profile` handles deferred creation.
- SQL: `CREATE TRIGGER on_auth_user_created_profile AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user_profile()`
