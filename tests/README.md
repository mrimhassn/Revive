# ReVive E2E Test Harness

Black-box HTTP tests for the ReVive backend and ML service. The harness uses only
the Python 3.11 standard library; no packages need to be installed.

## Prerequisites

1. ML service running at `http://127.0.0.1:8000`:
   ```powershell
   cd ML
   .venv\Scripts\python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
   ```
2. Backend running at `http://localhost:5105` with the HTTP profile:
   ```powershell
   dotnet run --launch-profile http
   ```
3. SQL Server LocalDB database `ReViveDB` reachable. The harness uses read-only
   queries plus strictly scoped timestamp updates on disposable E2E assessment
   rows (cooldown and 168-hour tests) and disposable E2E alert rows (24-hour
   repeat and day-rollover tests).
4. Optional: `sqlcmd` on `PATH`. If it is missing, SQL checks report `SKIP`
   instead of silently passing. Run those queries separately and report them.
5. For ML failure-path tests only: an isolated backend and the error-path stub
   described below. Never point the isolated backend at the real ML service.

## Run

From the repository root:

```powershell
py -3.11 tests/api_e2e.py --group baseline
py -3.11 tests/api_e2e.py --group guidance
py -3.11 tests/api_e2e.py --group assessment `
  --error-base-url http://localhost:5106 --stub-url http://127.0.0.1:8001
py -3.11 tests/api_e2e.py --group alerts
py -3.11 tests/api_e2e.py --group security `
  --error-base-url http://localhost:5106 --stub-url http://127.0.0.1:8001
py -3.11 tests/api_e2e.py --group all --verbose
```

`assessment` uses the real ML service through `--base-url` for happy paths and
cooldown checks. The failure-path cases use `--error-base-url`, which must be a
second backend configured to call the stub. If those flags are omitted, the
failure-path cases report `SKIP`; they are never silently treated as passing.

`alerts` needs only the main backend and the real ML service. It moves
disposable assessment and alert timestamps to exercise the 168-hour and
24-hour boundaries; see the safety rules.

## Isolated ML failure-path setup

Start the stub:

```powershell
py -3.11 tests/ml_stub.py --host 127.0.0.1 --port 8001
```

Start a second backend on another port with an explicit ML override:

```powershell
$env:ASPNETCORE_ENVIRONMENT="Development"
$env:Ml__BaseUrl="http://127.0.0.1:8001"
$env:Ml__TimeoutSeconds="2"
dotnet bin/Debug/net10.0/Revive.dll --urls http://localhost:5106
```

The stub selects behavior from `stress_level` (malformed JSON, missing/invalid
fields, null, wrong type, HTTP 503, timeout, connection close). It must never be
used for happy-path predictions.

Optional overrides:

```powershell
py -3.11 tests/api_e2e.py --base-url http://localhost:5105 --ml-url http://127.0.0.1:8000
```

The process exits with code `0` when every check passes and `1` when any check
fails. `SKIP` is reported separately and does not count as a pass.

## What Phase 1 covers

- Direct ML: `/health`, real `/predict`, missing/extra feature rejection.
- Backend reachability and JWT enforcement.
- Registration, duplicate email, invalid registration, login, wrong password.
- Profile read/update and auth requirement.
- Daily log create, same-day upsert, today, list, validation.
- Cross-user log isolation.
- Lazy `daily_log` alert creation, read idempotency, cross-user rejection,
  and resolution after a check-in.
- Dashboard after a check-in.
- Read-only SQL verification through `sqlcmd`: disposable users, logs, and
  alerts exist; no existing rows are touched.

## What Phase 2 adds (`guidance` group)

- Guidance before any assessment → `404 no_assessment`.
- Authentication and tampered-token rejection (`401`).
- One fresh disposable user per risk level, each submitting a live-model
  assessment before requesting guidance (fixtures are re-verified, not assumed).
- Returned guidance matches the latest assessment level and expected row counts
  (Low 3, Medium 3, High 4), ordered by `display_order` then `id`.
- Field validity: non-empty values and schema length limits.
- Category filtering: case-insensitive, trimmed; unknown category → `200 []`;
  whitespace-only → unfiltered.
- High includes the `safety` row first with non-emergency wording.
- Per-user isolation between different risk levels.
- Read-only SQL comparison of endpoint rows against `dbo.Guidance`.

Guidance tests require the live ML service because they create assessments. If
ML is unavailable, those cases fail rather than silently passing.

## What Phase 3 adds (`assessment` group)

- Happy path response shape and all three real risk levels (Low/Medium/High),
  with the returned level re-verified against the live model.
- Persistence: all 10 features, risk level, model version, local date, and
  created-at consistency between the response and the database.
- Authentication enforcement.
- Missing required fields, null/boolean types, NaN/Infinity, and out-of-range
  values rejected with `400 validation_error` and snake_case error keys.
- Exact `0` and `10` accepted; unknown extra properties ignored.
- Invalid input never reaches ML (verified with the stub call counter).
- Immediate resubmission and the 167h59m boundary return `409
  assessment_cooldown` without a second row.
- The 168h+1m boundary returns `200` and persists a second row. Timestamp
  updates are scoped to the disposable assessment id and user id, and move
  `LocalDate` off today so the unique `(UserId, LocalDate)` index is respected.
- ML failure mapping on the isolated backend: malformed JSON, missing/invalid
  fields, null, wrong type, missing model version → `502 invalid_ml_response`;
  HTTP 503 and connection failure → `503 ml_service_unavailable`; timeout →
  `503 ml_service_timeout`. No failed request persists an assessment.

### Known contract finding: numeric strings are coerced

ASP.NET Core web JSON defaults read numbers from strings, so
`"stress_level": "5"` is accepted as `5.0` and returns `200`. The harness records
this as `ASMT-09b` rather than asserting a rejection. Enforcing strict numeric
JSON needs an explicit contract decision; no production code was changed.

## What Phase 4 adds (`alerts` group)

- Alerts are evaluated lazily: submitting an assessment does not write an alert
  row, while the next `GET /api/alerts` creates the due one.
- A fresh assessment with no check-in raises exactly one unread `daily_log`
  alert; a fresh assessment with today's check-in raises nothing.
- 167h59m does not raise `re_assessment`; 168h+1m raises exactly one unread
  alert with the documented message.
- Repeated list reads never duplicate rows and always return the same alert id.
- At most one unread, unresolved alert exists per user; `re_assessment` takes
  precedence over `daily_log`.
- Mark-as-read persists `is_read`/`read_at`; a second call is idempotent and
  does not rewrite `read_at`.
- A read alert stays quiet before 24 hours. After 24 hours with the condition
  still active, the same row is reset to unread (`read_at` null, `created_at`
  unchanged) rather than duplicated.
- A day rollover resolves the previous day's `daily_log` alert and raises a
  fresh row; the read/unread invariant stays intact.
- A new assessment resolves the active `re_assessment` alert; a check-in
  resolves the active `daily_log` alert.
- Cross-user isolation: another user's alert never appears in the list and
  cannot be marked read (`404 alert_not_found`).
- Dashboard consistency: `latest_level`, `last_assessment_date`,
  `last_checkin_date`, `unread_alert_count`, and `active_alert` match the
  database after the dashboard's lazy alert evaluation. The empty state
  (`null` level/dates) is covered.
- Alerts and dashboard require authentication (`401 unauthorized`).

Timestamp changes are limited to the specific disposable assessment or alert
row, matched by both row id and owning user id. Assessment `LocalDate` moves
with `CreatedAt` so the unique `(UserId, LocalDate)` index stays free.

## What Phase 5 adds (`security` group)

- Every protected route rejects missing credentials with `401 unauthorized`,
  `application/problem+json`, a `WWW-Authenticate: Bearer` header, and the
  standard `type`/`title`/`status`/`detail`/`code` body.
- Registration and login stay anonymous; `POST /api/auth/register` and
  `POST /api/auth/login` are not captured by the fallback policy.
- Malformed, tampered, `alg=none`, wrong-key, wrong-scheme, and blank tokens are
  rejected with `401 unauthorized`. A token whose subject is rewritten to
  another user is rejected; the signature is never bypassed.
- Expired-token testing reports `SKIP` (`BLOCKED`) unless `Jwt__SigningKey` is
  available to the harness; the harness never reads the user-secrets store.
- Cross-user isolation across logs, alerts, profiles, guidance, and dashboard:
  another user's rows are absent and direct access returns `404` with the
  resource-specific code.
- Registration, login, profile, and daily-log validation matrices: required
  fields, lengths, ranges, enums, unknown properties, fractional/overflow
  numbers, malformed/empty/array/null bodies, and unsupported media types.
- Documented observations: numeric strings are coerced (`"21"` → `21`,
  `"7.5"` → `7.5`), unknown properties are ignored except on register/login,
  and invalid time zones silently fall back to `UTC`.
- Standard error shape across `validation_error`, `invalid_credentials`,
  `unauthorized`, `email_exists`, `assessment_cooldown`, `no_assessment`,
  `log_not_found`, and `alert_not_found`, with no internal details leaked.
- Success consistency: expected `200`/`201` statuses, `application/json`
  content type, and a `Location` header on log creation.
- ML error naming: live codes are `invalid_ml_response`, `ml_service_error`,
  `ml_service_unavailable`, and `ml_service_timeout`. `ApiException.MlInvalidResponse()`
  now emits `invalid_ml_response`; the unused `MlUnavailable()` factory was
  removed.
- Database integrity: failed validation/authorization attempts persist nothing;
  no user has multiple unread/unresolved alerts; `ReadAt`/`IsRead` agree; no
  orphan alerts or invalid alert types.

### Known framework-generated responses

Authenticated requests to an unknown route, a route with an invalid GUID
constraint, or a wrong HTTP method return framework `404`/`405` problem
responses without the standard `code` extension (and `405` includes `Allow`).
Unsupported media types return `415` without `code`. The security group asserts
this current behavior and reports it as a contract finding; production code was
not changed.

## Phase 6 approved remediation (Tier A)

- `ApiException.MlInvalidResponse()` now emits the live code
  `invalid_ml_response`; unused `MlUnavailable()` was removed. All observed
  live codes are unchanged.
- Profile and assessment controller error branches now throw `ApiException`
  (`unauthorized`, `not_found`) instead of bodyless or ad-hoc responses. The
  dead `InvalidOperationException` catch in `AssessmentsController` was removed.
- `UpdateProfileRequest` attributes now carry explicit messages, so validation
  text no longer contains PascalCase field names. Status codes, codes, and
  snake_case keys are unchanged.
- `ASMT-30` covers ML HTTP 500 → `502 ml_service_error` using the isolated stub
  (`stress_level = 0.5`); `ERR-03` also asserts that live code.
- `SEC-09` asserts unauthenticated unknown-route and wrong-method requests still
  return `401 unauthorized` (F8 kept as-is).
- `VAL-10` asserts the documented unknown-property policy: ignored on profile
  and daily-log requests. F1, F4, F5, and F8 behavior is otherwise unchanged;
  F3 remains deferred.

## Safety rules

- Every run creates new disposable accounts with the `e2e_` email prefix and a
  unique timestamp/random suffix.
- The harness performs no updates or deletes against existing users or data.
- SQL is read-only except for boundary timestamps, which update only the
  specific disposable E2E row by both row id and owning user id: assessment
  `CreatedAt`/`LocalDate` and alert `ReadAt`/`CreatedAt`.
- Tokens and passwords are never written to disk.
- Test accounts may remain in the local database. Do not clean them up without
  explicit approval.

## SQL checks without Python dependencies

SQL verification shells out to the existing `sqlcmd` executable. This keeps the
harness dependency-free. If `sqlcmd` is unavailable, the harness reports the
check as `SKIP`; run the equivalent read-only queries manually:

```sql
SET NOCOUNT ON;
SELECT COUNT(*) FROM dbo.Users WHERE Email LIKE 'e2e[_]%';
SELECT COUNT(*) FROM dbo.DailyLogs d
JOIN dbo.Users u ON u.Id = d.UserId WHERE u.Email LIKE 'e2e[_]%';
SELECT COUNT(*) FROM dbo.Alerts a
JOIN dbo.Users u ON u.Id = a.UserId WHERE u.Email LIKE 'e2e[_]%';
```
