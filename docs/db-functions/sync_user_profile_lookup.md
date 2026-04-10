# sync_user_profile_lookup

## Purpose
Trigger function that keeps `user_profile_lookup` in sync with `profiles` on every INSERT, UPDATE, or DELETE.

## When to Use
Fired automatically — not called directly. Executes AFTER any write on `profiles` that changes `user_id`, `id`, or `phone`.

## Input Parameters
None — receives data via trigger's `NEW` / `OLD` records.

## Output
Returns `trigger`.

## Tables Used

| Table | Operation |
|-------|-----------|
| `user_profile_lookup` | WRITE — upserts on INSERT/UPDATE; deletes on DELETE |

## Used By

| Trigger | Table | Event |
|---------|-------|-------|
| `sync_profile_to_user_profile_lookup` | `profiles` | AFTER INSERT OR UPDATE OF user_id, id, phone OR DELETE |

## Side Effects
- **INSERT / UPDATE** on `profiles` → upserts `(user_id, profile_id, phone)` into `user_profile_lookup`.
- **DELETE** on `profiles` → removes the corresponding row from `user_profile_lookup`.

## SQL Definition

```sql
CREATE OR REPLACE FUNCTION public.sync_user_profile_lookup()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF TG_OP = 'DELETE' THEN
    DELETE FROM public.user_profile_lookup WHERE user_id = OLD.user_id;
    RETURN OLD;
  END IF;
  INSERT INTO public.user_profile_lookup (user_id, profile_id, phone)
  VALUES (NEW.user_id, NEW.id, NEW.phone)
  ON CONFLICT (user_id) DO UPDATE SET profile_id = EXCLUDED.profile_id, phone = EXCLUDED.phone;
  RETURN NEW;
END;
$function$
```

## Notes
- Sole writer to `user_profile_lookup` — all other code must treat that table as read-only.
- Upsert uses `ON CONFLICT (user_id) DO UPDATE` — safe to re-run and handles duplicate fires.
- `get_my_profile_id()` and `get_my_phone()` depend on this function keeping `user_profile_lookup` accurate.
- Trigger only fires on UPDATE when `user_id`, `id`, or `phone` columns change — avoids unnecessary syncs.
