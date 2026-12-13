# ReVive

## Software Requirements Specification

### Student burnout prediction and tracking app

**Version 2.0 -- rebuilt 9 December 2026 from the design audit decisions
(Q1--Q56)**

## 1. Introduction

### 1.1 Purpose

This document specifies the requirements of Revive, a mobile application
that lets a university student estimate their burnout level (Low, Medium
or High) from ten self-reported inputs, follow level-specific guidance,
keep a daily check-in log, and receive reminders. It replaces all
earlier versions of the SRS.

### 1.2 Scope

-   **In scope:** registration with consent, login and session refresh,
    profile and password change, burnout assessment (ML prediction),
    guidance, daily check-in, two reminder alerts, dashboard, history
    and progress, delete-all history.
-   **Out of scope in this release:** push notifications, admin or CMS,
    password recovery, email change, account deletion, streaks,
    probability or confidence output, role-based access, background
    jobs.

### 1.3 System context

Three runtime parts: the Flutter app (client), the Backend API (single
source of business rules, authentication, persistence and alert logic)
and the ML Service (FastAPI, prediction only, reachable only from the
Backend API). The Student is the only primary actor; the ML Service is
the only secondary actor. The Backend API is the system itself and is
not an actor.

### 1.4 Definitions

  -----------------------------------------------------------------------
  Term                                Meaning
  ----------------------------------- -----------------------------------
  Local date                          The calendar date "today" in the
                                      student's profile timezone, always
                                      computed by the server. Client-sent
                                      dates are ignored.

  Cycle                               The period between one assessment
                                      and the next. Re-assessment
                                      reminders are anchored to the
                                      latest assessment date.

  Active alert                        The single alert with status
                                      unread, or none.

  Feature contract                    The ten model inputs with type and
                                      range in section 5.2. The same
                                      table is used by Flutter, the
                                      Backend API and the ML Service.
  -----------------------------------------------------------------------

## 2. Overall Description

### 2.1 Actors

  -----------------------------------------------------------------------
  Actor                   Type                    Description
  ----------------------- ----------------------- -----------------------
  Student                 Primary                 Authenticated end user.
                                                  Every authenticated
                                                  user is a student, so
                                                  the JWT carries no role
                                                  claim; the subject
                                                  claim (student id) is
                                                  enough.

  ML Service              Secondary               FastAPI service that
                                                  returns risk_level and
                                                  model_version for the
                                                  ten features.
  -----------------------------------------------------------------------

### 2.2 Assumptions and constraints

-   Students are 18 or older and confirm this at registration.
-   The model was trained on a dataset whose values are 0--10 scales
    (see 5.2). Results are indicative only, never a diagnosis.
-   The Backend API and the ML Service run on a private network; only
    the Backend API is publicly reachable.
-   There is no scheduler. All time-based rules are evaluated when the
    student calls an endpoint.
-   Guidance content is written in English and seeded by database
    migration.

## 3. Business Rules

  -----------------------------------------------------------------------
  ID                                  Rule
  ----------------------------------- -----------------------------------
  BR-01                               All users are students and may
                                      access only their own data. A
                                      request for another student's
                                      resource returns 404 (existence is
                                      never revealed).

  BR-02                               The prediction uses exactly the ten
                                      features in 5.2. Profile fields
                                      (age, gender, academic year) never
                                      feed the model.

  BR-03                               At most one successful assessment
                                      per local day. A second attempt
                                      returns 429. Failed submissions
                                      (502, 503, 500) do not save data
                                      and do not consume the day.

  BR-04                               One check-in per local day.
                                      Submitting again on the same day
                                      updates today's record. Past and
                                      future dates are not accepted.

  BR-05                               Two alert types exist:
                                      re_assessment and daily_log. They
                                      are mutually exclusive; at most one
                                      alert is unread at any time.

  BR-06                               Re-assessment is due 3 days after
                                      the last assessment when the level
                                      is High, and 7 days after when the
                                      level is Low or Medium. It never
                                      fires for a student with no
                                      assessment.

  BR-07                               A daily_log alert exists only while
                                      the student has no check-in for the
                                      local day.

  BR-08                               Every result and guidance screen
                                      shows "This is not a medical
                                      diagnosis". High-level guidance
                                      always points to a university
                                      counselor, a mental health
                                      professional and a helpline taken
                                      from configuration.

  BR-09                               Registration requires accepting
                                      consent and confirming age 18 or
                                      older. Consent timestamp and policy
                                      version are stored.

  BR-10                               Delete-all history is the only
                                      consent-withdrawal path. The
                                      consent text states this.

  BR-11                               Check-in data is stored for history
                                      and progress only. It does not
                                      trigger alerts and does not feed
                                      the model.
  -----------------------------------------------------------------------

## 4. Functional Requirements

Each requirement names its use case (UC) and the owning component.
Endpoints and validation are written inside the requirement that needs
them.

  -----------------------------------------------------------------------------------
  ID                Requirement                UC                Owner
  ----------------- -------------------------- ----------------- --------------------
  FR-01             **Register.** POST         UC-01             AuthService
                    /auth/register takes name,                   
                    email, password,                             
                    consent_accepted (must be                    
                    true), is_adult (must be                     
                    true) and the device IANA                    
                    timezone (falls back to                      
                    UTC if missing). Optional:                   
                    age (≥ 18), gender (male,                    
                    female,                                      
                    prefer_not_to_say),                          
                    academic_year. Email is                      
                    unique. The response                         
                    always contains an access                    
                    token and a refresh token                    
                    (auto-login). The server                     
                    stores consent_given_at                      
                    and policy_version.                          

  FR-02             **Login.** POST            UC-02             AuthService
                    /auth/login with email and                   
                    password returns access                      
                    and refresh tokens. Failed                   
                    logins are rate limited                      
                    (5--10 failures per minute                   
                    per IP and account) and                      
                    return 401 with the                          
                    standard error body.                         

  FR-03             **Session.** Access token  UC-14, UC-12      AuthService
                    lifetime about 1 hour,                       
                    refresh token about 7                        
                    days. POST /auth/refresh                     
                    rotates the refresh token                    
                    (stored hashed).                             
                    Presenting an                                
                    already-rotated token                        
                    after a 5 second grace                       
                    window revokes the session                   
                    family. POST /auth/logout                    
                    revokes the current                          
                    device's refresh token                       
                    only. Flutter serializes                     
                    concurrent refresh calls                     
                    (single flight). Expired                     
                    tokens are cleaned lazily                    
                    on access.                                   

  FR-04             **Profile.** GET/PUT       UC-03, UC-11      ProfileService
                    /profile reads and edits                     
                    name, age, gender,                           
                    academic_year and                            
                    timezone. Email change is                    
                    not supported. PUT                           
                    /profile/password needs                      
                    the current password and a                   
                    new one (minimum 8                           
                    characters, at least one                     
                    letter and one number) and                   
                    revokes all refresh                          
                    tokens. A forgotten                          
                    password cannot be                           
                    recovered in this release;                   
                    the login screen says so.                    

  FR-05             **Assessment input.** POST UC-04, UC-15      AssessmentService
                    /assessments takes the ten                   
                    features as a named JSON                     
                    object. The Backend API                      
                    validates every field                        
                    against 5.2 and returns                      
                    422 with field errors.                       
                    Flutter validates the same                   
                    ranges from one shared                       
                    constants file and keeps                     
                    the ten answers locally                      
                    (flutter_secure_storage,                     
                    keyed by user id) until                      
                    submission succeeds or the                   
                    user logs out.                               

  FR-06             **Assessment processing    UC-04, UC-16      AssessmentService,
                    order.** (1) Idempotency                     MlClient
                    lookup on the                                
                    Idempotency-Key header:                      
                    same key and same body                       
                    replays the saved                            
                    response, same key with a                    
                    different body returns                       
                    409. (2) Cooldown check: a                   
                    second assessment on the                     
                    local date returns 429.                      
                    (3) ML call with 5 s                         
                    timeout. (4) One DB                          
                    transaction saves the                        
                    assessment (ten inputs,                      
                    risk_level, model_version)                   
                    and the                                      
                    AssessmentDailyAttempts                      
                    row. (5) Alert evaluation                    
                    and guidance lookup run                      
                    after the commit and are                     
                    non-fatal.                                   

  FR-07             **ML call.** MlClient      UC-16             MlClient, ML Service
                    posts the ten features to                    
                    POST /predict with                           
                    X-API-Key and                                
                    X-Request-ID. The ML                         
                    Service returns risk_level                   
                    (Low, Medium, High) and                      
                    model_version, read from                     
                    the model artifact at                        
                    startup. A 422, an invalid                   
                    label or a contract                          
                    mismatch is logged and                       
                    returned to the student as                   
                    502. A timeout (5 s) or                      
                    connection failure is                        
                    returned as 503. Flutter                     
                    timeout is 10 s. The API                     
                    does not call GET /health.                   

  FR-08             **Guidance.** Guidance is  UC-10             GuidanceService
                    seeded per level (Low,                       
                    Medium, High) in blocks:                     
                    Sleep, Study habits,                         
                    Activity and breaks. GET                     
                    /guidance/{level} returns                    
                    the blocks; the assessment                   
                    response and GET                             
                    /assessments/latest embed                    
                    the blocks of the current                    
                    level. History entries                       
                    show only level and date.                    
                    The disclaimer (BR-08)                       
                    and, for High, the support                   
                    pointer are added by the                     
                    server and are also                          
                    present as fallback text                     
                    in Flutter, so a missing                     
                    guidance row never hides                     
                    them.                                        

  FR-09             **Daily check-in.** POST   UC-05             CheckInService
                    /checkins upserts the                        
                    record for the                               
                    server-computed local                        
                    date. Fields: mood (int                      
                    1--5), sleep_hours                           
                    (0--24), study_hours                         
                    (0--24), stress_level (int                   
                    0--10, same scale as the                     
                    assessment), tasks_count                     
                    (int ≥ 0, tasks planned),                    
                    notes (optional text). No                    
                    backfill and no future                       
                    dates.                                       

  FR-10             **Alerts.** AlertService   UC-17, UC-07,     AlertService
                    is the only component that UC-08             
                    creates or changes alerts.                   
                    It evaluates after an                        
                    assessment, after a                          
                    check-in, and on GET                         
                    /dashboard and GET                           
                    /alerts, using the                           
                    algorithm in 5.5. PUT                        
                    /alerts/{id}/read sets                       
                    status read. GET /alerts                     
                    returns the last 20                          
                    alerts, newest first. If                     
                    persistence fails during a                   
                    GET, the response returns                    
                    active_alert null and the                    
                    error is logged.                             

  FR-11             **Dashboard.** GET         UC-06             DashboardService
                    /dashboard returns                           
                    latest_level,                                
                    last_assessment_date,                        
                    last_checkin_date,                           
                    unread_alert_count (0                        
                    or 1) and active_alert.                      
                    For a student with no                        
                    assessment, latest_level                     
                    and last_assessment_date                     
                    are null and Flutter shows                   
                    "No assessment yet -- take                   
                    your first assessment".                      
                    Check-ins are allowed                        
                    before the first                             
                    assessment.                                  

  FR-12             **History and progress.**  UC-09             HistoryService
                    GET /history/assessments                     
                    returns risk_level over                      
                    time. GET                                    
                    /history/checkins returns                    
                    mood, sleep_hours,                           
                    study_hours and                              
                    stress_level over time.                      
                    Both accept limit, offset,                   
                    sort (asc or desc),                          
                    from_date and to_date and                    
                    return raw ordered                           
                    records; Flutter only                        
                    draws the charts.                            
                    Assessment hours and                         
                    check-in hours are                           
                    different series and are                     
                    never drawn on one chart.                    

  FR-13             **Delete-all history.**    UC-13             HistoryService
                    DELETE /history removes                      
                    the student's assessments,                   
                    check-ins, alerts and                        
                    idempotency records in one                   
                    transaction.                                 
                    AssessmentDailyAttempts                      
                    (student_id, local_date                      
                    only) is kept so the daily                   
                    limit still holds.                           
                    Afterwards latest_level                      
                    and last_assessment_date                     
                    are null and no                              
                    re-assessment alert fires                    
                    until a new assessment                       
                    exists.                                      

  FR-14             **Errors.** Every endpoint All               All services
                    returns errors as {code,                     
                    message, details}. Field                     
                    errors are in details.                       
                    Status codes are listed in                   
                    section 7.                                   

  FR-15             **Request tracing.** The   All               API gateway layer
                    API creates an                               
                    X-Request-ID for each                        
                    request, forwards it to                      
                    the ML Service and                           
                    includes it in logs.                         
  -----------------------------------------------------------------------------------

## 5. Data Requirements

### 5.1 Stored entities

  -----------------------------------------------------------------------
  Entity                              Main fields
  ----------------------------------- -----------------------------------
  Users                               id, name, email (unique),
                                      password_hash, age, gender,
                                      academic_year, timezone,
                                      consent_accepted, consent_given_at,
                                      policy_version, created_at

  RefreshTokens                       id, student_id, token_hash,
                                      family_id, expires_at, revoked_at,
                                      created_at

  Assessments                         id, student_id, local_date, the ten
                                      features, risk_level,
                                      model_version, created_at

  AssessmentDailyAttempts             id, student_id, local_date,
                                      created_at (unique on student_id +
                                      local_date; no health data)

  IdempotencyKeys                     id, student_id, idempotency_key,
                                      request_hash, response_body,
                                      status_code, expires_at (unique on
                                      student_id + key; 24 h)

  CheckIns                            id, student_id, local_date, mood,
                                      sleep_hours, study_hours,
                                      stress_level, tasks_count, notes,
                                      created_at, updated_at (unique on
                                      student_id + local_date)

  Alerts                              id, student_id, type, severity,
                                      message, source_record, status,
                                      dedupe_key (unique), created_at

  Guidance                            id, level, category, title, body,
                                      sort_order (seeded)
  -----------------------------------------------------------------------

### 5.2 Feature contract

Source: summary statistics of the training data (1,000,000 rows,
unscaled). All ten values are continuous 0--10 style scales. Students
enter them as sliders; the API accepts decimals and rounds nothing. The
ML artifact contains any scaler, so raw values are sent.

  ----------------------------------------------------------------------------------
  Feature               Type           Training range      API accepts Higher means
  --------------------- ------------ ---------------- ---------------- -------------
  stress_level          float                 0 -- 10          0 -- 10 more stress

  anxiety_score         float                 0 -- 10          0 -- 10 more anxiety

  depression_score      float        0 -- 8.53 (scale          0 -- 10 more
                                             0 -- 10)                  depression

  exam_pressure         float                 1 -- 10          1 -- 10 more pressure

  study_hours_per_day   float                 0 -- 14          0 -- 24 more study

  sleep_hours           float                 3 -- 10          0 -- 24 more sleep

  social_support        float                 0 -- 10          0 -- 10 more support
                                                                       (better)

  financial_stress      float                 0 -- 10          0 -- 10 more stress

  family_expectation    float                 0 -- 10          0 -- 10 more
                                                                       expectation

  physical_activity     float                  0 -- 7           0 -- 7 more activity
                                                                       (days per
                                                                       week, to be
                                                                       confirmed)
  ----------------------------------------------------------------------------------

-   **Clamping rule:** for study_hours_per_day and sleep_hours the API
    accepts realistic values (0--24) but the ML Service clamps them to
    the training range (study 0--14, sleep 3--10) before predicting. A
    student outside that range gets a prediction as if at the nearest
    bound.
-   **Single source:** the ML Service schema is the source of truth; the
    API schema and the Flutter constants are generated or checked from
    this table by contract tests.
-   **Series separation:** assessment sleep_hours and
    study_hours_per_day are typical daily values; check-in sleep_hours
    and study_hours are that day's values.
-   **Open item:** the unit of physical_activity is assumed to be days
    per week because the range is 0--7. Flutter label and help text
    depend on confirmation.

### 5.3 Prediction data

Each Assessment stores the ten inputs, risk_level (Low, Medium, High)
and model_version. Probabilities and confidence are not returned, stored
or displayed in this release.

### 5.4 Check-in data

Fields and scales are final: mood 1--5 integer; sleep_hours and
study_hours 0--24; stress_level 0--10 (same scale as the assessment,
replacing the earlier 1--5 decision); tasks_count integer ≥ 0 meaning
tasks planned; notes optional.

### 5.5 Alert data and evaluation

  -----------------------------------------------------------------------
  Type              Trigger           Severity          Message (English
                                                        template)
  ----------------- ----------------- ----------------- -----------------
  re_assessment     Today minus last  high (High        It has been a
                    assessment date ≥ level), medium    while since your
                    3 days (High) or  (Low or Medium    last burnout
                    ≥ 7 days (Low,    level)            assessment. Take
                    Medium). Never                      a new one to
                    when no                             update your plan.
                    assessment                          
                    exists.                             

  daily_log         No check-in for   info              You haven't
                    the local date.                     logged today's
                                                        check-in yet.
  -----------------------------------------------------------------------

**Status:** unread, read or superseded. Superseded is system-set and
distinct from read. The dashboard counts only unread.

**dedupe_key:** re_assessment = student_id + type + last assessment id
(one per cycle); daily_log = student_id + type + local date. The column
is unique, and creation uses insert-or-ignore so concurrent GET
/dashboard and GET /alerts cannot create duplicates.

**Evaluation steps (AlertService):**

1.  Compute the local date from the profile timezone.
2.  Supersede every unread alert that no longer applies (older daily_log
    alerts, re_assessment alerts of a previous cycle).
3.  If an assessment exists and the re-assessment is due: if this
    cycle's re_assessment alert is unread, it is the active alert; if it
    was already read, create nothing for it and continue to step 4; if
    it does not exist, create it and make it active.
4.  If no re_assessment alert is active and there is no check-in today,
    create (or keep) today's daily_log alert as active.
5.  Saving a check-in supersedes today's unread daily_log alert. Saving
    an assessment supersedes unread re_assessment alerts.
6.  Return the active alert or null.

### 5.6 Retention and privacy

-   Data stays in the project database while the account exists.
    Students can delete all assessments, check-ins and alerts at any
    time (FR-13). Account deletion is not available; data is removed at
    the end of the project term when the evaluation environment is torn
    down.
-   Consent is recorded at registration with timestamp and policy
    version.
-   The idempotency record stores the response body for 24 hours;
    delete-all removes it.

## 6. Non-Functional Requirements

  -----------------------------------------------------------------------
  ID                                  Requirement
  ----------------------------------- -----------------------------------
  NFR-01                              **Performance.** ML call timeout 5
                                      s; Flutter assessment request
                                      timeout 10 s; non-ML endpoints p95
                                      under 500 ms under light load;
                                      10--50 concurrent users for the
                                      demonstration. A cold start of the
                                      ML Service on the first request is
                                      acceptable and documented; keep it
                                      warm for demonstrations.

  NFR-02                              **Transport and service security.**
                                      HTTPS with a CA-issued certificate
                                      between Flutter and the API. The ML
                                      Service has no public port, sits on
                                      a private Docker or internal
                                      network, and requires the shared
                                      X-API-Key on every request. JWT
                                      secret, ML key and database URL are
                                      environment variables or secrets,
                                      never in source control.

  NFR-03                              **Data integrity.** Atomic
                                      transactions (no partial writes),
                                      versioned schema migrations,
                                      regular database backups.

  NFR-04                              **Usability.** The app shows clear
                                      messages for validation errors, a
                                      limit reached (429) and temporary
                                      ML failure (retry with answers
                                      preserved).

  NFR-05                              **Testability.** Contract tests
                                      verify that Flutter constants, API
                                      validation and the ML schema match
                                      the feature table. Unit tests cover
                                      alert evaluation, cooldown and
                                      idempotency order.

  NFR-06                              **Privacy in logs.** Never log
                                      assessment or check-in payloads or
                                      scores. Log only request_id,
                                      model_version, status code, error
                                      code and non-sensitive ids.

  NFR-07                              **Abuse protection.** Rate limit on
                                      login (FR-02). Passwords stored
                                      hashed. Refresh tokens stored
                                      hashed.
  -----------------------------------------------------------------------

## 7. Error Handling

  ---------------------------------------------------------------------------
  Situation                                   Status Code
  --------------------- ---------------------------- ------------------------
  Invalid or                                     422 VALIDATION_ERROR
  out-of-range input                                 

  Missing or expired                             401 UNAUTHORIZED
  access token                                       

  Resource of another                            404 NOT_FOUND
  student or unknown id                              

  Duplicate email at                             409 EMAIL_EXISTS
  registration                                       

  Same idempotency key                           409 IDEMPOTENCY_CONFLICT
  with a different body                              

  Second assessment on                           429 DAILY_LIMIT_REACHED
  the same local date                                

  Too many failed                                429 TOO_MANY_ATTEMPTS
  logins                                             

  ML 422, invalid                                502 PREDICTION_FAILED
  label, contract                                    
  mismatch                                           

  ML timeout or                                  503 PREDICTION_UNAVAILABLE
  unreachable                                        

  Unexpected server                              500 INTERNAL_ERROR
  error                                              
  ---------------------------------------------------------------------------

The 502 message shown to the student is "Could not complete assessment
right now. Please try again." Alert or guidance failure after a
successful save never changes the status of an assessment response: the
result is returned with active_alert null and the server fallback
guidance text.

## 8. Acceptance Criteria

  -----------------------------------------------------------------------
  ID                                  Criterion
  ----------------------------------- -----------------------------------
  AC-01                               Registering without consent or the
                                      18+ confirmation is rejected; a
                                      valid registration returns tokens
                                      and the student lands in the app
                                      without logging in again.

  AC-02                               A student can log in, and the sixth
                                      rapid failed login is rate limited.

  AC-03                               An expired access token is
                                      refreshed silently; concurrent 401s
                                      cause one refresh call; logout
                                      makes the old refresh token
                                      unusable.

  AC-04                               Reusing a rotated refresh token
                                      after 5 seconds revokes the
                                      session.

  AC-05                               Password change enforces the policy
                                      and revokes refresh tokens.

  AC-06                               A valid assessment returns
                                      risk_level, model_version, guidance
                                      blocks, disclaimer and
                                      active_alert; out-of-range input
                                      returns 422 with field errors.

  AC-07                               A second assessment on the same
                                      local date returns 429; a failed
                                      assessment (502 or 503) does not
                                      block a retry the same day.

  AC-08                               Resending the same Idempotency-Key
                                      and body returns the original
                                      result; a different body returns
                                      409; replay never returns 429.

  AC-09                               ML timeout returns 503 within about
                                      5 s; Flutter keeps the ten answers
                                      for retry and restores them after
                                      re-login.

  AC-10                               Another student's assessment,
                                      check-in or alert id returns 404.

  AC-11                               Submitting a check-in twice on one
                                      day keeps one record with the
                                      latest values; a past or future
                                      date is not accepted.

  AC-12                               A student with no assessment can
                                      check in; the dashboard shows
                                      latest_level null and the
                                      first-assessment prompt.

  AC-13                               For a High student, a re_assessment
                                      alert appears 3 days after the last
                                      assessment; for Low or Medium,
                                      after 7 days; none appears for a
                                      new student.

  AC-14                               A daily_log alert appears when
                                      there is no check-in today and
                                      disappears (superseded) after the
                                      check-in is saved.

  AC-15                               unread_alert_count is never greater
                                      than 1; after a re_assessment alert
                                      is read, the same cycle does not
                                      create it again.

  AC-16                               Concurrent GET /dashboard and GET
                                      /alerts create one alert only.

  AC-17                               High-level guidance includes the
                                      support pointer and every result
                                      screen shows the disclaimer, even
                                      when the guidance row is missing.

  AC-18                               Delete-all removes assessments,
                                      check-ins, alerts and idempotency
                                      rows, keeps the daily attempt rows,
                                      and leaves latest_level null.

  AC-19                               After deleting today's assessment
                                      the student still cannot submit
                                      another one that day.

  AC-20                               GET /alerts returns at most 20
                                      alerts; history endpoints respect
                                      limit, offset, sort and date
                                      filters.

  AC-21                               The ML Service rejects requests
                                      without X-API-Key and is not
                                      reachable from the public network.

  AC-22                               Logs contain no assessment or
                                      check-in values.

  AC-23                               Contract tests fail if the Flutter,
                                      API or ML feature definitions
                                      differ.
  -----------------------------------------------------------------------

## 9. Decisions and Open Items

### 9.1 Closed pending items

Former pending items 1--5 and 7 are closed by the decisions in this
document (feature count 10, alert rules, check-in fields, dashboard
content, guidance structure, assessment frequency). Item 6
(probabilities and production model) is closed: no probabilities in
version 1, and the single validated model artifact identified by
model_version is the production model.

### 9.2 Open items

  ------------------------------------------------------------------------
                            \# Item                  Owner
  ---------------------------- --------------------- ---------------------
                             1 Confirm the unit of   Team
                               physical_activity     
                               (assumed days per     
                               week, range 0--7).    

                             2 Provide and verify    Team
                               the Egypt helpline    
                               and university        
                               counseling text in    
                               configuration before  
                               release.              

                             3 Limitation to state   Team
                               in the app: the model 
                               was trained on a      
                               large dataset with    
                               synthetic-looking     
                               distributions, so     
                               results are           
                               indicative only.      

                             4 Confirm the final     Team
                               consent text and      
                               policy_version value. 
  ------------------------------------------------------------------------

## 10. Traceability

  --------------------------------------------------------------------------
  SRS               Use case          Workflow / flow   Component
  ----------------- ----------------- ----------------- --------------------
  FR-01, BR-09      UC-01             Flow A            AuthService

  FR-02, FR-03      UC-02, UC-12,     Flow A            AuthService
                    UC-14                               

  FR-04             UC-03, UC-11      Workflow 4.5      ProfileService

  FR-05, FR-06,     UC-04, UC-15,     Flow B            AssessmentService,
  FR-07, BR-02,     UC-16                               MlClient
  BR-03                                                 

  FR-08, BR-08      UC-10             Flow B            GuidanceService

  FR-09, BR-04,     UC-05             Flow C            CheckInService
  BR-11                                                 

  FR-10, BR-05,     UC-17, UC-07,     Flow B, C, D      AlertService
  BR-06, BR-07      UC-08                               

  FR-11             UC-06             Flow D            DashboardService

  FR-12             UC-09             Workflow 4.6      HistoryService

  FR-13, BR-10      UC-13             Workflow 4.7      HistoryService

  FR-14, FR-15      All               All               API layer
  --------------------------------------------------------------------------
