# alertbox

## Purpose
Main application API gateway. Handles subscription purchases (Google, Apple, Razorpay), receipt verification, user management, referrals, provider/customer booking, and credit operations.

## When to Use
- User purchases a subscription via Google Play, Apple App Store, or Razorpay
- Client needs to verify a receipt or purchase token before activating a subscription
- User updates their profile metadata or applies a referral code
- Frontend calls any application-level business logic endpoint
- Provider or customer performs booking-related actions

## Input

### Route Overview

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | `/alertbox/transaction/extract-data` | No | Parse raw payment SMS text into structured data |
| POST | `/alertbox/google/buy` | Yes | Purchase subscription via Google Play |
| POST | `/alertbox/apple/buy` | Yes | Purchase subscription via Apple App Store |
| POST | `/alertbox/razorpay/create-order` | Yes | Create Razorpay one-time payment order |
| POST | `/alertbox/razorpay/create-subscription` | Yes | Create Razorpay recurring subscription |
| POST | `/alertbox/verify/apple` | No | Verify Apple receipt |
| POST | `/alertbox/verify/google` | No | Verify Google purchase token |
| POST | `/alertbox/verify/truecaller` | No | Truecaller OAuth login / signup |
| POST | `/alertbox/verify/trueCaller/call-verification` | No | Truecaller call-based verification |
| PUT | `/alertbox/user/profile/update` | Yes | Update user `name` and `upi_id` metadata |
| PUT | `/alertbox/user/mark-user-as-test` | Yes | Flag user as a test account |
| DELETE | `/alertbox/user/` | Yes | Delete authenticated user |
| POST | `/alertbox/referral/apply` | Yes | Apply a referral code |
| `*` | `/alertbox/provider/*` | Yes | Provider-specific operations |
| `*` | `/alertbox/customer/*` | Yes | Customer-specific operations |
| `*` | `/alertbox/plan/*` | Yes | Subscription plan management (admin) |
| POST | `/alertbox/credits/process-task` | Yes | Check available credits before task |
| POST | `/alertbox/credits/generate-report` | Yes | Deduct credits for report generation |
| POST | `/alertbox/credits/purchase` | Yes | Add credits to user balance |
| GET | `/alertbox/health` | No | Health check |

### Key Input Fields

**Google Buy**
- `packageName` — string — App package name
- `subscriptionId` — uuid — Subscription plan ID
- `purchaseToken` — string — Google Play purchase token

**Apple Buy**
- `subscriptionId` — uuid — Subscription plan ID
- `receiptData` — string — Base64 Apple receipt

**Transaction Extract**
- `text` — string — Raw payment notification text

**Referral Apply**
- `referralCode` — string — Referral code to apply

**User Profile Update**
- `name` — string (optional) — User display name
- `upiId` — string (optional) — User UPI ID

## Output

**Success**
```json
{ "success": true, "data": { ... } }
```

**Failure**
```json
{ "success": false, "message": "Error description" }
```
HTTP status reflects the error type (400, 401, 404, 500).

## Tables Used

| Table | Operation |
|-------|-----------|
| `subscription_plans` | READ — look up plan by ID or platform plan ID |
| `user_subscriptions` | READ / WRITE — check active sub, create new sub |
| `credits` | WRITE — add credit ledger entries |
| `referrals` | WRITE — record referral relationships |
| `user_referral_codes` | READ — look up referral code |
| `profiles` | READ — resolve provider/customer profiles |
| `system_parameters` | READ — version/config checks |
| `appointments` | READ / WRITE — booking operations |
| `auth.users` (via Admin API) | READ / WRITE — user metadata (credits balance) |

## Side Effects

- **Google Play API** — verifies purchase token via Google service account
- **Apple App Store API** — verifies receipt via `itunes.apple.com/verifyReceipt`
- **Razorpay API** — creates orders and subscriptions
- **Truecaller API** — OAuth token exchange and profile fetch
- **Sentry** — all errors are captured with request context
- **Credit balance** — updated in `auth.users.user_metadata.credits` after purchase/deduction
- **Rollover logic** — credit rollover is calculated and applied on subscription renewal

## Called By

- Mobile frontend (iOS / Android) — all purchase, verify, and user management routes
- Admin interface — subscription plan management routes

## Notes

- `verify_jwt: false` — JWT is **not** verified by Supabase at the gateway level; auth is enforced internally via the `auth` middleware on protected routes.
- Credit operations are gated by the `CREDIT_ENABLED` env flag — if disabled, credit checks/deductions are skipped.
- Errors are always returned as JSON, never as plain text.
- Sentry is initialised only when `SENTRY_DSN` is set and `ENVIRONMENT != local`.
