# on_auth_user_created_referral_code

## Purpose
Generates a unique referral code for every new user immediately after they are inserted into `auth.users`.

## Trigger Event
- **Table:** `auth.users`
- **Event:** INSERT
- **Timing:** AFTER

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every INSERT into `auth.users`.

## When It Runs
Every time a new user record is created in Supabase Auth.

## Action
Calls `handle_new_user_referral_code()` which generates a 7-character alphanumeric code and inserts it into `user_referral_codes`, if `confirmed_at` is not NULL and no code already exists for the user.

## Function Called
`handle_new_user_referral_code()`

## Tables Affected
- `user_referral_codes` — INSERT

## Used By
- User signup flow — ensures every confirmed user has a shareable referral code.
- Referral apply flow (`/alertbox/referral/apply`) depends on this code existing.

## Side Effects
None beyond the `user_referral_codes` INSERT.

## Notes
- If `confirmed_at IS NULL` at INSERT time, no code is created — `on_auth_user_confirmed_referral_code` handles deferred creation.
- SQL: `CREATE TRIGGER on_auth_user_created_referral_code AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user_referral_code()`
