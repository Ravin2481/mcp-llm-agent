# on_auth_user_confirmed_profile

## Purpose
Creates a `profiles` record when a user confirms their phone or email — i.e., when `confirmed_at` transitions from NULL to a timestamp.

## Trigger Event
- **Table:** `auth.users`
- **Event:** UPDATE
- **Timing:** AFTER

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
```sql
(old.confirmed_at IS NULL AND new.confirmed_at IS NOT NULL)
```

## When It Runs
Only when an UPDATE on `auth.users` transitions `confirmed_at` from NULL to a non-NULL value — exactly at the moment a user confirms their OTP or email link. Does not fire on any other UPDATE.

## Action
Calls `handle_new_user_profile()` which inserts a new row into `profiles` if no profile already exists for that user.

## Function Called
`handle_new_user_profile()`

## Tables Affected
- `profiles` — INSERT
- `user_profile_lookup` — upserted via the cascading `sync_profile_to_user_profile_lookup` trigger

## Used By
- Phone OTP confirmation flow
- Email confirmation flow

## Side Effects
- Triggers `sync_profile_to_user_profile_lookup` on `profiles` AFTER INSERT, which upserts `user_profile_lookup`.

## Notes
- The `WHEN` condition is critical — this trigger fires exactly once per user, at the moment of confirmation.
- Works in tandem with `on_auth_user_created_profile`: INSERT trigger handles auto-confirmed signups; this UPDATE trigger handles deferred (OTP/email) confirmation.
- SQL: `CREATE TRIGGER on_auth_user_confirmed_profile AFTER UPDATE ON auth.users FOR EACH ROW WHEN (old.confirmed_at IS NULL AND new.confirmed_at IS NOT NULL) EXECUTE FUNCTION handle_new_user_profile()`
