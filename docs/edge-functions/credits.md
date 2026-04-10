# credits

## Purpose
Manages user credit operations — checking balance, deducting credits on service usage, and adding credits on purchase. Acts as a testbed/utility layer for the credit decorator system.

## When to Use
- Before executing a credit-gated task, check if the user has sufficient credits
- After a service is consumed, deduct the corresponding credits
- After a direct (non-subscription) credit purchase, add credits to the user

## Input

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | `/credits/process-task` | Yes | Check credits before performing a task |
| POST | `/credits/generate-report` | Yes | Deduct credits for report generation |
| POST | `/credits/purchase` | Yes | Add credits to user balance |

### `/credits/process-task`
No request body required. Uses the authenticated user context.

### `/credits/generate-report`
| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `credit` | number | Yes | Number of credits to deduct |

### `/credits/purchase`
| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `credit` | number | Yes | Number of credits to add |

## Output

**Success**
```json
{ "success": true, "data": { "balance": 90, "creditRecordId": "uuid" } }
```

**Insufficient credits (process-task)**
```json
{ "success": false, "message": "Insufficient credits. Required: 10, Available: 5" }
```

**Missing field**
```json
{ "success": false, "message": "credit is required" }
```

## Tables Used

| Table | Operation |
|-------|-----------|
| `credits` | WRITE — inserts a ledger entry for every credit transaction (CREDIT or DEBIT) |
| `auth.users` (via Admin API) | READ / WRITE — reads and updates `user_metadata.credits` (the live balance) |

## Side Effects

- **`auth.users.user_metadata.credits`** is updated on every add or deduct operation to reflect the new balance.
- Credit operations are **skipped entirely** when the `CREDIT_ENABLED` env flag is `false` — the underlying handler still runs but no DB writes occur.
- Each transaction writes an audit record to the `credits` table with `transaction_type: CREDIT | DEBIT`, reason, and remaining balance.

## Called By

- Internal — the `@CheckCredit`, `@DeductCredit`, and `@AddCredit` decorators are reused across `alertbox` and `hooks` functions.
- Frontend — via `alertbox` function which mounts these routes under `/alertbox/credits/*`.

## Notes

- `verify_jwt: true` — Supabase enforces JWT validation at the gateway before the function is invoked.
- The `credits` table is an **append-only ledger** — balances are never updated in-place; each event adds a new row.
- The live balance is stored in `auth.users.user_metadata.credits` for fast reads without querying the ledger.
- `@CheckCredit` requires exactly 10 credits for `process-task` (hardcoded in the decorator call). Adjust at the call site for different thresholds.
- Rollover credit logic (from subscription plans) is handled in the `@AddCredit` decorator, not in this function directly.
