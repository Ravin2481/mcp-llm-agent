# handle_new_user_profile

## Purpose
Trigger function that automatically creates a `profiles` record for a new user on signup or phone/email confirmation.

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
| `profiles` | WRITE — inserts a new profile row for the confirmed user |
| `auth.users` | READ — reads `NEW.id`, `NEW.email`, `NEW.phone`, `NEW.raw_user_meta_data`, `NEW.confirmed_at` |

## Used By

| Trigger | Table | Event |
|---------|-------|-------|
| `on_auth_user_created_profile` | `auth.users` | AFTER INSERT |
| `on_auth_user_confirmed_profile` | `auth.users` | AFTER UPDATE |

## Side Effects
- Inserts one row into `profiles`.
- Cascades to `user_profile_lookup` via the `sync_profile_to_user_profile_lookup` trigger on `profiles`.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.handle_new_user_profile()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  profile_exists BOOLEAN;
  user_name TEXT;
  email_prefix TEXT;
  user_role profile_role;
BEGIN
  -- Only create profile if user's email/phone is confirmed
  -- Skip if confirmed_at is NULL (user not yet confirmed)
  IF NEW.confirmed_at IS NULL THEN
    RETURN NEW;
  END IF;

  -- Check if profile already exists for this user (idempotency check)
  SELECT EXISTS (
    SELECT 1 FROM public.profiles WHERE user_id = NEW.id
  ) INTO profile_exists;

  -- If profile already exists, skip creation
  IF profile_exists THEN
    RETURN NEW;
  END IF;

  -- Determine name: use from metadata if available, otherwise extract from email/phone
  -- Check user metadata for name (common fields: name, full_name, display_name)
  user_name := COALESCE(
    NEW.raw_user_meta_data->>'name',
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'display_name'
  );

  -- If no name in metadata, extract from email (part before @)
  IF user_name IS NULL OR user_name = '' THEN
    IF NEW.email IS NOT NULL AND position('@' in NEW.email) > 1 THEN
      email_prefix := split_part(NEW.email, '@', 1);
      -- Capitalize first letter and lowercase the rest
      user_name := upper(substring(email_prefix, 1, 1)) || lower(substring(email_prefix, 2));
    ELSIF NEW.phone IS NOT NULL AND NEW.phone != '' THEN
      user_name := 'User';
    ELSE
      user_name := 'User';
    END IF;
  END IF;

  -- Get role from metadata (role: "PROVIDER" or "CUSTOMER"), default to CUSTOMER if missing/invalid
  user_role := CASE
    WHEN UPPER(TRIM(COALESCE(NEW.raw_user_meta_data->>'role', ''))) = 'PROVIDER' THEN 'PROVIDER'::profile_role
    WHEN UPPER(TRIM(COALESCE(NEW.raw_user_meta_data->>'role', ''))) = 'CUSTOMER' THEN 'CUSTOMER'::profile_role
    ELSE 'CUSTOMER'::profile_role
  END;

  -- Create profile for the confirmed user
  INSERT INTO public.profiles (user_id, name, email, phone, role)
  VALUES (
    NEW.id,
    user_name,
    NEW.email,
    COALESCE(NEW.phone, NEW.raw_user_meta_data->>'phone'),
    user_role
  );

  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- here we are loggin error but not blocking user creation
    RAISE WARNING 'Failed to create profile for user %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$function$
```

## Notes
- Skipped entirely if `confirmed_at IS NULL`.
- Idempotent — checks for existing profile before inserting; safe to re-fire.
- Name resolution order: `raw_user_meta_data.name` → `full_name` → `display_name` → email prefix → `'User'`.
- Role defaults to `CUSTOMER` unless `raw_user_meta_data.role = 'PROVIDER'` (case-insensitive).
- Errors are caught as `WARNING` — user signup is never blocked by a profile creation failure.
