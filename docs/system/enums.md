# Enums

All custom enum types defined in the `public` schema. Must be created before any tables that reference them during migration.

---

## app_platform_enum
Used in `app_reviews.platform` — identifies the app store platform of a review.
- `GOOGLE`
- `APPLE`

---

## appointment_status
Used in `appointments.status` — lifecycle state of an appointment.
- `pending`
- `confirmed`
- `completed`
- `cancelled`
- `no-show`

---

## credit_category_enum
Used in `credits.category` — source/type of a credit entry.
- `PURCHASE`
- `SUBSCRIPTION`

---

## credit_transaction_type_enum
Used in `credits.transaction_type` — direction of a credit transaction.
- `CREDIT`
- `DEBIT`

---

## invitation_status
Used in `customer_invitations.status` — lifecycle state of a customer invitation.
- `pending`
- `accepted`
- `revoked`

---

## payment_state
Used in `user_subscriptions.payment_state` — current payment status of a subscription.
- `PENDING`
- `PAID`
- `FREE_TRIAL`

---

## platform_enum
Used in `device_tokens.platform` — device platform for push notifications.
- `ANDROID`
- `IOS`
- `WEB`

---

## profile_role
Used in `profiles.role` — application-level role of a user.
- `PROVIDER`
- `CUSTOMER`

---

## rollover_expiry_strategy
Used in `subscription_plans.rollover_expiry_strategy` — controls how rolled-over credits expire.
- `noExpiry`
- `NextCycleOnly`

---

## subscription_platform_mode
Used in `subscription_plans.mode` — identifies the in-app purchase platform for a plan.
- `google`
- `apple`

---

## system_parameter_category
Used in `system_parameters.category` — groups system config parameters by type.
- `VERSION`
- `TEST_USER`

---

## Notes
- Enums must be created before tables during migration.
- Values are case-sensitive — match exactly as listed (mixed case like `noExpiry` and `NextCycleOnly` must be preserved).
- `subscription_platform_mode` uses lowercase (`google`, `apple`) while `app_platform_enum` uses uppercase (`GOOGLE`, `APPLE`) — do not conflate them.
- `profile_role` values (`PROVIDER`, `CUSTOMER`) are application-level roles, not PostgreSQL roles — see `docs/auth/roles.md`.
