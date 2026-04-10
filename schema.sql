


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE SCHEMA IF NOT EXISTS "public";


ALTER SCHEMA "public" OWNER TO "postgres";


CREATE TYPE "public"."app_platform_enum" AS ENUM (
    'GOOGLE',
    'APPLE'
);


ALTER TYPE "public"."app_platform_enum" OWNER TO "postgres";


CREATE TYPE "public"."appointment_status" AS ENUM (
    'pending',
    'confirmed',
    'completed',
    'cancelled',
    'no-show'
);


ALTER TYPE "public"."appointment_status" OWNER TO "postgres";


CREATE TYPE "public"."credit_category_enum" AS ENUM (
    'PURCHASE',
    'SUBSCRIPTION'
);


ALTER TYPE "public"."credit_category_enum" OWNER TO "postgres";


CREATE TYPE "public"."credit_transaction_type_enum" AS ENUM (
    'CREDIT',
    'DEBIT'
);


ALTER TYPE "public"."credit_transaction_type_enum" OWNER TO "postgres";


CREATE TYPE "public"."invitation_status" AS ENUM (
    'pending',
    'accepted',
    'revoked'
);


ALTER TYPE "public"."invitation_status" OWNER TO "postgres";


CREATE TYPE "public"."payment_state" AS ENUM (
    'PENDING',
    'PAID',
    'FREE_TRIAL'
);


ALTER TYPE "public"."payment_state" OWNER TO "postgres";


CREATE TYPE "public"."platform_enum" AS ENUM (
    'ANDROID',
    'IOS',
    'WEB'
);


ALTER TYPE "public"."platform_enum" OWNER TO "postgres";


CREATE TYPE "public"."profile_role" AS ENUM (
    'PROVIDER',
    'CUSTOMER'
);


ALTER TYPE "public"."profile_role" OWNER TO "postgres";


CREATE TYPE "public"."rollover_expiry_strategy" AS ENUM (
    'noExpiry',
    'NextCycleOnly'
);


ALTER TYPE "public"."rollover_expiry_strategy" OWNER TO "postgres";


CREATE TYPE "public"."subscription_platform_mode" AS ENUM (
    'google',
    'apple'
);


ALTER TYPE "public"."subscription_platform_mode" OWNER TO "postgres";


CREATE TYPE "public"."system_parameter_category" AS ENUM (
    'VERSION',
    'TEST_USER'
);


ALTER TYPE "public"."system_parameter_category" OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."find_user_by_phone"("phone_number" "text") RETURNS "jsonb"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'auth', 'public'
    AS $$
  select to_jsonb(u.*)
  from auth.users u
  where u.phone = phone_number
  limit 1;
$$;


ALTER FUNCTION "public"."find_user_by_phone"("phone_number" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_invitation_with_provider"("p_invitation_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_invitation record;
  v_provider    record;
  v_my_pid     uuid;
  v_my_phone   text;
BEGIN
  v_my_pid   := (SELECT profile_id FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1);
  v_my_phone := (SELECT phone FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1);

  SELECT * INTO v_invitation
  FROM customer_invitations
  WHERE id = p_invitation_id
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  -- Allow if caller is the provider or the invited customer
  IF v_invitation.provider_profile_id <> v_my_pid AND (v_my_phone IS NULL OR v_invitation.invited_phone <> v_my_phone) THEN
    RETURN NULL;
  END IF;

  SELECT id, user_id, name, business_name, phone, email, role, timezone, default_language,
         category_id, universal_booking_slug, default_slot_duration, schedule_config, booking_config
  INTO v_provider
  FROM profiles
  WHERE id = v_invitation.provider_profile_id
  LIMIT 1;

  RETURN jsonb_build_object(
    'invitation', to_jsonb(v_invitation),
    'provider',   to_jsonb(v_provider)
  );
END;
$$;


ALTER FUNCTION "public"."get_invitation_with_provider"("p_invitation_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_phone"() RETURNS "text"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT phone FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1;
$$;


ALTER FUNCTION "public"."get_my_phone"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_phone_from_auth"() RETURNS "text"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'auth'
    AS $$
  SELECT COALESCE(phone::text, raw_user_meta_data->>'phone') FROM auth.users WHERE id = auth.uid() LIMIT 1;
$$;


ALTER FUNCTION "public"."get_my_phone_from_auth"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_profile_id"() RETURNS "uuid"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT profile_id FROM public.user_profile_lookup WHERE user_id = auth.uid() LIMIT 1;
$$;


ALTER FUNCTION "public"."get_my_profile_id"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_profile_phone"() RETURNS "text"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT phone FROM profiles WHERE user_id = auth.uid() LIMIT 1;
$$;


ALTER FUNCTION "public"."get_my_profile_phone"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."profiles" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid",
    "name" "text",
    "role" "public"."profile_role" DEFAULT 'PROVIDER'::"public"."profile_role" NOT NULL,
    "business_name" "text",
    "phone" "text",
    "email" "text",
    "timezone" "text",
    "default_language" "text",
    "category_id" "uuid",
    "universal_booking_slug" "text",
    "default_slot_duration" integer DEFAULT 30,
    "schedule_config" "jsonb",
    "booking_config" "jsonb",
    "service_usage_count" integer DEFAULT 0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."profiles" OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_provider_profile_by_invitation"("p_invitation_id" "uuid") RETURNS SETOF "public"."profiles"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  SELECT p.*
  FROM profiles p
  JOIN customer_invitations ci ON ci.provider_profile_id = p.id
  WHERE ci.id = p_invitation_id
    AND p.role = 'PROVIDER'
    AND ci.invited_phone = public.get_my_phone_from_auth();
$$;


ALTER FUNCTION "public"."get_provider_profile_by_invitation"("p_invitation_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."handle_new_user_profile"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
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
$$;


ALTER FUNCTION "public"."handle_new_user_profile"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."handle_new_user_referral_code"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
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
$$;


ALTER FUNCTION "public"."handle_new_user_referral_code"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."preset_phone_otp"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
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
$$;


ALTER FUNCTION "public"."preset_phone_otp"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."sync_user_profile_lookup"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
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
$$;


ALTER FUNCTION "public"."sync_user_profile_lookup"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_updated_at_column"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."update_updated_at_column"() OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."app_reviews" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid",
    "rating" integer NOT NULL,
    "review_text" "text",
    "platform" "public"."app_platform_enum",
    "is_visible" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    CONSTRAINT "app_reviews_rating_check" CHECK ((("rating" >= 1) AND ("rating" <= 5)))
);


ALTER TABLE "public"."app_reviews" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."appointments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "provider_profile_id" "uuid" NOT NULL,
    "customer_profile_id" "uuid",
    "service_id" "uuid",
    "customer_name" "text" NOT NULL,
    "customer_phone" "text" NOT NULL,
    "provider_name_snapshot" "text",
    "provider_category_snapshot" "text",
    "start_time" timestamp with time zone NOT NULL,
    "end_time" timestamp with time zone NOT NULL,
    "timezone" "text" NOT NULL,
    "status" "public"."appointment_status" DEFAULT 'pending'::"public"."appointment_status" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "rescheduled_start_time" timestamp with time zone,
    "rescheduled_end_time" timestamp with time zone
);


ALTER TABLE "public"."appointments" OWNER TO "postgres";


COMMENT ON COLUMN "public"."appointments"."rescheduled_start_time" IS 'Actual rescheduled start time after delays. NULL = no delay, use original start_time';



COMMENT ON COLUMN "public"."appointments"."rescheduled_end_time" IS 'Actual rescheduled end time after delays. NULL = no delay, use original end_time';



CREATE TABLE IF NOT EXISTS "public"."credits" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "subscription_id" "uuid",
    "credits" integer NOT NULL,
    "remaining_credits" integer NOT NULL,
    "category" "public"."credit_category_enum" NOT NULL,
    "transaction_type" "public"."credit_transaction_type_enum" NOT NULL,
    "reason" "text",
    "expiry_date" timestamp with time zone,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "createdby" "uuid",
    "updatedby" "uuid",
    "rollover_credit" integer DEFAULT 0,
    CONSTRAINT "check_credits_not_zero" CHECK (("credits" <> 0)),
    CONSTRAINT "check_remaining_credits_not_negative" CHECK (("remaining_credits" >= 0))
);


ALTER TABLE "public"."credits" OWNER TO "postgres";


COMMENT ON COLUMN "public"."credits"."rollover_credit" IS 'Number of credits that were rolled over from previous cycle';



CREATE TABLE IF NOT EXISTS "public"."customer_invitations" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "provider_profile_id" "uuid" NOT NULL,
    "invited_phone" "text" NOT NULL,
    "invited_name" "text",
    "status" "public"."invitation_status" DEFAULT 'pending'::"public"."invitation_status" NOT NULL,
    "invitation_token" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "generation_count" integer DEFAULT 1 NOT NULL,
    "is_blocked" boolean DEFAULT false NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "accepted_at" timestamp with time zone,
    "phone_verification_snapshot" "jsonb"
);


ALTER TABLE "public"."customer_invitations" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."device_tokens" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "device_token" character varying(255) NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "platform" "public"."platform_enum",
    "is_active" boolean DEFAULT false
);


ALTER TABLE "public"."device_tokens" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."master_categories" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "key" "text" NOT NULL,
    "label" "text" NOT NULL,
    "image" "text",
    "description" "text",
    "is_active" boolean DEFAULT true NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."master_categories" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."master_services" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "category_id" "uuid" NOT NULL,
    "key" "text" NOT NULL,
    "label" "text" NOT NULL,
    "description" "text",
    "is_active" boolean DEFAULT true NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."master_services" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."referrals" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "referral_code_id" "uuid" NOT NULL,
    "referrer" "uuid" NOT NULL,
    "referred" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."referrals" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."services" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "provider_profile_id" "uuid" NOT NULL,
    "master_service_id" "uuid" NOT NULL,
    "master_category_id" "uuid" NOT NULL,
    "name" "text" NOT NULL,
    "description" "text",
    "duration" integer NOT NULL,
    "price" integer,
    "is_active" boolean DEFAULT true NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."services" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."subscription_plans" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "title" character varying(255) NOT NULL,
    "mode" "public"."subscription_platform_mode" NOT NULL,
    "amount" numeric(10,2) NOT NULL,
    "currency" character varying(255) DEFAULT 'INR'::character varying NOT NULL,
    "google_plan_id" character varying(255),
    "apple_plan_id" character varying(255),
    "is_display" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "duration_days" integer NOT NULL,
    "credits" integer DEFAULT 0,
    "allow_rollover" boolean DEFAULT false,
    "rollover_expiry_strategy" "public"."rollover_expiry_strategy" DEFAULT 'noExpiry'::"public"."rollover_expiry_strategy",
    "max_rollover_credits_per_cycle" integer,
    CONSTRAINT "check_platform_ids_match_mode" CHECK (((("mode" = 'google'::"public"."subscription_platform_mode") AND ("google_plan_id" IS NOT NULL)) OR (("mode" = 'apple'::"public"."subscription_platform_mode") AND ("apple_plan_id" IS NOT NULL)))),
    CONSTRAINT "subscription_plans_currency_check" CHECK ((("currency")::"text" = ANY ((ARRAY['INR'::character varying, 'USD'::character varying])::"text"[])))
);


ALTER TABLE "public"."subscription_plans" OWNER TO "postgres";


COMMENT ON COLUMN "public"."subscription_plans"."duration_days" IS 'Subscription duration in days (e.g., 30 for monthly, 365 for annual). Required field.';



COMMENT ON COLUMN "public"."subscription_plans"."credits" IS 'Number of credits granted per subscription period (e.g., 100 credits per month)';



COMMENT ON COLUMN "public"."subscription_plans"."allow_rollover" IS 'Whether unused credits can rollover to next billing cycle';



COMMENT ON COLUMN "public"."subscription_plans"."rollover_expiry_strategy" IS 'Strategy for rollover credit expiry: noExpiry (credits never expire) or NextCycleOnly (credits expire at end of next cycle). Default is noExpiry.';



COMMENT ON COLUMN "public"."subscription_plans"."max_rollover_credits_per_cycle" IS 'Maximum number of credits that can rollover per cycle. NULL means no limit.';



CREATE TABLE IF NOT EXISTS "public"."system_parameters" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "app_id" character varying(255),
    "version" character varying(255),
    "is_check_for_tester" boolean DEFAULT false,
    "is_active" boolean DEFAULT true,
    "category" "public"."system_parameter_category" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."system_parameters" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."user_profile_lookup" (
    "user_id" "uuid" NOT NULL,
    "profile_id" "uuid" NOT NULL,
    "phone" "text"
);


ALTER TABLE "public"."user_profile_lookup" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."user_referral_codes" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "referral_code" character varying(7) NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."user_referral_codes" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."user_subscriptions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "subscription_id" "uuid" NOT NULL,
    "platform" character varying(255) NOT NULL,
    "purchase_token" character varying(255),
    "order_id" character varying(255),
    "receipt_data" "text",
    "original_transaction_id" character varying(255),
    "transaction_id" character varying(255),
    "subscription_start_at" timestamp with time zone NOT NULL,
    "subscription_end_at" timestamp with time zone NOT NULL,
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "payment_state" "public"."payment_state",
    "rollover_credits_left" integer DEFAULT 0,
    CONSTRAINT "check_platform_fields_match" CHECK ((((("platform")::"text" = 'google'::"text") AND ("purchase_token" IS NOT NULL) AND ("order_id" IS NOT NULL)) OR ((("platform")::"text" = 'apple'::"text") AND ("receipt_data" IS NOT NULL) AND ("original_transaction_id" IS NOT NULL)))),
    CONSTRAINT "user_subscriptions_platform_check" CHECK ((("platform")::"text" = ANY ((ARRAY['google'::character varying, 'apple'::character varying])::"text"[])))
);


ALTER TABLE "public"."user_subscriptions" OWNER TO "postgres";


COMMENT ON COLUMN "public"."user_subscriptions"."rollover_credits_left" IS 'Number of rollover credits remaining for this subscription';



ALTER TABLE ONLY "public"."app_reviews"
    ADD CONSTRAINT "app_reviews_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."credits"
    ADD CONSTRAINT "credits_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."customer_invitations"
    ADD CONSTRAINT "customer_invitations_invitation_token_key" UNIQUE ("invitation_token");



ALTER TABLE ONLY "public"."customer_invitations"
    ADD CONSTRAINT "customer_invitations_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."device_tokens"
    ADD CONSTRAINT "device_tokens_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."device_tokens"
    ADD CONSTRAINT "device_tokens_user_id_device_token_key" UNIQUE ("user_id", "device_token");



ALTER TABLE ONLY "public"."master_categories"
    ADD CONSTRAINT "master_categories_key_key" UNIQUE ("key");



ALTER TABLE ONLY "public"."master_categories"
    ADD CONSTRAINT "master_categories_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."master_services"
    ADD CONSTRAINT "master_services_key_key" UNIQUE ("key");



ALTER TABLE ONLY "public"."master_services"
    ADD CONSTRAINT "master_services_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_universal_booking_slug_key" UNIQUE ("universal_booking_slug");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_user_id_key" UNIQUE ("user_id");



ALTER TABLE ONLY "public"."referrals"
    ADD CONSTRAINT "referrals_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."services"
    ADD CONSTRAINT "services_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."subscription_plans"
    ADD CONSTRAINT "subscription_plans_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."system_parameters"
    ADD CONSTRAINT "system_parameters_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."user_profile_lookup"
    ADD CONSTRAINT "user_profile_lookup_pkey" PRIMARY KEY ("user_id");



ALTER TABLE ONLY "public"."user_referral_codes"
    ADD CONSTRAINT "user_referral_codes_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."user_referral_codes"
    ADD CONSTRAINT "user_referral_codes_referral_code_key" UNIQUE ("referral_code");



ALTER TABLE ONLY "public"."user_referral_codes"
    ADD CONSTRAINT "user_referral_codes_user_id_key" UNIQUE ("user_id");



ALTER TABLE ONLY "public"."user_subscriptions"
    ADD CONSTRAINT "user_subscriptions_pkey" PRIMARY KEY ("id");



CREATE INDEX "idx_app_reviews_user_id" ON "public"."app_reviews" USING "btree" ("user_id");



CREATE INDEX "idx_appointments_provider_date" ON "public"."appointments" USING "btree" ("provider_profile_id", "start_time");



CREATE INDEX "idx_credits_user_created" ON "public"."credits" USING "btree" ("user_id", "created_at" DESC);



CREATE INDEX "idx_customer_invitations_invited_phone" ON "public"."customer_invitations" USING "btree" ("invited_phone");



CREATE INDEX "idx_device_tokens_device_token" ON "public"."device_tokens" USING "btree" ("device_token");



CREATE INDEX "idx_device_tokens_user_id" ON "public"."device_tokens" USING "btree" ("user_id");



CREATE INDEX "idx_master_services_category_id" ON "public"."master_services" USING "btree" ("category_id");



CREATE INDEX "idx_profiles_category_id" ON "public"."profiles" USING "btree" ("category_id");



CREATE INDEX "idx_referrals_referred" ON "public"."referrals" USING "btree" ("referred");



CREATE INDEX "idx_referrals_referrer" ON "public"."referrals" USING "btree" ("referrer");



CREATE INDEX "idx_services_master_category_id" ON "public"."services" USING "btree" ("master_category_id");



CREATE INDEX "idx_subscription_plans_apple_plan_id" ON "public"."subscription_plans" USING "btree" ("apple_plan_id");



CREATE UNIQUE INDEX "idx_subscription_plans_apple_plan_id_unique" ON "public"."subscription_plans" USING "btree" ("apple_plan_id") WHERE ("apple_plan_id" IS NOT NULL);



CREATE INDEX "idx_subscription_plans_google_plan_id" ON "public"."subscription_plans" USING "btree" ("google_plan_id");



CREATE UNIQUE INDEX "idx_subscription_plans_google_plan_id_unique" ON "public"."subscription_plans" USING "btree" ("google_plan_id") WHERE ("google_plan_id" IS NOT NULL);



CREATE INDEX "idx_subscription_plans_is_display" ON "public"."subscription_plans" USING "btree" ("is_display");



CREATE INDEX "idx_subscription_plans_mode" ON "public"."subscription_plans" USING "btree" ("mode");



CREATE INDEX "idx_subscription_plans_mode_display" ON "public"."subscription_plans" USING "btree" ("mode", "is_display");



CREATE INDEX "idx_user_referral_codes_referral_code" ON "public"."user_referral_codes" USING "btree" ("referral_code");



CREATE INDEX "idx_user_referral_codes_user_id" ON "public"."user_referral_codes" USING "btree" ("user_id");



CREATE INDEX "idx_user_subscriptions_is_active" ON "public"."user_subscriptions" USING "btree" ("is_active");



CREATE INDEX "idx_user_subscriptions_original_transaction_id" ON "public"."user_subscriptions" USING "btree" ("original_transaction_id");



CREATE UNIQUE INDEX "idx_user_subscriptions_original_transaction_id_unique" ON "public"."user_subscriptions" USING "btree" ("original_transaction_id") WHERE ("original_transaction_id" IS NOT NULL);



CREATE INDEX "idx_user_subscriptions_platform" ON "public"."user_subscriptions" USING "btree" ("platform");



CREATE INDEX "idx_user_subscriptions_purchase_token" ON "public"."user_subscriptions" USING "btree" ("purchase_token");



CREATE UNIQUE INDEX "idx_user_subscriptions_purchase_token_unique" ON "public"."user_subscriptions" USING "btree" ("purchase_token") WHERE ("purchase_token" IS NOT NULL);



CREATE INDEX "idx_user_subscriptions_subscription_end_at" ON "public"."user_subscriptions" USING "btree" ("subscription_end_at");



CREATE INDEX "idx_user_subscriptions_subscription_id" ON "public"."user_subscriptions" USING "btree" ("subscription_id");



CREATE INDEX "idx_user_subscriptions_subscription_start_at" ON "public"."user_subscriptions" USING "btree" ("subscription_start_at");



CREATE INDEX "idx_user_subscriptions_transaction_id" ON "public"."user_subscriptions" USING "btree" ("transaction_id");



CREATE INDEX "idx_user_subscriptions_user_active" ON "public"."user_subscriptions" USING "btree" ("user_id", "is_active");



CREATE INDEX "idx_user_subscriptions_user_id" ON "public"."user_subscriptions" USING "btree" ("user_id");



CREATE OR REPLACE TRIGGER "sync_profile_to_user_profile_lookup" AFTER INSERT OR DELETE OR UPDATE OF "user_id", "id", "phone" ON "public"."profiles" FOR EACH ROW EXECUTE FUNCTION "public"."sync_user_profile_lookup"();



CREATE OR REPLACE TRIGGER "update_app_reviews_updated_at" BEFORE UPDATE ON "public"."app_reviews" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_credits_updated_at" BEFORE UPDATE ON "public"."credits" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_device_tokens_updated_at" BEFORE UPDATE ON "public"."device_tokens" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_referrals_updated_at" BEFORE UPDATE ON "public"."referrals" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_services_updated_at" BEFORE UPDATE ON "public"."services" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_subscription_plans_updated_at" BEFORE UPDATE ON "public"."subscription_plans" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_system_parameters_updated_at" BEFORE UPDATE ON "public"."system_parameters" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_user_referral_codes_updated_at" BEFORE UPDATE ON "public"."user_referral_codes" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



CREATE OR REPLACE TRIGGER "update_user_subscriptions_updated_at" BEFORE UPDATE ON "public"."user_subscriptions" FOR EACH ROW EXECUTE FUNCTION "public"."update_updated_at_column"();



ALTER TABLE ONLY "public"."app_reviews"
    ADD CONSTRAINT "app_reviews_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_customer_profile_id_fkey" FOREIGN KEY ("customer_profile_id") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_provider_profile_id_fkey" FOREIGN KEY ("provider_profile_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_service_id_fkey" FOREIGN KEY ("service_id") REFERENCES "public"."master_services"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."credits"
    ADD CONSTRAINT "credits_createdby_fkey" FOREIGN KEY ("createdby") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."credits"
    ADD CONSTRAINT "credits_subscription_id_fkey" FOREIGN KEY ("subscription_id") REFERENCES "public"."user_subscriptions"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."credits"
    ADD CONSTRAINT "credits_updatedby_fkey" FOREIGN KEY ("updatedby") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."credits"
    ADD CONSTRAINT "credits_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."customer_invitations"
    ADD CONSTRAINT "customer_invitations_provider_profile_id_fkey" FOREIGN KEY ("provider_profile_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."device_tokens"
    ADD CONSTRAINT "device_tokens_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."master_services"
    ADD CONSTRAINT "master_services_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "public"."master_categories"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "public"."master_categories"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."referrals"
    ADD CONSTRAINT "referrals_referral_code_id_fkey" FOREIGN KEY ("referral_code_id") REFERENCES "public"."user_referral_codes"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."referrals"
    ADD CONSTRAINT "referrals_referred_fkey" FOREIGN KEY ("referred") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."referrals"
    ADD CONSTRAINT "referrals_referrer_fkey" FOREIGN KEY ("referrer") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."services"
    ADD CONSTRAINT "services_master_category_id_fkey" FOREIGN KEY ("master_category_id") REFERENCES "public"."master_categories"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."services"
    ADD CONSTRAINT "services_master_service_id_fkey" FOREIGN KEY ("master_service_id") REFERENCES "public"."master_services"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."services"
    ADD CONSTRAINT "services_provider_profile_id_fkey" FOREIGN KEY ("provider_profile_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."user_profile_lookup"
    ADD CONSTRAINT "user_profile_lookup_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."user_referral_codes"
    ADD CONSTRAINT "user_referral_codes_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."user_subscriptions"
    ADD CONSTRAINT "user_subscriptions_subscription_id_fkey" FOREIGN KEY ("subscription_id") REFERENCES "public"."subscription_plans"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."user_subscriptions"
    ADD CONSTRAINT "user_subscriptions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



CREATE POLICY "Anon can read customer invitations" ON "public"."customer_invitations" FOR SELECT TO "anon" USING (true);



CREATE POLICY "Anon can update customer invitations" ON "public"."customer_invitations" FOR UPDATE TO "anon" USING (true) WITH CHECK (true);



CREATE POLICY "Anon can view profiles" ON "public"."profiles" FOR SELECT TO "anon" USING (true);



CREATE POLICY "Anyone can view active subscription plans" ON "public"."subscription_plans" FOR SELECT USING (("is_display" = true));



CREATE POLICY "Anyone can view system parameters" ON "public"."system_parameters" FOR SELECT USING (true);



CREATE POLICY "Authenticated users can create referrals" ON "public"."referrals" FOR INSERT WITH CHECK (("referrer" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Authenticated users can create their own reviews" ON "public"."app_reviews" FOR INSERT WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Authenticated users can delete system parameters" ON "public"."system_parameters" FOR DELETE USING (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Authenticated users can insert system parameters" ON "public"."system_parameters" FOR INSERT WITH CHECK (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Authenticated users can update system parameters" ON "public"."system_parameters" FOR UPDATE USING (("auth"."role"() = 'authenticated'::"text")) WITH CHECK (("auth"."role"() = 'authenticated'::"text"));



CREATE POLICY "Customers can view their provider profiles" ON "public"."profiles" FOR SELECT TO "authenticated" USING ((("role" = 'PROVIDER'::"public"."profile_role") AND ("id" IN ( SELECT "customer_invitations"."provider_profile_id"
   FROM "public"."customer_invitations"
  WHERE ("customer_invitations"."invited_phone" = "public"."get_my_phone_from_auth"())))));



CREATE POLICY "Invited customers can view invitations sent to them" ON "public"."customer_invitations" FOR SELECT TO "authenticated" USING (("invited_phone" = ( SELECT "profiles"."phone"
   FROM "public"."profiles"
  WHERE ("profiles"."user_id" = "auth"."uid"()))));



CREATE POLICY "Providers can delete their own appointments" ON "public"."appointments" FOR DELETE TO "authenticated" USING (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Providers can delete their own services" ON "public"."services" FOR DELETE TO "authenticated" USING (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Providers can insert their own services" ON "public"."services" FOR INSERT TO "authenticated" WITH CHECK (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Providers can update their own services" ON "public"."services" FOR UPDATE TO "authenticated" USING (("provider_profile_id" = "public"."get_my_profile_id"())) WITH CHECK (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Providers can view their own customer invitations" ON "public"."customer_invitations" FOR SELECT TO "authenticated" USING (("provider_profile_id" IN ( SELECT "profiles"."id"
   FROM "public"."profiles"
  WHERE ("profiles"."user_id" = "auth"."uid"()))));



CREATE POLICY "Providers can view their own services" ON "public"."services" FOR SELECT TO "authenticated" USING (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Public can read master categories" ON "public"."master_categories" FOR SELECT TO "authenticated", "anon" USING (true);



CREATE POLICY "Public can read master services" ON "public"."master_services" FOR SELECT TO "authenticated", "anon" USING (true);



CREATE POLICY "Users can create their own appointments" ON "public"."appointments" FOR INSERT TO "authenticated" WITH CHECK ((("provider_profile_id" = "public"."get_my_profile_id"()) OR ("customer_profile_id" = "public"."get_my_profile_id"())));



CREATE POLICY "Users can create their own customer invitations" ON "public"."customer_invitations" FOR INSERT TO "authenticated" WITH CHECK (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Users can create their own subscriptions" ON "public"."user_subscriptions" FOR INSERT WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can delete their own customer invitations" ON "public"."customer_invitations" FOR DELETE TO "authenticated" USING (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Users can delete their own device tokens" ON "public"."device_tokens" FOR DELETE USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can delete their own profile" ON "public"."profiles" FOR DELETE TO "authenticated" USING (("user_id" = "auth"."uid"()));



CREATE POLICY "Users can insert their own device tokens" ON "public"."device_tokens" FOR INSERT WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can update their own appointments" ON "public"."appointments" FOR UPDATE TO "authenticated" USING ((("provider_profile_id" = "public"."get_my_profile_id"()) OR ("customer_profile_id" = "public"."get_my_profile_id"()))) WITH CHECK ((("provider_profile_id" = "public"."get_my_profile_id"()) OR ("customer_profile_id" = "public"."get_my_profile_id"())));



CREATE POLICY "Users can update their own customer invitations" ON "public"."customer_invitations" FOR UPDATE TO "authenticated" USING (("provider_profile_id" = "public"."get_my_profile_id"())) WITH CHECK (("provider_profile_id" = "public"."get_my_profile_id"()));



CREATE POLICY "Users can update their own device tokens" ON "public"."device_tokens" FOR UPDATE USING (("user_id" = ( SELECT "auth"."uid"() AS "uid"))) WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can update their own profile" ON "public"."profiles" FOR UPDATE TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "Users can update their own subscriptions" ON "public"."user_subscriptions" FOR UPDATE USING (("user_id" = ( SELECT "auth"."uid"() AS "uid"))) WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can view their own appointments" ON "public"."appointments" FOR SELECT TO "authenticated" USING ((("provider_profile_id" = "public"."get_my_profile_id"()) OR ("customer_profile_id" = "public"."get_my_profile_id"())));



CREATE POLICY "Users can view their own credits" ON "public"."credits" FOR SELECT USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can view their own customer invitations" ON "public"."customer_invitations" FOR SELECT TO "authenticated" USING ((("provider_profile_id" = "public"."get_my_profile_id"()) OR (("invited_phone" IS NOT NULL) AND ("invited_phone" = "public"."get_my_phone"()))));



CREATE POLICY "Users can view their own device tokens" ON "public"."device_tokens" FOR SELECT USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can view their own profile" ON "public"."profiles" FOR SELECT TO "authenticated" USING (("user_id" = "auth"."uid"()));



CREATE POLICY "Users can view their own referral code" ON "public"."user_referral_codes" FOR SELECT USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can view their own referrals" ON "public"."referrals" FOR SELECT USING ((("referrer" = ( SELECT "auth"."uid"() AS "uid")) OR ("referred" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "Users can view their own reviews" ON "public"."app_reviews" FOR SELECT USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can view their own subscriptions" ON "public"."user_subscriptions" FOR SELECT USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));



CREATE POLICY "Users can view visible reviews" ON "public"."app_reviews" FOR SELECT USING (("is_visible" = true));



ALTER TABLE "public"."app_reviews" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."appointments" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."credits" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."customer_invitations" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."device_tokens" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."master_categories" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."master_services" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."referrals" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."services" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."subscription_plans" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."system_parameters" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."user_referral_codes" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."user_subscriptions" ENABLE ROW LEVEL SECURITY;


REVOKE USAGE ON SCHEMA "public" FROM PUBLIC;
GRANT ALL ON SCHEMA "public" TO PUBLIC;
GRANT USAGE ON SCHEMA "public" TO "service_role";



GRANT ALL ON FUNCTION "public"."find_user_by_phone"("phone_number" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."find_user_by_phone"("phone_number" "text") TO "anon";
GRANT ALL ON FUNCTION "public"."find_user_by_phone"("phone_number" "text") TO "service_role";



GRANT ALL ON FUNCTION "public"."get_invitation_with_provider"("p_invitation_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_invitation_with_provider"("p_invitation_id" "uuid") TO "anon";



GRANT ALL ON FUNCTION "public"."get_my_phone"() TO "authenticated";



GRANT ALL ON FUNCTION "public"."get_my_profile_id"() TO "authenticated";



GRANT SELECT ON TABLE "public"."profiles" TO "anon";
GRANT SELECT,DELETE,UPDATE ON TABLE "public"."profiles" TO "authenticated";
GRANT ALL ON TABLE "public"."profiles" TO "service_role";



GRANT ALL ON FUNCTION "public"."get_provider_profile_by_invitation"("p_invitation_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_provider_profile_by_invitation"("p_invitation_id" "uuid") TO "anon";



GRANT ALL ON FUNCTION "public"."handle_new_user_profile"() TO "service_role";



GRANT ALL ON FUNCTION "public"."handle_new_user_referral_code"() TO "service_role";



GRANT ALL ON FUNCTION "public"."preset_phone_otp"() TO "service_role";



GRANT ALL ON FUNCTION "public"."update_updated_at_column"() TO "service_role";



GRANT SELECT,INSERT ON TABLE "public"."app_reviews" TO "authenticated";
GRANT SELECT ON TABLE "public"."app_reviews" TO "anon";
GRANT ALL ON TABLE "public"."app_reviews" TO "service_role";



GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."appointments" TO "authenticated";
GRANT ALL ON TABLE "public"."appointments" TO "service_role";



GRANT ALL ON TABLE "public"."credits" TO "service_role";



GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."customer_invitations" TO "authenticated";
GRANT SELECT,UPDATE ON TABLE "public"."customer_invitations" TO "anon";
GRANT ALL ON TABLE "public"."customer_invitations" TO "service_role";



GRANT ALL ON TABLE "public"."device_tokens" TO "service_role";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."device_tokens" TO "authenticated";
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."device_tokens" TO "anon";



GRANT SELECT ON TABLE "public"."master_categories" TO "anon";
GRANT SELECT ON TABLE "public"."master_categories" TO "authenticated";
GRANT ALL ON TABLE "public"."master_categories" TO "service_role";



GRANT SELECT ON TABLE "public"."master_services" TO "anon";
GRANT SELECT ON TABLE "public"."master_services" TO "authenticated";
GRANT ALL ON TABLE "public"."master_services" TO "service_role";



GRANT ALL ON TABLE "public"."referrals" TO "service_role";



GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE "public"."services" TO "authenticated";
GRANT ALL ON TABLE "public"."services" TO "service_role";



GRANT ALL ON TABLE "public"."subscription_plans" TO "service_role";



GRANT ALL ON TABLE "public"."system_parameters" TO "service_role";



GRANT ALL ON TABLE "public"."user_profile_lookup" TO "service_role";



GRANT ALL ON TABLE "public"."user_referral_codes" TO "service_role";



GRANT ALL ON TABLE "public"."user_subscriptions" TO "service_role";



ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";



ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";




