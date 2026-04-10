# preset_phone_otp

## Purpose
Intercepts OTP generation for designated test phone numbers and injects a preset OTP, bypassing real SMS delivery during testing.

## Trigger Event
- **Table:** `auth.users`
- **Event:** INSERT OR UPDATE
- **Timing:** BEFORE

## Execution
- **Type:** FOR EACH ROW

## Condition (WHEN)
None — fires on every INSERT and UPDATE on `auth.users`. The function itself checks vault secrets and returns early if test mode is not enabled.

## When It Runs
- On INSERT: fires for every new user signup.
- On UPDATE: fires when any column on `auth.users` is updated.

The function is a complete no-op unless `vault.decrypted_secrets.test_phone_enabled = 'true'` and the phone matches a configured test number.

## Action
Reads `test_phone_enabled`, `test_phone_number`, and `test_otp` from `vault.decrypted_secrets`. For matching test phone numbers, overwrites `NEW.confirmation_token` with `sha224(phone + test_otp)` and sets `NEW.confirmation_sent_at = NOW() - 2 minutes` so the OTP passes Supabase's expiry check immediately.

## Function Called
`preset_phone_otp()`

## Tables Affected
None — modifies the in-memory `NEW` record only (BEFORE trigger). No additional tables are written.

## Used By
- QA/testing flows requiring predictable OTP without real SMS delivery.

## Side Effects
- Reads `vault.decrypted_secrets` on every INSERT/UPDATE to `auth.users` — minor overhead for all auth operations when vault is configured.

## Notes
- BEFORE trigger — overwrites `NEW` before the row is committed; the stored `auth.users` row will contain the preset token.
- Completely inactive when `test_phone_enabled != 'true'` in vault — zero functional impact in production if secret is absent.
- Default fallback OTP is `240693` if `test_otp` vault secret is not set.
- Requires `supabase_vault` extension with secrets: `test_phone_enabled`, `test_phone_number`, `test_otp`.
- SQL: `CREATE TRIGGER preset_phone_otp BEFORE INSERT OR UPDATE ON auth.users FOR EACH ROW EXECUTE FUNCTION preset_phone_otp()`
