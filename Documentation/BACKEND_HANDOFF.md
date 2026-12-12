# ReVive Backend Engineer Handoff

**Branch:** `fix/integration`  
**Status:** Verified — backend builds (`0` warnings, `0` errors), migration `20261212161424_WidenSleepStudyHoursRange` applied, `tests/contract` (`4/4` with `ML/requirements-dev.txt`), `tests/api_e2e.py --group all` (`113/113`), and all live checklist items passed.

---

## 1. Changed C# Files (UNVERIFIED)

| File | Why Changed |
|---|---|
| `Data/Configurations/AssessmentConfiguration.cs` | Widened `CK_Assessments_StudyHoursPerDay` and `CK_Assessments_SleepHours` from `0–10` to `0–24` to match `appsettings.json`, `ML/app/schemas.py`, `ML/schemas/predict_request.schema.json`, and `DailyLogs`. |
| `Services/AssessmentService.cs` | Added read-only 7-day cooldown pre-check (`EnsureNotInCooldownAsync`) before calling `IMlClient.PredictAsync` while keeping the `UPDLOCK, HOLDLOCK` re-check inside the transaction; updated `CreateAssessmentRequest` property reads to `.Value`. |
| `DTOs/Assessment/CreateAssessmentRequest.cs` | Added `[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]` and switched all 10 properties to `[Required(ErrorMessage = "Required.")] public double? ...` so missing/`null` fields report per-field `snake_case` keys while `0` remains valid. |
| `DTOs/DailyLogs/UpsertDailyLogRequest.cs` | Added `[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]` and switched all 5 numeric properties to `[Required(ErrorMessage = "Required.")]` nullable types so omitted/`null` numeric fields return `400` instead of defaulting to `0`. |
| `Services/DailyLogService.cs` | Updated `Apply` to read `.Value` on the validated nullable properties of `UpsertDailyLogRequest`. |
| `DTOs/Profile/UpdateProfileRequest.cs` | Added `[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]` so unknown JSON fields return `400 validation_error`. |
| `Services/Ml/MlClient.cs` | On non-2xx responses from FastAPI, safely reads up to 4096 bytes and logs `status`, `error`, `detail`, and `fields` (truncated to 300 chars / 10 fields, never logging request payloads or submitted values). Empty, non-JSON, or unreadable bodies do not alter the `503`/`502` `ApiException` mapping. |
| `Program.cs` | Wrapped `app.UseHttpsRedirection()` in `if (!app.Environment.IsDevelopment())` so Development HTTP requests do not redirect to HTTPS. Non-Development environments are unchanged. |
| `Infrastructure/ServiceCollectionExtensions.cs` | In `CustomizeProblemDetails`, added `code` (`"not_found"` for 404, `"method_not_allowed"` for 405) only when `!context.ProblemDetails.Extensions.ContainsKey("code")`. |
| `Services/DashboardService.cs` | Set `UnreadAlertCount = !alertEvaluationSucceeded ? 0 : unreadAlerts.Count` so `unread_alert_count` is consistent with `active_alert: null` if `EvaluateAsync` fails. |

---

## 2. Migration Note & Required Commands

The previous migration (`20261211180642_AlignAssessmentFeatureConstraints`) tightened `CK_Assessments_SleepHours` and `CK_Assessments_StudyHoursPerDay` to `0–10`. We are **intentionally widening** those two constraints back to `0–24`.

**Generate and apply the migration BEFORE running the app or executing `tests/api_e2e.py`:**

```powershell
dotnet restore
dotnet build
dotnet ef migrations add WidenSleepStudyHoursRange
```

Inspect the generated `Migrations/*_WidenSleepStudyHoursRange.cs` file and confirm it **only** updates `CK_Assessments_SleepHours` and `CK_Assessments_StudyHoursPerDay` to `[0, 24]`. If it contains anything besides those two constraints, stop and report it. Then apply, commit the migration files and model snapshot to `fix/integration`, and run:

```powershell
dotnet ef database update
dotnet run --launch-profile http
```

---

## 3. Required Configuration

- **`Jwt:SigningKey`** (required, min 32 chars, not stored in `appsettings.json`):
  ```powershell
  dotnet user-secrets set "Jwt:SigningKey" "<your-32+-char-secret>"
  ```
  Or set environment variable `Jwt__SigningKey`.
- **`ConnectionStrings:DefaultConnection`**: Defaults to SQL Server LocalDB (`ReViveDB`) in `appsettings.json`.
- **`Ml:BaseUrl` / `Ml:TimeoutSeconds`**: Defaults to `http://127.0.0.1:8000` and `10` in `appsettings.json`.

---

## 4. Live Test Checklist (Verified)

> **Note:** Every assessment submission expected to return `200 OK` requires a fresh user (7-day cooldown), including each boundary value in item 1. Items 5 and 8 also require a user who is not in cooldown.

1. **Sleep / study boundaries (`POST /api/assessments`)**:
   - `sleep_hours` / `study_hours_per_day` in `{0, 10, 10.5, 24}` (using a fresh user per `200` submission, with valid remaining fields) → `200 OK` with `risk_level` and `model_version`.
   - `sleep_hours` / `study_hours_per_day` in `{-0.1, 24.1}` → `400 validation_error` with `errors.sleep_hours` / `errors.study_hours_per_day`.
2. **Cooldown with ML up & down (`POST /api/assessments`)**:
   - Submit once → `200 OK`.
   - Immediate resubmit with ML **up** → `409 assessment_cooldown` and **0** new `/predict` calls on ML.
   - Immediate resubmit with ML **down** → `409 assessment_cooldown` (not `503`).
   - Fresh user (no cooldown) with ML **down** → `503 ml_service_unavailable`.
3. **Two concurrent submits (`POST /api/assessments`)**:
   - Send two simultaneous valid requests for the same fresh user → one `200 OK` (saved), one `409 assessment_cooldown` (only one row persisted in `Assessments`).
4. **Missing, `null`, and unknown fields**:
   - Missing or `null` field on `POST /api/assessments` (e.g. omit `stress_level` or send `"stress_level": null`) → `400 validation_error` with `"stress_level": ["Required."]`.
   - Missing or `null` numeric field on `POST /api/logs` → `400 validation_error` under that field's `snake_case` key; explicit `0` on `sleep_hours`, `study_hours`, `stress_level`, `tasks_count` → `201`/`200`.
   - Unknown field (e.g. `"unexpected": true`) on `PUT /api/profile/me` (sending `time_zone_id`), `POST /api/logs`, `POST /api/assessments` → `400 validation_error` with `"request": ["The request field is required."]` and `"unexpected": ["The value is invalid, has the wrong type, or is not an allowed property."]`.
5. **ML unavailable (`POST /api/assessments`)**:
   - Stop ML service (or point `Ml:BaseUrl` to an unreachable port) for a user who is not in cooldown → `503 ml_service_unavailable`.
6. **Framework `404` / `405` codes**:
   - `GET /api/unknown` or `GET /api/logs/not-a-guid` → `404` with `"code": "not_found"`.
   - `GET /api/assessments` or `PATCH /api/logs` → `405` with `"code": "method_not_allowed"` and `Allow` header preserved.
7. **No HTTPS redirect in Development**:
   - Start with `--launch-profile https` (`ASPNETCORE_ENVIRONMENT=Development`) and call `GET http://localhost:5105/api/profile/me` with a valid JWT → `200 OK` (no `307` redirect).
8. **ML error logging on non-2xx response (using `tests/ml_stub.py`, user not in cooldown)**:
   - Start `ml_stub.py` (`python tests/ml_stub.py --host 127.0.0.1 --port 8001`) and point `Ml:BaseUrl` to `http://127.0.0.1:8001`.
   - Submit `POST /api/assessments` with `stress_level: 0.5` → `ml_stub.py` returns HTTP `500` `{"error":"internal_error","detail":"stub failure"}` → backend logs `ML service returned HTTP status 500. error=internal_error detail=stub failure fields=(none)` and returns `502 ml_service_error` to the client.
   - Submit with `stress_level: 7.7` → `ml_stub.py` returns HTTP `503` `{"error":"service_unavailable","detail":"stub unavailable"}` → backend logs `ML service returned HTTP status 503. error=service_unavailable detail=stub unavailable fields=(none)` and returns `503 ml_service_unavailable`.

---

## 5. Using `tests/ml_stub.py` and `tests/api_e2e.py`

Start the real ML service (`http://127.0.0.1:8000`), the backend (`http://localhost:5105`), and the error-path stub (`http://127.0.0.1:8001` with a second backend instance on `http://localhost:5106` launched with `--no-launch-profile`, `ASPNETCORE_ENVIRONMENT=Development`, `ASPNETCORE_URLS=http://localhost:5106`, `Ml__BaseUrl=http://127.0.0.1:8001`, and `Ml__TimeoutSeconds=1` so `ASMT-27` times out before `ml_stub.py`'s 3s delay). For `SEC-05`, export `Jwt__SigningKey` (matching the backend's `Jwt:SigningKey` user-secret / config, without writing it to disk) in the test runner's process environment:

```bash
python tests/ml_stub.py --host 127.0.0.1 --port 8001
python tests/api_e2e.py --group all --error-base-url http://localhost:5106 --stub-url http://127.0.0.1:8001 --verbose
```

For `tests/contract`, install `ML/requirements-dev.txt` (includes `httpx2==2.18.1` for `starlette.testclient`).

`tests/api_e2e.py` was updated and verified (`113/113` passed) in `ASMT-13`, `VAL-03`, `VAL-08`, and `VAL-10` to expect:
- `400 validation_error` for unknown properties on `PUT /api/profile/me`, `POST /api/logs`, and `POST /api/assessments` (while verifying `user_id`/`local_date` are never stored and no assessment is persisted).
- `code == "not_found"` / `"method_not_allowed"` on framework `404`/`405` responses.

---

## 6. Contract Changes Flutter Must Know About

1. **Unknown JSON fields are rejected (`400 validation_error`)** across all request endpoints (`PUT /api/Profile/me`, `POST /api/logs`, `POST /api/Assessments`, as well as Auth).
2. **All five daily-log numeric fields are required** (`mood`, `sleep_hours`, `study_hours`, `stress_level`, `tasks_count`); omitting any or sending `null` returns `400 validation_error`. Explicit `0` is valid except for `mood` (`1–5`).
3. **Framework `404` and `405` responses now include `code`** (`"not_found"` / `"method_not_allowed"`).
4. **Assessment hour fields (`study_hours_per_day`, `sleep_hours`) accept `0–24`**; `physical_activity` is a **`0–10` activity score** (not days/week).
5. **Missing assessment fields are now reported under their own `snake_case` keys** (e.g. `"stress_level": ["Required."]`) instead of `"request"`.

---

## 7. Known Limitations (Not Fixed)

- **Lazy resolution of `re_assessment` alerts**: `AssessmentService.CreateAsync` does not call `AlertService.EvaluateAsync`; the `re_assessment` alert resolves on the next `GET /api/dashboard` or `GET /api/alerts` call.
- **`TimeZoneId` change across midnight**: Switching timezones backward across midnight after logging today's check-in leaves the existing row's `LocalDate` on the future date, so the next day's `POST /api/logs` updates that row (`200 OK`) rather than creating a new one (`201 Created`).
- **Narrower v1.0.0 model training ranges**: `sleep_hours` (~`3–10`), `study_hours_per_day` (~`0–14`), and `physical_activity` split thresholds (~`0–7`) are narrower than the API bounds (`0–24` / `0–10`).
- **Guidance seed fields not applied**: `conditions`, `priority`, `max_items`, `is_active`, and `disclaimer` in `guidance/guidance_seed.json` are not applied by `GET /api/guidance`.
