## **Phase 4: API design**  
**Conventions**  
- Base path is /api, all JSON, **snake_case** everywhere. This matches the SRS rule that the API and ML use the same feature names and your check-in field names.  
- Every endpoint except auth/\* requires Authorization: Bearer \<jwt>.  
- Timestamps are ISO 8601 UTC. local_date is yyyy-MM-dd.  
- DTOs are separate for requests and responses (NFR-05).  
**Error shape** (RFC 7807 ProblemDetails plus code)  
json  
{  
  "type": "about:blank",  
  "title": "Validation failed",  
  "status": 400,  
  "code": "validation_error",  
  "detail": "One or more fields are invalid.",  
  "errors": { "stress_level": \["Must be between 1 and 10."\] }  
}  
errors appears only on 400.  
  
|  |  |  |  
| - | - | - |  
| **Status** |  **code** |  **When** |  
| 400 |  validation_error |  Invalid or missing fields, wrong types, invalid timezone |  
| 401 |  invalid_credentials / unauthorized |  Bad login, or missing/expired token |  
| 404 |  not_found |  Record doesn't exist or belongs to another student (never 403, so existence isn't leaked) |  
| 404 |  no_assessment |  Student has no assessment yet |  
| 409 |  email_exists |  Duplicate registration |  
| 409 |  daily_assessment_limit |  Assessment already submitted today |  
| 502 |  ml_invalid_response |  ML returned something unusable |  
| 503 |  ml_unavailable |  ML down or timed out |  
| 500 |  server_error |  Unexpected, no internals exposed |  
  
#### **1. POST /api/auth/register (anonymous)**  
Request:  
json  
{  
  "full_name": "Sara Ahmed",  
  "email": "sara@example.com",  
  "password": "Passw0rdX",  
  "age": 21,  
  "gender": "female",  
  "academic_year": 3,  
  "time_zone": "Africa/Cairo"  
}  
Validation:  
- full_name is 2-100 characters.  
- email is a valid address, up to 256 characters, and unique case-insensitively.  
- password is 8-64 characters with at least one letter and one digit.  
- age is 16-60.  
- gender is one of the 3 values.  
- academic_year is 1-7.  
- time_zone is optional and defaults to UTC. If supplied it must be a valid IANA id.  
Response **201**:  
json  
{  
  "token": "\<jwt>",  
  "expires_at": "2026-12-10T18:00:00Z",  
  "user": { "id": "…", "full_name": "Sara Ahmed", "email": "sara@example.com" }  
}  
Errors: 400, 409 email_exists. The token lifetime is configurable (suggest 24 h). There is no refresh token.  
#### **2. POST /api/auth/login (anonymous)**  
Request: { "email": "…", "password": "…" }  
 Response **200**: same shape as register. Errors: 400, 401 invalid_credentials (same message whether the email or the password is wrong).  
#### **3. GET /api/profile**  
Response **200**:  
json  
{  
  "id": "…", "full_name": "Sara Ahmed", "email": "sara@example.com",  
  "age": 21, "gender": "female", "academic_year": 3,  
  "time_zone": "Africa/Cairo", "created_at": "…"  
}  
#### **4. PUT /api/profile**  
Request: full_name, age, gender, academic_year, time_zone, all required, with the same rules as register. Email and password cannot be changed, since no requirement covers that.  
 Response **200**: the updated profile. Errors: 400, 401.  
#### **5. POST /api/assessments**  
Request (all 10 required, numeric, no extra fields):  
json  
{  
  "stress_level": 7,  
  "anxiety_score": "TBD-Q6", "depression_score": "TBD-Q6", "exam_pressure": "TBD-Q6",  
  "study_hours_per_day": "TBD-Q6", "sleep_hours": "TBD-Q6", "social_support": "TBD-Q6",  
  "financial_stress": "TBD-Q6", "family_expectation": "TBD-Q6", "physical_activity": "TBD-Q6"  
}  
Validation: stress_level is an integer 1-10. The other nine use the types and ranges from Q6, and the same ranges are enforced in the DB CHECKs and the Pydantic schema.  
**Processing order** (this is what makes a failed prediction not consume the daily allowance):  
1. Authenticate, then validate (400).  
2. Compute the student's LocalDate. If an assessment exists for it, return **409 daily_assessment_limit** before calling ML.  
3. Call ML. On failure return 503 or 502 and **store nothing**.  
4. In one transaction: insert the assessment and resolve unresolved re_assessment alerts.  
5. If the unique index fires (a race), return 409 daily_assessment_limit.  
6. Load the guidance for the risk level and return it.  
Response **201**:  
json  
{  
  "id": "…",  
  "risk_level": "Medium",  
  "local_date": "2026-12-09",  
  "created_at": "2026-12-09T16:40:00Z",  
  "guidance": \[  
    { "id": 12, "category": "sleep", "title": "…", "content": "…", "display_order": 1 }  
  \]  
}  
Errors: 400, 401, 409, 502, 503.  
#### **6. GET /api/assessments?page=1&page_size=20**  
page defaults to 1. page_size defaults to 20, maximum 50. Invalid values return 400. The list is newest first and covers only the caller's own records.  
 Response **200**:  
json  
{  
  "page": 1, "page_size": 20, "total_count": 3,  
  "items": \[  
    { "id": "…", "risk_level": "High", "local_date": "2026-12-09",  
      "created_at": "…", "stress_level": 7, "…": "the other 9 features" }  
  \]  
}  
#### **7. GET /api/assessments/latest**  
Response **200**: same shape as the POST response, { id, risk_level, local_date, created_at, guidance\[\] }.  
 Error: 404 no_assessment, so Flutter prompts the student to take one.  
#### **8. GET /api/assessments/{id}**  
Response **200**: one item as in the list. Error: 404 not_found.  
#### **9. GET /api/guidance**  
Guidance blocks for the student's latest risk level, ordered by display_order.  
 Response **200**: { "risk_level": "High", "items": \[ { id, category, title, content, display_order } \] }  
 Error: 404 no_assessment.  
#### **10. POST /api/logs (create or update today's check-in)**  
Request:  
json  
{ "mood": 3, "sleep_hours": 6.5, "study_hours": 4, "stress_level": 6, "tasks_count": 5, "notes": "Busy day" }  
Validation:  
- mood is an integer 1-5.  
- sleep_hours and study_hours are 0-24 with at most 2 decimals.  
- stress_level is an integer 1-10.  
- tasks_count is an integer >= 0.  
- notes is optional, up to 500 characters.  
- Any date field is ignored, and the backend always uses today's local date. This means backdated and future check-ins are impossible.  
Behavior: upsert on (UserId, LocalDate). Set SubmittedAt = now. In the same transaction, resolve unresolved daily_log alerts.  
 Response: **201** if created, **200** if an existing check-in was updated.  
json  
{  
  "id": "…", "local_date": "2026-12-09",  
  "mood": 3, "sleep_hours": 6.5, "study_hours": 4, "stress_level": 6,  
  "tasks_count": 5, "notes": "Busy day",  
  "created_at": "…", "submitted_at": "…"  
}  
Errors: 400, 401.  
#### **11. GET /api/logs?from=2026-12-01&to=2026-12-09&page=1&page_size=30**  
from and to are optional local_date filters (inclusive, from <= to or 400). Paging is as above, with a default page_size of 30 and a maximum of 100. The list is newest first.  
 Response **200**: { page, page_size, total_count, items: \[ same shape as the POST response \] }  
#### **12. GET /api/logs/today**  
Lets Flutter prefill the form when the student edits today's check-in. This is a small helper endpoint and can be dropped if you'd rather the dashboard carry it.  
 Response **200**: the log object. Error: 404 not_found if none today.  
#### **13. GET /api/logs/{id}**  
Response **200**: the log object. Error: 404 not_found.  
#### **14. GET /api/alerts**  
**Runs the alert evaluation first**, then returns unresolved alerts, newest first.  
 Response **200**:  
json  
{  
  "unread_count": 1,  
  "items": \[  
    { "id": "…", "type": "daily_log",  
      "message": "Time for your daily check-in.", "is_read": false, "created_at": "…" }  
  \]  
}  
type is daily_log or re_assessment only.  
#### **15. PUT /api/alerts/{id}/read**  
No body. Idempotent.  
 Response **200**: { "id": "…", "is_read": true, "read_at": "…" }  
 Error: 404 not_found (including another student's alert).  
#### **16. GET /api/dashboard**  
**Runs the alert evaluation first.**  
 Response **200**:  
json  
{  
  "full_name": "Sara Ahmed",  
  "latest_assessment": { "id": "…", "risk_level": "Medium", "created_at": "…" },  
  "unread_alerts_count": 1,  
  "checked_in_today": false,  
  "assessed_today": true  
}  
latest_assessment is null for a new student. This is not an error, so Flutter shows the "take your first assessment" prompt.  
#### **17. ML service endpoints**  
POST /predict and GET /health, as defined in section 5 of Phase 3.  
## **Documentation changes**  
I haven't generated the updated files yet. These are the exact edits:  
- **Component Responsibilities:** "16 features" becomes 10 in both places. Add timezone handling and lazy alert evaluation to the Backend. Update the ML response to risk_level and model_version. Replace the AlertService description with the two reminders.  
- **System Workflow:**  
  - Flow B gets the daily-limit check before the ML call.  
  - Flow C becomes: check-in is upserted and resolves the reminder, and alerts are evaluated lazily on dashboard or alert requests.  
  - Flow D is unchanged.  
- **Usecase_notes:**  
  - UC-04 gets a 409 alternative flow.  
  - UC-07 becomes upsert behavior and no longer includes UC-11.  
  - UC-11's trigger becomes "on GET /alerts or GET /dashboard".  
  - The five old rules are replaced by the two reminders.  
  - The profile now has age and timezone.  
- **SRS:**  
  - Section 9 items 1, 2, 4, 5, 6 and 7 are closed.  
  - Add stress 1-10 to 5.2.  
  - Section 5.1 says age instead of "date of birth or age".  
  - The list numbering is fixed.  
  - Section 2.1 mentions the database as a component.  
