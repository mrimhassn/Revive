# ReVive API — Flutter Integration Guide

**Target backend:** ASP.NET Core Web API (`net10.0`)  
**API style:** JSON over HTTP, JWT bearer authentication  
**Last verified:** 11 December 2026 against the running local API

This document describes the API exactly as implemented in this repository. It is
written for the Flutter client team. The Python ML service is an internal
dependency of the backend and must never be called directly by Flutter.

> **Safety notice:** ReVive is a wellbeing check-in tool. It does not provide a
> medical diagnosis or an emergency service. Guidance content returned by the API
> is general wellbeing information. The seeded guidance text in this repository is
> preliminary and must be reviewed by the product/content owner before production.

---

## 1. Local environment

| Item | Value |
|---|---|
| Backend HTTP (local machine) | `http://localhost:5105` |
| Swagger (Development only) | `http://localhost:5105/swagger` |
| Database | SQL Server LocalDB, database `ReViveDB` |
| ML service (internal only) | `http://127.0.0.1:8000` |
| JWT lifetime | 24 hours by default (`Jwt:AccessTokenLifetimeHours`) |

Run the backend:

```powershell
dotnet run --launch-profile http
```

The `http` profile listens on `http://localhost:5105`. In `Development`,
`UseHttpsRedirection()` is skipped so HTTP requests do not redirect to HTTPS
(even when the `https` profile also binds `https://localhost:7255`). Non-Development
environments keep HTTPS redirection enabled. See section 12.

### Android emulator

The Android emulator cannot reach the host through `localhost`. Use:

```text
http://10.0.2.2:5105
```

### Physical Android/iOS device

1. Find the host machine's LAN IP address (for example `192.168.1.20`).
2. Make the API listen on all interfaces:

   ```powershell
   dotnet run --urls "http://0.0.0.0:5105"
   ```

3. Allow the port through the host firewall.
4. Point the app at `http://<host-lan-ip>:5105`.

Android 9+ blocks cleartext HTTP by default. For local development only, add a
network-security configuration that permits cleartext traffic to your development
host, or use HTTPS with a trusted certificate. Do not ship a blanket cleartext
allowance in production.

---

## 2. Conventions

### JSON naming

All request and response properties use **snake_case**:

```json
{
  "full_name": "Amina Yusuf",
  "academic_year": 2,
  "time_zone_id": "UTC"
}
```

### Content type

Send `Content-Type: application/json`. Responses are `application/json` for
success and `application/problem+json` for most errors.

### Dates and times

- `created_at`, `submitted_at`, `updated_at`, `expires_at`, `read_at`,
  `resolved_at`, `last_assessment_date` are ISO-8601 UTC timestamps, for example
  `2026-12-11T21:04:08.2694121Z`.
- `local_date` / `last_checkin_date` are date-only strings, for example
  `2026-12-11`.

The backend stores UTC and computes the user's local date using the profile
`time_zone_id`. Send a valid IANA time-zone identifier (for example
`Africa/Lagos` or `UTC`).

### Authentication

Send the JWT on every protected request:

```http
Authorization: Bearer <token>
```

There is **no refresh token and no logout endpoint**. When the token expires
(24 hours by default), return the user to the login screen and authenticate
again.

### Error shape

Most errors use RFC 7807 Problem Details with an added `code` and optional
`errors` object:

```json
{
  "type": "about:blank",
  "title": "Validation failed",
  "status": 400,
  "detail": "One or more fields are invalid.",
  "code": "validation_error",
  "errors": {
    "stress_level": ["Must be between 0 and 10."]
  }
}
```

Common `code` values:

| HTTP | `code` | Meaning |
|---:|---|---|
| 400 | `validation_error` | Invalid or missing input |
| 401 | `invalid_credentials` | Wrong email or password |
| 401 | `unauthorized` | Missing, malformed, or expired token |
| 404 | `not_found` | Generic resource not found |
| 404 | `log_not_found` | Daily log not found or not owned by caller |
| 404 | `alert_not_found` | Alert not found or not owned by caller |
| 404 | `no_assessment` | No assessment exists yet for guidance |
| 409 | `email_exists` | Email already registered |
| 409 | `assessment_cooldown` | A new assessment is not allowed yet |
| 502 | `ml_service_error` | ML service rejected the prediction request |
| 502 | `invalid_ml_response` | ML service returned an unusable payload |
| 503 | `ml_service_unavailable` | ML service is unreachable or returned 503 |
| 503 | `ml_service_timeout` | ML service exceeded the configured timeout |
| 500 | `server_error` | Unexpected server error |

Framework-generated `404` and `405` responses (for example an unmatched route
or an unsupported HTTP method) also include the `code` extension (`not_found`
and `method_not_allowed`). For any other framework-generated status without
`code`, fall back to the HTTP status code.

Unknown-property policy: all JSON request endpoints (`POST /api/auth/register`,
`POST /api/auth/login`, `PUT /api/Profile/me`, `POST /api/logs`, and
`POST /api/Assessments`) reject unknown properties with `400 validation_error`.
Send only documented fields. Note that unknown-field `errors` maps also include
a `"request": ["The request field is required."]` entry alongside the unknown
property key; clients should ignore the `"request"` entry.

---

## 3. Endpoint summary

| Method | Path | Auth | Purpose |
|---|---|---|---|
| `POST` | `/api/auth/register` | No | Create account, returns JWT |
| `POST` | `/api/auth/login` | No | Sign in, returns JWT |
| `GET` | `/api/Profile/me` | Yes | Read own profile |
| `PUT` | `/api/Profile/me` | Yes | Update own profile |
| `POST` | `/api/logs` | Yes | Create or update today's check-in |
| `GET` | `/api/logs` | Yes | List own check-ins |
| `GET` | `/api/logs/today` | Yes | Get today's check-in |
| `GET` | `/api/logs/{id}` | Yes | Get one own check-in |
| `GET` | `/api/dashboard` | Yes | Dashboard summary |
| `POST` | `/api/Assessments` | Yes | Submit burnout assessment |
| `GET` | `/api/guidance` | Yes | Guidance for latest risk level |
| `GET` | `/api/alerts` | Yes | List own alerts |
| `PUT` | `/api/alerts/{id}/read` | Yes | Mark an own alert read |

Route matching is case-insensitive; the Swagger document uses
`/api/Assessments` and `/api/Profile/me`, but `/api/assessments` and
`/api/profile/me` also work.

There is **no pagination** anywhere. List endpoints return full arrays.

---

## 4. Authentication

### 4.1 Register

`POST /api/auth/register`

```json
{
  "full_name": "Amina Yusuf",
  "email": "amina@example.com",
  "password": "Passw0rd123",
  "age": 21,
  "gender": "male",
  "academic_year": 2,
  "time_zone": "UTC"
}
```

| Field | Rules |
|---|---|
| `full_name` | Required, 2–100 characters |
| `email` | Required, valid email, at most 256 characters |
| `password` | Required, 8–64 characters, at least one letter and one digit |
| `age` | Required, 18–60 |
| `gender` | Required, one of `male`, `female`, `prefer_not_to_say` |
| `academic_year` | Required, 1–4 |
| `time_zone` | Optional; unknown identifiers are normalised to `UTC` |

Unknown properties are rejected with `400 validation_error`.

**Response: `201 Created`**

```json
{
  "token": "<jwt>",
  "expires_at": "2026-12-12T21:04:08.2694121Z",
  "user": {
    "id": "27f7b03f-1271-4854-a2bf-b2e6596610b1",
    "full_name": "Amina Yusuf",
    "email": "amina@example.com"
  }
}
```

Errors: `400 validation_error`, `409 email_exists`.

Store the token securely (for example `flutter_secure_storage`). Do not log it.

### 4.2 Login

`POST /api/auth/login`

```json
{
  "email": "amina@example.com",
  "password": "Passw0rd123"
}
```

**Response: `200 OK`** — same shape as registration.

Errors: `400 validation_error`, `401 invalid_credentials`. The API returns the
same `invalid_credentials` response for an unknown email and a wrong password.

---

## 5. Profile

### 5.1 Get own profile

`GET /api/Profile/me`

**Response: `200 OK`**

```json
{
  "id": "27f7b03f-1271-4854-a2bf-b2e6596610b1",
  "full_name": "Amina Yusuf",
  "email": "amina@example.com",
  "age": 21,
  "gender": "male",
  "academic_year": 2,
  "time_zone_id": "UTC",
  "created_at": "2026-12-11T21:04:08.2694121Z",
  "updated_at": "2026-12-11T21:04:08.2694121Z"
}
```

### 5.2 Update own profile

`PUT /api/Profile/me`

```json
{
  "full_name": "Amina Yusuf",
  "age": 22,
  "gender": "female",
  "academic_year": 3,
  "time_zone_id": "Africa/Lagos"
}
```

All five fields are required by the DTO. `full_name` 2–100 characters, `age`
18–60, `academic_year` 1–4, `time_zone_id` at most 64 characters. Unknown
properties are rejected with `400 validation_error`. An unknown time zone is
normalised to `UTC`.

**Response: `200 OK`** with the updated profile.

---

## 6. Daily check-ins

A user has at most one daily log per local date. `POST /api/logs` is an upsert:
it creates today's log or updates the existing one.

### 6.1 Create or update today's log

`POST /api/logs`

```json
{
  "mood": 4,
  "sleep_hours": 7.5,
  "study_hours": 4,
  "stress_level": 4,
  "tasks_count": 3,
  "notes": "Finished two lectures."
}
```

| Field | Rules |
|---|---|
| `mood` | 1–5 |
| `sleep_hours` | 0–24 |
| `study_hours` | 0–24 |
| `stress_level` | 0–10 |
| `tasks_count` | 0 or greater |
| `notes` | Optional, at most 500 characters |

All five numeric fields (`mood`, `sleep_hours`, `study_hours`, `stress_level`,
`tasks_count`) are required; omitting any of them or sending `null` returns
`400 validation_error` under that field's `snake_case` key. An explicit `0` is
valid for all numeric fields except `mood` (which must be `1–5`). Unknown
properties (such as `user_id` or `local_date`) are rejected with
`400 validation_error`.

**Response:** `201 Created` on first submission, `200 OK` on same-day update.
Both return the log:

```json
{
  "id": "f0f6c6b5-4d95-4f0f-8f6a-4f0e5b3a1c2d",
  "local_date": "2026-12-11",
  "mood": 4,
  "sleep_hours": 7.5,
  "study_hours": 4.0,
  "stress_level": 4.0,
  "tasks_count": 3,
  "notes": "Finished two lectures.",
  "created_at": "2026-12-11T21:10:00.0000000Z",
  "submitted_at": "2026-12-11T21:10:00.0000000Z"
}
```

### 6.2 List own logs

`GET /api/logs` → `200 OK`, newest local date first. Returns `[]` when none.

### 6.3 Today's log

`GET /api/logs/today` → `200 OK` with the log, or `404 log_not_found`.

### 6.4 Get one log

`GET /api/logs/{id}` → `200 OK`, or `404 log_not_found` for a missing log or a
log owned by another user.

---

## 7. Dashboard

`GET /api/dashboard`

**Response: `200 OK`**

```json
{
  "latest_level": "Medium",
  "last_assessment_date": "2026-12-11T21:12:00.0000000Z",
  "last_checkin_date": "2026-12-11",
  "unread_alert_count": 1,
  "active_alert": {
    "id": "f5b0e7e2-6a71-4f58-9e51-9d6f9e7a3b10",
    "type": "daily_log",
    "message": "You haven't logged today's check-in yet.",
    "is_read": false,
    "read_at": null,
    "resolved_at": null,
    "created_at": "2026-12-11T21:15:00.0000000Z"
  }
}
```

`latest_level`, `last_assessment_date`, and `last_checkin_date` are `null` before
the user has an assessment or check-in. `active_alert` is `null` when there is no
unread, unresolved alert.

Calling the dashboard also evaluates alerts, so it may create a `daily_log` or
`re_assessment` alert on read.

---

## 8. Burnout assessment

`POST /api/Assessments`

### 8.1 Request — all ten fields are required

```json
{
  "stress_level": 6,
  "anxiety_score": 5,
  "depression_score": 4,
  "exam_pressure": 7,
  "study_hours_per_day": 6,
  "sleep_hours": 5,
  "social_support": 4,
  "financial_stress": 3,
  "family_expectation": 6,
  "physical_activity": 2
}
```

| Feature | Backend range |
|---|---:|
| `stress_level` | 0–10 |
| `anxiety_score` | 0–10 |
| `depression_score` | 0–10 |
| `exam_pressure` | 0–10 |
| `study_hours_per_day` | 0–24 |
| `sleep_hours` | 0–24 |
| `social_support` | 0–10 |
| `financial_stress` | 0–10 |
| `family_expectation` | 0–10 |
| `physical_activity` | 0–10 (0–10 activity score) |

Rules:

- Each of the ten properties **must be present** and non-null in the JSON
  object (`[Required]` on nullable `double?` properties). Omitting a property or
  sending `null` returns `400 validation_error` under that field's `snake_case`
  key and the ML service is not called:

  ```json
  {
    "type": "about:blank",
    "title": "Validation failed",
    "status": 400,
    "detail": "One or more fields are invalid.",
    "code": "validation_error",
    "errors": {
      "stress_level": ["Required."]
    }
  }
  ```

- An explicitly supplied `0` is valid.
- A non-number, a non-finite value, or an out-of-range value returns
  `400 validation_error`. Out-of-range errors include a `snake_case` field key,
  for example:

  ```json
  {
    "type": "about:blank",
    "title": "Validation failed",
    "status": 400,
    "detail": "One or more fields are invalid.",
    "code": "validation_error",
    "errors": {
      "stress_level": ["Must be between 0 and 10."]
    }
  }
  ```

- Unknown properties are rejected with `400 validation_error` (reported under the
  unknown property key alongside a `"request"` entry that clients should ignore):

  ```json
  {
    "type": "about:blank",
    "title": "Validation failed",
    "status": 400,
    "detail": "One or more fields are invalid.",
    "code": "validation_error",
    "errors": {
      "request": ["The request field is required."],
      "extra_field": ["The value is invalid, has the wrong type, or is not an allowed property."]
    }
  }
  ```
- Both the backend and the ML service accept **0–24** for `study_hours_per_day`
  and `sleep_hours`, and **0–10** for all other features. Send values in those
  ranges.

### 8.2 Response

**`200 OK`**

```json
{
  "id": "8f0b1c6c-4f1e-4f08-9d5a-2d3f6a7b8c90",
  "risk_level": "Medium",
  "model_version": "1.0.0",
  "local_date": "2026-12-11",
  "created_at": "2026-12-11T21:12:00.0000000Z"
}
```

`risk_level` is exactly one of `Low`, `Medium`, `High`.

### 8.3 Cooldown

Only one assessment is allowed every **7 days** per user. An immediate resubmit
returns:

**`409 Conflict`**

```json
{
  "type": "about:blank",
  "title": "Assessment cooldown active",
  "status": 409,
  "detail": "You can submit a new assessment once every 7 days.",
  "code": "assessment_cooldown"
}
```

The backend checks the cooldown before calling the ML service, so a user in
cooldown receives `409 assessment_cooldown` without calling the ML service
(even if the ML service is down).

### 8.4 ML dependency errors

The backend calls the ML service; Flutter must not. Possible responses:

| HTTP | `code` | Meaning |
|---:|---|---|
| 502 | `ml_service_error` | ML returned a non-2xx response other than 503 |
| 502 | `invalid_ml_response` | ML returned malformed JSON or an invalid/missing `model_version` / `risk_level` |
| 503 | `ml_service_unavailable` | ML is unreachable or returned 503 |
| 503 | `ml_service_timeout` | ML did not respond within `Ml:TimeoutSeconds` (default 10) |

On these errors **no assessment is stored**. Show a retry message; do not invent
a local risk level.

---

## 9. Guidance

`GET /api/guidance`  
`GET /api/guidance?category=<category>`

Guidance is selected from the user's **latest** assessment risk level. The
`category` filter is optional and case-insensitive; it matches the whole
category string exactly apart from case (for example `Routine` matches
`routine`).

**Response: `200 OK`**

```json
[
  {
    "id": 1,
    "risk_level": "Medium",
    "category": "stress",
    "title": "Pause and check in with yourself",
    "content": "When pressure builds, take a short pause and note what feels most demanding right now. Choose one small next step instead of trying to solve everything at once.",
    "display_order": 1
  }
]
```

Items are ordered by `display_order`, then `id`.

- Before any assessment: `404 no_assessment`.
- A valid risk level with no matching content returns `200 []`. The repository
  seeds preliminary content for all three levels, but content can be changed by
  the content owner.
- The content is general wellbeing information, not medical advice or an
  emergency service. Display the safety notice in the app.
- Note: `guidance_seed.json` fields `conditions`, `priority`, `max_items`,
  `is_active`, and `disclaimer` are not currently applied by `GET /api/guidance`;
  guidance is filtered only by the user's latest `risk_level` and optional
  `category`.

---

## 10. Alerts

At most **one unread, unresolved** alert is active at a time.

### 10.1 List alerts

`GET /api/alerts` → `200 OK`, newest first.

```json
[
  {
    "id": "f5b0e7e2-6a71-4f58-9e51-9d6f9e7a3b10",
    "type": "daily_log",
    "message": "You haven't logged today's check-in yet.",
    "is_read": false,
    "read_at": null,
    "resolved_at": null,
    "created_at": "2026-12-11T21:15:00.0000000Z"
  }
]
```

Alert types:

| `type` | Raised when |
|---|---|
| `daily_log` | The user has no check-in for their current local date |
| `re_assessment` | 168 hours (7 days) or more have passed since the latest assessment |

Behaviour:

- `daily_log` alerts are scoped to the local day they were raised for. A previous
  day's alert is resolved and a fresh one is raised for the current day.
- A `re_assessment` alert takes precedence while active.
- After an alert is marked read, it becomes a repeat reminder only after 24 hours
  if its condition is still active. The same row is reused.
- Reading the list evaluates alerts and can create or resolve them.
- Resolved alerts remain in the list with `resolved_at` set.

### 10.2 Mark read

`PUT /api/alerts/{id}/read`

**Response: `200 OK`** with the updated alert (`is_read: true`, `read_at` set).
Marking an already-read alert is idempotent. Another user's alert returns
`404 alert_not_found`.

---

## 11. Recommended Flutter flow

1. On launch, read the stored JWT.
2. If present, call `GET /api/Profile/me` to validate it. On `401`, clear the
   token and show login.
3. After login/register, store `token` and `expires_at` securely.
4. Load `GET /api/dashboard` for the home screen.
5. On app resume, refresh the dashboard; it evaluates alerts.
6. Check-in screen: send all daily-log fields to `POST /api/logs`. Treat `201`
   and `200` both as success.
7. Assessment screen: send all ten features as numbers. Disable repeat
   submission after success. On `409 assessment_cooldown`, show the remaining
   cooldown message rather than retrying.
8. After a successful assessment, refresh `GET /api/dashboard` and
   `GET /api/guidance`.
9. Alerts screen: call `GET /api/alerts`; `PUT /api/alerts/{id}/read` when the
   user dismisses an alert.
10. On `401` from any protected call, clear the token and return to login.

### Minimal Dart client sketch

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({required this.baseUrl, this.token});

  final String baseUrl;
  String? token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> get(String path) async {
    final response = await http.get(Uri.parse('$baseUrl$path'), headers: _headers);
    return _decode(response);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  dynamic _decode(http.Response response) {
    final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    final code = decoded is Map ? decoded['code'] : null;
    throw ApiException(response.statusCode, code, decoded);
  }
}

class ApiException implements Exception {
  ApiException(this.statusCode, this.code, this.body);
  final int statusCode;
  final String? code;
  final dynamic body;
}
```

Do not log tokens, passwords, or full assessment payloads in production builds.

---

## 12. Local networking and HTTPS notes

- In `Development`, `UseHttpsRedirection()` is skipped, so `http://localhost:5105`
  does not redirect to HTTPS under either launch profile. Non-Development
  environments keep HTTPS redirection enabled; call HTTPS directly in staging/production
  so clients do not drop the `Authorization` header on redirect.
- Android emulator: `http://10.0.2.2:5105`.
- Physical device: host LAN IP, API bound to `0.0.0.0`, firewall open.
- iOS simulator can use `http://localhost:5105`; a physical iPhone needs the
  host LAN IP and may require an ATS exception for cleartext HTTP in development.
- There is no CORS configuration. Native Flutter is unaffected. Flutter Web
  would need a CORS policy on the backend before it can call the API.
- The ML service must stay on the internal network. Do not expose port 8000 to
  mobile clients and do not add its URL to the Flutter configuration.

---

## 13. Known limitations and client guidance

| Limitation | Client guidance |
|---|---|
| No refresh token / logout endpoint | Re-authenticate after `expires_at`; discard the token locally |
| JWT lifetime 24 h by default | Handle `401 unauthorized` globally |
| No pagination | Treat list endpoints as full snapshots |
| No CORS | Native mobile only unless backend CORS is added |
| Swagger Development-only | Do not depend on Swagger in production |
| ML is a hard dependency | Show retry UI for 502/503; never fabricate a risk level |
| Missing assessment fields are rejected | Always send all ten feature values |
| Explicit `0` is valid | Do not use `0` as an "unset" sentinel in the UI; require a real selection |
| Guidance is preliminary content | Show the non-diagnostic safety notice and allow content updates |
| Framework 404/405 include `code` | `not_found` / `method_not_allowed`; fall back to HTTP status for others |
| Unknown JSON fields are rejected | Send only documented fields on all endpoints |
| HTTPS redirect skipped in Development | Non-Development environments still redirect HTTP→HTTPS; call HTTPS directly |

---

## 14. Quick reference — assessment feature keys

```text
stress_level
anxiety_score
depression_score
exam_pressure
study_hours_per_day
sleep_hours
social_support
financial_stress
family_expectation
physical_activity
```

All ten are required, finite numbers: `study_hours_per_day` and `sleep_hours`
must be in **0–24**, and the remaining eight features must be in **0–10**.
