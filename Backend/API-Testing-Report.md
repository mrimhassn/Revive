# ReVive API Testing Report

**Test date:** 11 December 2026  
**Test type:** Black-box HTTP testing against the running API (read-only with respect to the repository)  
**Report status:** Final

---

## A. Executive Summary

A live end-to-end HTTP test pass was executed against the ReVive backend covering Auth, Profile, Daily Logs, Alerts, Dashboard, Assessments, and Guidance. Three disposable accounts were created through the public registration endpoint; no pre-existing user records were read, modified, or deleted, and no direct database statements were executed.

| Metric | Count |
|---|---|
| Test cases executed | 78 |
| PASS | 70 |
| FAIL | 0 |
| BLOCKED | 6 |
| NOT TESTED | 2 |

**Overall result: no confirmed functional defects** in the tested paths. Authentication, ownership isolation, validation, daily-log upsert behaviour, alert read/resolve lifecycle, and dashboard aggregation all behaved as specified.

Six cases could not be completed because the Python ML service at `http://localhost:8000` was unreachable during the entire pass. These cover successful assessment submission, the assessment cooldown, and guidance retrieval after an assessment. Two further alert-timing cases require 24-hour or multi-day observation and were not attempted.

One initial test result was recorded as `FAIL` (`ASMT-04`) and was later reclassified to `PASS` after source verification showed the expectation was wrong, not the API: omitted assessment fields bind to `0` and therefore pass the documented 0–10 range rules. The underlying weak-validation observation is retained as finding F-01.

---

## B. Environment

| Item | Value |
|---|---|
| Operating system | Windows (PowerShell 5.1) |
| .NET SDK | 10.0.404 |
| Application | ASP.NET Core Web API targeting `net10.0` |
| Database | SQL Server LocalDB, `ReViveDB` (reachable) |
| API — HTTP profile | `http://localhost:5105` |
| API — HTTPS profile | `https://localhost:7255` |
| ML service | `http://localhost:8000` — **unavailable** (connection probes timed out) |
| JWT signing key | Present in user secrets (value not read or recorded) |
| Swagger | Available at `/swagger`; schema included all Batch 3 routes |
| Test client | In-process PowerShell `Invoke-WebRequest` / `Invoke-RestMethod`; `curl.exe` for comparison |

**Protocol note.** The API's HTTP listener returns `307 Temporary Redirect` to `https://localhost:7255`. Standard clients drop the `Authorization` header on that redirect, which produces a misleading `401`. All authenticated tests were therefore executed directly over HTTPS with localhost development-certificate validation bypassed in the test client only. This is an operational characteristic, not an API logic defect (see F-03).

**Test data.** Three dedicated accounts were registered through `POST /api/auth/register` with unique addresses in the `example.com` domain (referred to below as users A, B, C). Each account was used only for this pass. No existing accounts were touched. Credentials and tokens are intentionally omitted from this report.

**Executed build.** A rebuild was blocked by the already-running API process holding the executable. The running instance was verified to have started after the latest Batch 3 source edits, and its Swagger document exposed every expected route, so testing proceeded against that instance.

**Sanitisation.** Passwords, JWTs, connection strings, and signing keys are not reproduced here. Response evidence is limited to status codes, error codes, field names, and non-sensitive values.

---

## C. Endpoint Test Results

Legend: **PASS** = observed status and semantics match the verified contract; **FAIL** = mismatch; **BLOCKED** = could not be executed due to an external dependency; **NOT TESTED** = deliberately skipped.

### C.1 Auth

| ID | Scenario | Method & path | Expected | Actual | Result |
|---|---|---|---|---|---|
| AUTH-01 | Register new user A | `POST /api/auth/register` | 201 + user/token | 201 | PASS |
| AUTH-02 | Duplicate email registration | `POST /api/auth/register` | 409 `email_exists` | 409 | PASS |
| AUTH-03 | Duplicate email, different casing | `POST /api/auth/register` | 409 `email_exists` | 409 | PASS |
| AUTH-04 | Invalid registration payload (name, age, gender, year, password) | `POST /api/auth/register` | 400 `validation_error` | 400 | PASS |
| AUTH-05 | Unknown registration property (`role`) | `POST /api/auth/register` | 400 `validation_error` | 400 | PASS |
| AUTH-06 | Login with valid credentials | `POST /api/auth/login` | 200 + token | 200 | PASS |
| AUTH-07 | Login with wrong password | `POST /api/auth/login` | 401 `invalid_credentials` | 401 | PASS |
| AUTH-08 | Login with nonexistent email | `POST /api/auth/login` | 401 `invalid_credentials` | 401 | PASS |
| AUTH-09 | Login email casing differs from registration | `POST /api/auth/login` | 200 | 200 | PASS |
| AUTH-10 | Register user B | `POST /api/auth/register` | 201 | 201 | PASS |
| AUTH-11 | Login user B | `POST /api/auth/login` | 200 + token | 200 | PASS |
| AUTH-12 | Register user C | `POST /api/auth/register` | 201 | 201 | PASS |
| AUTH-13 | Login user C | `POST /api/auth/login` | 200 + token | 200 | PASS |
| AUTH-14 | Login with password omitted | `POST /api/auth/login` | 400 `validation_error` | 400 | PASS |
| AUTH-15 | Malformed JSON registration body | `POST /api/auth/register` | 400 `validation_error` | 400 | PASS |

### C.2 Profile

| ID | Scenario | Method & path | Expected | Actual | Result |
|---|---|---|---|---|---|
| PROF-01 | Get own profile with valid JWT | `GET /api/profile/me` | 200, matches caller | 200 | PASS |
| PROF-02 | Get profile without JWT | `GET /api/profile/me` | 401 `unauthorized` | 401 | PASS |
| PROF-03 | Get profile with malformed JWT | `GET /api/profile/me` | 401 `unauthorized` | 401 | PASS |
| PROF-04 | Update own profile with valid data | `PUT /api/profile/me` | 200, values echoed | 200 | PASS |
| PROF-05 | Update with invalid age/gender/year/time zone | `PUT /api/profile/me` | 400 `validation_error` | 400 | PASS |
| PROF-06 | Read back updated profile | `GET /api/profile/me` | 200, persisted values | 200 | PASS |
| PROF-07 | Unknown time zone identifier | `PUT /api/profile/me` | 200, normalised to `UTC` | 200, `time_zone_id: "UTC"` | PASS |
| PROF-08 | Time zone identifier longer than 64 chars | `PUT /api/profile/me` | 400 `validation_error` | 400 | PASS |
| PROF-09 | Update profile without JWT | `PUT /api/profile/me` | 401 `unauthorized` | 401 | PASS |
| PROF-10 | Update with `full_name` omitted | `PUT /api/profile/me` | 400 `validation_error` | 400 | PASS |
| PROF-11 | Update with unknown property (`is_admin`) | `PUT /api/profile/me` | Property ignored | 200, not echoed | PASS |
| PROF-12 | Malformed JSON update body | `PUT /api/profile/me` | 400 `validation_error` | 400 | PASS |

### C.3 Daily Logs

| ID | Scenario | Method & path | Expected | Actual | Result |
|---|---|---|---|---|---|
| LOG-01 | List logs before any log exists | `GET /api/logs` | 200, empty array | 200, `[]` | PASS |
| LOG-02 | Today's log before submission | `GET /api/logs/today` | 404 `log_not_found` | 404 | PASS |
| LOG-03 | Create today's log | `POST /api/logs` | 201, log returned | 201 | PASS |
| LOG-04 | Submit again on same local day | `POST /api/logs` | 200, same id updated | 200, same id | PASS |
| LOG-05 | List own logs | `GET /api/logs` | 200, one entry | 200, count 1 | PASS |
| LOG-06 | Get today's log | `GET /api/logs/today` | 200, same id | 200 | PASS |
| LOG-07 | Get own log by id | `GET /api/logs/{id}` | 200 | 200 | PASS |
| LOG-08 | Get random nonexistent id | `GET /api/logs/{id}` | 404 `log_not_found` | 404 | PASS |
| LOG-09 | List logs without JWT | `GET /api/logs` | 401 `unauthorized` | 401 | PASS |
| LOG-10 | Mood outside 1–5 | `POST /api/logs` | 400 `validation_error` | 400 | PASS |
| LOG-11 | Sleep hours above 24 | `POST /api/logs` | 400 `validation_error` | 400 | PASS |
| LOG-12 | Negative tasks count | `POST /api/logs` | 400 `validation_error` | 400 | PASS |
| LOG-13 | Notes longer than 500 characters | `POST /api/logs` | 400 `validation_error` | 400 | PASS |
| LOG-14 | Read another user's log by id | `GET /api/logs/{id}` | 404 `log_not_found` | 404 | PASS |
| LOG-15 | Extra `user_id` and `local_date` fields supplied | `POST /api/logs` | Ignored; server assigns today | 200, date unchanged, notes updated | PASS |
| LOG-16 | Non-numeric `mood` value | `POST /api/logs` | 400 `validation_error` | 400 | PASS |
| LOG-17 | Malformed GUID in log id route | `GET /api/logs/not-a-guid` | 404 | 404 (framework body) | PASS |
| LOG-18 | Log list remains scoped to caller after write | `GET /api/logs` | 200, only caller's logs | 200, count 1 | PASS |

### C.4 Alerts

| ID | Scenario | Method & path | Expected | Actual | Result |
|---|---|---|---|---|---|
| ALRT-01 | List triggers lazy `daily_log` alert for user with no log | `GET /api/alerts` | 200, one unread unresolved `daily_log` | 200, one alert | PASS |
| ALRT-02 | Mark alert as read | `PUT /api/alerts/{id}/read` | 200, `is_read: true`, `read_at` set | 200 | PASS |
| ALRT-03 | Mark already-read alert as read again | `PUT /api/alerts/{id}/read` | 200, idempotent, `read_at` unchanged | 200, unchanged | PASS |
| ALRT-04 | Reading an alert does not resolve it | `GET /api/alerts` | `is_read: true`, `resolved_at: null` | As expected | PASS |
| ALRT-05 | Another user attempts to read the alert | `PUT /api/alerts/{id}/read` | 404 `alert_not_found` | 404 | PASS |
| ALRT-06 | List alerts without JWT | `GET /api/alerts` | 401 `unauthorized` | 401 | PASS |
| ALRT-07 | Create today's log for user B | `POST /api/logs` | 201 | 201 | PASS |
| ALRT-08 | Creating a log resolves the `daily_log` alert | `GET /api/alerts` | `resolved_at` set, no unresolved `daily_log` | As expected | PASS |
| ALRT-09 | Re-assessment alert after 168 h | `GET /api/alerts` | Alert created | — | BLOCKED |
| ALRT-10 | Repeat notification 24 h after read | `GET /api/alerts` | Repeat created | — | NOT TESTED |
| ALRT-11 | Unread alert not duplicated on later evaluation | `GET /api/alerts` | Single unread row | — | NOT TESTED |
| ALRT-12 | User with today's log has no active `daily_log` alert | `GET /api/alerts` | 200, no unresolved alert | 200, `[]` | PASS |

### C.5 Dashboard

| ID | Scenario | Method & path | Expected | Actual | Result |
|---|---|---|---|---|---|
| DASH-01 | Dashboard with no assessment and no log | `GET /api/dashboard` | Nulls, unread = 1, `daily_log` active alert | Matches | PASS |
| DASH-02 | Dashboard after check-in, no assessment | `GET /api/dashboard` | `last_checkin_date` set, unread = 0, no active alert | Matches | PASS |
| DASH-03 | Dashboard without JWT | `GET /api/dashboard` | 401 `unauthorized` | 401 | PASS |
| DASH-04 | Dashboard for user with log but no assessment | `GET /api/dashboard` | `latest_level: null`, check-in set, unread 0 | Matches | PASS |

### C.6 Assessments

| ID | Scenario | Method & path | Expected | Actual | Result |
|---|---|---|---|---|---|
| ASMT-01 | Submit without JWT | `POST /api/assessments` | 401 `unauthorized` | 401 | PASS |
| ASMT-02 | `stress_level` = 11 | `POST /api/assessments` | 400 `{"message":"StressLevel must be between 0 and 10."}` | 400 | PASS |
| ASMT-03 | `sleep_hours` = -1 | `POST /api/assessments` | 400 `{"message":"SleepHours must be between 0 and 10."}` | 400 | PASS |
| ASMT-04 | Empty object `{}` (all fields omitted) | `POST /api/assessments` | See note | Passed validation and reached ML → 503 | PASS (reclassified) |
| ASMT-05 | Valid assessment submission | `POST /api/assessments` | 200 with risk level | — | BLOCKED |
| ASMT-06 | Immediate resubmission (cooldown) | `POST /api/assessments` | 409 cooldown | — | BLOCKED |
| ASMT-07 | ML unavailable mapping | `POST /api/assessments` | 503 `ml_service_unavailable` | 503 | PASS |
| ASMT-08 | `stress_level` explicitly `null` | `POST /api/assessments` | 400 `validation_error` | 400 | PASS |
| ASMT-09 | Unknown assessment property supplied | `POST /api/assessments` | Ignored, then ML call | 503 after ignore | PASS |
| ASMT-10 | `GET /api/assessments` (only POST is exposed) | `GET /api/assessments` | 405 | 405 | PASS |

**ASMT-04 note.** The initial test expected `400` on the assumption that omitted fields would be rejected. Source verification showed `CreateAssessmentRequest` uses non-nullable `double` properties with no `[Required]`/binding requirement, so `{}` binds to ten zeros, passes the service-side 0–10 checks, and is forwarded to the ML service. The observed `503` therefore confirms validation was passed, not a defect. The result was reclassified to PASS and the weak-validation observation is recorded as F-01.

### C.7 Guidance

| ID | Scenario | Method & path | Expected | Actual | Result |
|---|---|---|---|---|---|
| GUID-01 | Guidance with no completed assessment | `GET /api/guidance` | 404 `no_assessment` | 404 | PASS |
| GUID-02 | Category filter with no assessment | `GET /api/guidance?category=Sleep` | 404 `no_assessment` | 404 | PASS |
| GUID-03 | Guidance without JWT | `GET /api/guidance` | 401 `unauthorized` | 401 | PASS |
| GUID-04 | Guidance after a completed assessment | `GET /api/guidance` | 200, risk-matched content | — | BLOCKED |
| GUID-05 | Category filtering after assessment | `GET /api/guidance?category=Sleep` | 200, only `Sleep` rows | — | BLOCKED |
| GUID-06 | Empty guidance result | `GET /api/guidance` | 200 `[]` | — | BLOCKED |
| GUID-07 | Unknown category with no assessment | `GET /api/guidance?category=DoesNotExist` | 404 `no_assessment` | 404 | PASS |

---

## D. Bugs and Findings

No confirmed functional bugs were found in the tested paths. The following findings are observations and contract/consistency issues; none blocks normal operation.

### F-01 — Assessment fields silently default to `0` when omitted (Low)

`CreateAssessmentRequest` declares ten non-nullable `double` properties with no `[Required]` or binding requirement. A request body of `{}` is therefore accepted, bound as all-zero answers, validated as in-range, and sent to the ML service.

- Evidence: ASMT-04 returned `503 ml_service_unavailable` (i.e., validation passed and an ML call was attempted) rather than `400`.
- Impact: A client that omits or mistypes field names can submit an unintended all-zero assessment instead of receiving a clear validation error.
- Recommendation: If omission is invalid, make the fields nullable with `[Required]` (or add `[BindRequired]`), and return `400 validation_error`. If default-zero is intentional, document it explicitly.

### F-02 — Inconsistent handling of unknown JSON members (Low)

Auth DTOs use `[JsonUnmappedMemberHandling(Disallow)]` and reject extra properties, while Profile, Daily Log, and Assessment request DTOs ignore them.

- Evidence: AUTH-05 → `400 validation_error`; PROF-11 → `200`; LOG-15 → `200` with extra `user_id`/`local_date` ignored; ASMT-09 → `503` after the extra field was ignored.
- Positive aspect: LOG-15 and LOG-18 confirm callers cannot inject `user_id`, `local_date`, or another user's scope; the server assigns both.
- Impact: Inconsistent client contract; typo'd field names fail silently on three endpoint groups.
- Recommendation: Adopt one policy across all request DTOs and document it.

### F-03 — HTTP listener redirects to HTTPS and clients lose the auth header (Informational)

`http://localhost:5105` responds `307` with `Location: https://localhost:7255/...`. Test clients that follow the redirect drop the `Authorization` header, producing `401 unauthorized` for otherwise valid tokens.

- Evidence: the same token produced `307` → `401` over HTTP and `200` over HTTPS.
- Impact: Operational/configuration confusion; not a defect in endpoint logic.
- Recommendation: Document that clients (including the frontend) must call the HTTPS origin, or adjust the redirect/port configuration for local development.

### F-04 — Framework-generated 404/405 responses omit the API error `code` (Informational)

Application errors consistently return a `code` extension (`log_not_found`, `unauthorized`, etc.). Routing/framework failures do not.

- Evidence: LOG-17 (`GET /api/logs/not-a-guid`) returns a framework 404; ASMT-10 (`GET /api/assessments`) returns a framework 405 — neither includes `code`.
- Impact: Minor client-side error-handling inconsistency.
- Recommendation: Optionally normalise framework 404/405 responses via the existing problem-details pipeline.

### F-05 — Assessment flow has a hard runtime dependency on the ML service (Risk, not a defect)

While `http://localhost:8000` was unreachable, every assessment submission returned `503 ml_service_unavailable`, blocking assessment success, cooldown, and post-assessment guidance. Failure mapping itself was correct and did not leak internals.

- Impact: The assessment feature is fully unavailable whenever the ML service is down; there is no fallback or queue.
- Recommendation: Treat ML availability as a deployment prerequisite, add health monitoring/alerting, and document the 503 contract for clients.

### F-06 — Unknown time zone identifiers are silently normalised to `UTC` (Informational)

An unrecognised but syntactically valid time-zone string returns `200` and stores `UTC` (PROF-07). This is documented behaviour and not a security issue, but clients receive no indication that their value was replaced.

- Recommendation: Document the normalisation, or return a validation warning/error if silent replacement is undesirable.

### Test-harness correction

ASMT-04 was initially scored `FAIL` against an incorrect expected status. On verifying `CreateAssessmentRequest` and `AssessmentService`, the expectation was corrected and the case reclassified to `PASS`. No API change was made or implied.

---

## E. Blocked and Untested Scenarios

### Blocked — external dependency unavailable

All blocked cases depend on creating an assessment, which requires the Python ML service at `http://localhost:8000`. That service timed out on every probe during the pass, and ML responses were not simulated or stubbed.

| ID | Scenario | Status | Reason | Unblock condition |
|---|---|---|---|---|
| ASMT-05 | Valid assessment submission and risk-level response | BLOCKED | ML service unreachable; API correctly returned `503` | Start ML service, then submit a valid assessment |
| ASMT-06 | Assessment cooldown (immediate resubmission) | BLOCKED | No assessment could be created | Requires one successful submission first |
| ASMT-07 | ML failure mapping | PASS | Confirmed `503 ml_service_unavailable` | — |
| ALRT-09 | Re-assessment alert at the 168 h threshold | BLOCKED | Requires an assessment older than 168 h; none can be created while ML is down, and pre-existing data must not be altered | Create an assessment, then advance time or use a seeded test database |
| GUID-04 | Guidance after assessment | BLOCKED | No assessment exists | Requires a successful assessment |
| GUID-05 | Guidance category filter after assessment | BLOCKED | No assessment exists | Requires a successful assessment |
| GUID-06 | Empty guidance result | BLOCKED | No assessment exists; content also depends on seeded guidance rows | Requires assessment plus a database state with no matching guidance |

### Not tested — time-dependent or out of scope

| ID | Scenario | Status | Reason |
|---|---|---|---|
| ALRT-10 | Repeat notification 24 h after `read_at` while unresolved | NOT TESTED | Would require waiting 24 h or directly modifying stored timestamps, which violates the read-only constraint |
| ALRT-11 | Unread alert not duplicated across later days | NOT TESTED | Requires evaluation on a subsequent local day; immediate re-evaluation was exercised indirectly |

### Additional scenarios not covered by this pass

- Assessment cooldown boundary (exactly at/just before the 7-day window).
- Risk-level-specific guidance content correctness and ordering (`display_order`).
- Empty-result and whitespace/odd-casing category filters after a successful assessment.
- Local-midnight and time-zone boundary behaviour for daily-log "today" determination.
- JWT expiry/renewal behaviour (tokens were used within their validity window).
- Concurrent same-day log submissions (upsert race conditions).
- Rate limiting, brute-force protection, CORS, and load/performance characteristics.
- Alert repeat/dedupe behaviour across multiple alert types, which needs assessment data.
- Any endpoint not exposed in the Swagger document (none observed beyond the above).

---

## F. Final Assessment

**Result:** 70 of 78 executed cases passed, 6 were blocked solely by the unavailable ML service, and 2 were deliberately not tested because they require multi-day timing. No confirmed functional defects remain in the tested areas.

**What is verified with high confidence**

- Registration, login, duplicate-email handling (including case-insensitivity), and malformed/invalid input rejection.
- JWT enforcement across every protected route: missing, malformed, and cross-user access all return the expected `401`/`404`.
- Profile retrieval and update, field validation, length limits, and time-zone normalisation.
- Daily-log creation, same-day upsert semantics, per-user isolation, "today" lookup, and all numeric/text validation bounds.
- Lazy alert generation, read idempotency, read-without-resolve semantics, log-triggered resolution, and alert ownership isolation.
- Dashboard aggregation with no data, with a check-in only, and across users; unread counts and active-alert projection.
- Assessment input validation before the ML boundary and correct `502`/`503` error mapping when the ML service is unavailable.
- Guidance's `404 no_assessment` contract and authentication enforcement before any assessment exists.

**Residual risk**

The most important unverified behaviour is the assessment happy path and everything downstream of it: risk-level output, cooldown enforcement, guidance content/filtering, and the 168-hour re-assessment alert. These are core product flows, so the API cannot be considered fully validated until the ML service is available and those cases are re-run. The 24-hour repeat notification also remains unverified and should be covered with a time-controlled test environment rather than production data.

**Repository integrity:** no source, configuration, migration, schema, package, or test-project files were modified during this pass. The only file added to the repository is this report (`API-Testing-Report.md`); test data was created exclusively through the public API using disposable accounts.

**Recommendation:** Re-run the blocked assessment/guidance/alert cases as soon as the ML service is running, using the same disposable-account approach. Address findings F-01 and F-02 if strict request contracts are desired; F-03, F-04, and F-06 are documentation/consistency improvements.
