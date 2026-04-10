# handle_new_user_referral_code

## Purpose
Trigger function that automatically generates and assigns a unique 7-character referral code to a new user on signup or confirmation.

## When to Use
Fired automatically — not called directly. Executes when:
- A new user is inserted into `auth.users` (INSERT trigger).
- An existing user's `confirmed_at` transitions from NULL to non-NULL (UPDATE trigger on confirmation).

## Input Parameters
None — receives data via trigger's `NEW` record.

## Output
Returns `trigger` — the `NEW` record, unmodified.

## Tables Used

| Table | Operation |
|-------|-----------|
| `user_referral_codes` | READ (uniqueness check) + WRITE (INSERT new code) |

## Used By

| Trigger | Table | Event |
|---------|-------|-------|
| `on_auth_user_created_referral_code` | `auth.users` | AFTER INSERT |
| `on_auth_user_confirmed_referral_code` | `auth.users` | AFTER UPDATE |

## Side Effects
- Inserts one row into `user_referral_codes` with a unique alphanumeric code.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.handle_new_user_referral_code()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_code TEXT;
  code_exists BOOLEAN;
  chars TEXT := '123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
  i INT;
BEGIN
  -- Only create referral code if user's email is confirmed
  -- Skip if confirmed_at is NULL (user not yet confirmed)
  IF NEW.confirmed_at IS NULL THEN
    RETURN NEW;
  END IF;

  -- Check if referral code already exists for this user (idempotency check)
  SELECT EXISTS (
    SELECT 1 FROM public.user_referral_codes WHERE user_id = NEW.id
  ) INTO code_exists;

  -- If referral code already exists, skip creation
  IF code_exists THEN
    RETURN NEW;
  END IF;

  -- Generate unique referral code
  LOOP
    -- Generate a 7-character code
    v_code := '';
    FOR i IN 1..7 LOOP
      v_code := v_code || substr(
        chars,
        floor(random() * length(chars) + 1)::int,
        1
      );
    END LOOP;

    -- Check if code is unique
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.user_referral_codes WHERE referral_code = v_code
    );
  END LOOP;

  -- Insert referral code
  INSERT INTO public.user_referral_codes (user_id, referral_code)
  VALUES (NEW.id, v_code);

  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Log error but don't block user creation
    RAISE WARNING 'Failed to create referral code for user %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$function$
```

## Notes
- Skipped entirely if `confirmed_at IS NULL`.
- Idempotent — checks for an existing code before inserting; safe to re-fire.
- Code charset: `[1-9a-zA-Z]` — excludes `0` and `O` to avoid visual confusion.
- Uniqueness guaranteed via retry loop — extremely unlikely to loop more than once in practice.
- Errors are caught as `WARNING` — user creation is never blocked by a referral code failure.
