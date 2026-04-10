# preset_phone_otp

## Purpose
Trigger function that intercepts OTP generation for designated test phone numbers and injects a preset OTP, bypassing real SMS delivery during testing.

## When to Use
Fired automatically — not called directly. Executes BEFORE INSERT or UPDATE on `auth.users` when a phone OTP is being generated.

## Input Parameters
None — receives data via trigger's `NEW` and `OLD` records.

## Output
Returns `trigger` — the modified `NEW` record with `confirmation_token` and `confirmation_sent_at` overwritten for test phones.

## Tables Used

| Table | Operation |
|-------|-----------|
| `vault.decrypted_secrets` | READ — reads `test_phone_enabled`, `test_phone_number`, and `test_otp` secrets |

## Used By

| Trigger | Table | Event |
|---------|-------|-------|
| `preset_phone_otp` | `auth.users` | BEFORE INSERT OR UPDATE |

## Side Effects
- Modifies `NEW.confirmation_token` — sets to `sha224(phone + test_otp)` for matching test phones.
- Modifies `NEW.confirmation_sent_at` — sets to `NOW() - 2 minutes` so the OTP passes Supabase's expiry window immediately.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.preset_phone_otp()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
DECLARE
    test_phone_enabled TEXT;
    test_phone_numbers TEXT;
    test_otp TEXT;
    phone_array TEXT[];
BEGIN
    -- Check if TEST_PHONE_ENABLED is set to 'true' in vault
    SELECT decrypted_secret INTO test_phone_enabled
    FROM vault.decrypted_secrets
    WHERE name = 'test_phone_enabled';

    -- Only proceed if test phone is enabled
    IF test_phone_enabled IS NULL OR test_phone_enabled != 'true' THEN
        RETURN NEW;
    END IF;

    -- Get test phone numbers from vault
    SELECT decrypted_secret INTO test_phone_numbers
    FROM vault.decrypted_secrets
    WHERE name = 'test_phone_number';

    -- Get test OTP from vault
    SELECT decrypted_secret INTO test_otp
    FROM vault.decrypted_secrets
    WHERE name = 'test_otp';

    -- Parse the phone numbers JSON array into PostgreSQL array
    -- Handle both JSON array format and comma-separated format
    IF test_phone_numbers IS NOT NULL THEN
        -- Remove brackets and quotes, then split by comma
        phone_array := string_to_array(
            regexp_replace(
                regexp_replace(test_phone_numbers, '[\[\]"]', '', 'g'),
                '\+',
                '',
                'g'
            ),
            ','
        );
    ELSE
        -- Fallback to empty array if not configured
        phone_array := ARRAY[]::TEXT[];
    END IF;

    -- Default OTP if not configured
    IF test_otp IS NULL THEN
        test_otp := '240693';
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF NEW.phone = ANY (phone_array) THEN
            NEW.confirmation_token := encode(sha224(concat(NEW.phone, test_otp)::bytea), 'hex');
            NEW.confirmation_sent_at := NOW() - INTERVAL '2 minutes';
        END IF;

        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE'
    AND (
            NEW.phone IS DISTINCT FROM OLD.phone
            OR NEW.confirmation_sent_at IS DISTINCT FROM OLD.confirmation_sent_at
    ) THEN
        IF NEW.phone = ANY (phone_array) THEN
            NEW.confirmation_token := encode(sha224(concat(NEW.phone, test_otp)::bytea), 'hex');
            NEW.confirmation_sent_at := NOW() - INTERVAL '2 minutes';
        END IF;
    END IF;

    RETURN NEW;
END;
$function$
```

## Notes
- Complete no-op when `test_phone_enabled != 'true'` in vault — zero performance impact in production if vault secret is absent or false.
- Default fallback OTP is `240693` if `test_otp` vault secret is not set.
- Vault secret `test_phone_number` supports both JSON array format (`["1234","5678"]`) and comma-separated format.
- Phone numbers in vault are stripped of `+` prefix before comparison.
- Requires `supabase_vault` extension to be installed.
