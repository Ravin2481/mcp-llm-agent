# on_auth_user_confirmed_referral_code

## Purpose
Generates a unique referral code for a user when they confirm their phone or email — i.e., when `confirmed_at` transitions from NULL to a timestamp.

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
Only when an UPDATE on `auth.users` transitions `confirmed_at` from NULL to a non-NULL value — exactly at the moment of phone OTP or email link confirmation. Does not fire on any other UPDATE.

## Action
Calls `handle_new_user_referral_code()` which generates a 7-character alphanumeric code and inserts it into `user_referral_codes`, if no code already exists for the user.

## Function Called
`handle_new_user_referral_code()`

## Tables Affected
- `user_referral_codes` — INSERT

## Used By
- Phone OTP confirmation flow
- Email confirmation flow
- Referral program — ensures every confirmed user receives a referral code regardless of signup method.

## Side Effects
None beyond the `user_referral_codes` INSERT.

## Notes
- Runs in parallel with `on_auth_user_confirmed_profile` — both share the same AFTER UPDATE WHEN condition on `auth.users`.
- SQL: `CREATE TRIGGER on_auth_user_confirmed_referral_code AFTER UPDATE ON auth.users FOR EACH ROW WHEN (old.confirmed_at IS NULL AND new.confirmed_at IS NOT NULL) EXECUTE FUNCTION handle_new_user_referral_code()`
