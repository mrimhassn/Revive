# ReVive

## Component Responsibilities

### Module boundaries, ownership, data and control flow

**Version 2.0 -- rebuilt 9 December 2026 from the design audit decisions
(Q1--Q56)**

## 1. Architecture

Revive has three deployable parts. The Flutter app shows screens and
keeps the assessment draft. The Backend API owns all rules,
authentication, storage and alert logic and is the only component that
talks to the database and the ML Service. The ML Service (FastAPI) only
turns ten features into a risk level. There is no scheduler or admin
component.

  -----------------------------------------------------------------------
  Part                    Responsibility          Must not
  ----------------------- ----------------------- -----------------------
  Flutter app             UI, local range         Compute dates for the
                          validation from shared  server, decide alerts,
                          constants, secure draft call the ML Service
                          storage keyed by user   
                          id, token storage,      
                          single-flight refresh,  
                          10 s assessment         
                          timeout, fallback       
                          disclaimer and support  
                          text                    

  Backend API             Authentication,         Compute predictions
                          authorization (own data itself, log health
                          only, 404 otherwise),   values
                          validation, cooldown,   
                          idempotency,            
                          persistence, alert      
                          evaluation, guidance,   
                          aggregation, error      
                          mapping, X-Request-ID   

  ML Service              POST /predict (named    Be publicly reachable,
                          JSON in, risk_level and store data, know
                          model_version out),     students
                          clamping of sleep and   
                          study hours, GET        
                          /health, X-API-Key      
                          check, schema           
                          validation              

  Database                Persistent storage for  Hold business rules
                          the entities below      outside constraints
  -----------------------------------------------------------------------

## 2. Backend Services

Each service is the only owner of its tables and rules. Cross-service
calls are listed under "Calls".

  -------------------------------------------------------------------------------------------------------------------------------
  Service             SRS         Endpoints               Owns / writes              Responsibilities           Calls
  ------------------- ----------- ----------------------- -------------------------- -------------------------- -----------------
  AuthService         FR-01,      POST /auth/register,    Users (create),            Password hashing, consent  Nothing
                      FR-02,      /auth/login,            RefreshTokens              and 18+ check, token issue 
                      FR-03       /auth/refresh,                                     and rotation, reuse        
                                  /auth/logout                                       detection (5 s grace),     
                                                                                     per-device revoke, login   
                                                                                     rate limit, lazy cleanup   
                                                                                     of expired tokens          

  ProfileService      FR-04       GET/PUT /profile, PUT   Users (profile,            Profile validation (age    AuthService
                                  /profile/password       password_hash, timezone)   18+, gender values),       (revoke tokens)
                                                                                     password policy, revoke    
                                                                                     all refresh tokens on      
                                                                                     password change            

  AssessmentService   FR-05,      POST /assessments, GET  Assessments,               Validation, idempotency    MlClient,
                      FR-06       /assessments/latest     AssessmentDailyAttempts,   lookup, daily limit,       AlertService,
                                                          IdempotencyKeys            orchestration of the ML    GuidanceService
                                                                                     call, single transaction   
                                                                                     save, response assembly    

  MlClient            FR-07       Internal                None                       HTTP client to the ML      ML Service
                                                                                     Service: 5 s timeout,      
                                                                                     X-API-Key, X-Request-ID,   
                                                                                     maps 422, bad label and    
                                                                                     mismatch to 502 and        
                                                                                     timeout or outage to 503   

  GuidanceService     FR-08       GET /guidance/{level}   Guidance (read only,       Level blocks, disclaimer,  Nothing
                                                          seeded by migration)       High-level support pointer 
                                                                                     from configuration, server 
                                                                                     fallback text              

  CheckInService      FR-09       POST /checkins          CheckIns                   Validation, upsert by      AlertService
                                                                                     (student, local date),     
                                                                                     server local date          

  AlertService        FR-10       GET /alerts, PUT        Alerts (only writer)       Evaluation algorithm,      Reads Assessments
                                  /alerts/{id}/read                                  dedupe_key, status         and CheckIns
                                                                                     transitions, supersede     
                                                                                     rules, null-on-failure     
                                                                                     behaviour on reads         

  DashboardService    FR-11       GET /dashboard          None (read only)           Aggregates latest level,   AlertService,
                                                                                     last dates, unread count,  Assessments and
                                                                                     active alert               CheckIns reads

  HistoryService      FR-12,      GET                     Reads and deletes          Pagination, ordering, date Nothing
                      FR-13       /history/assessments,   Assessments, CheckIns,     filters, delete-all        
                                  GET /history/checkins,  Alerts, IdempotencyKeys    transaction (keeps         
                                  DELETE /history                                    AssessmentDailyAttempts)   
  -------------------------------------------------------------------------------------------------------------------------------

-   AssessmentService, CheckInService, DashboardService and the alerts
    controller are the only callers of AlertService. GET /dashboard and
    GET /alerts can create alert rows.
-   History controllers are read-only except DELETE /history. The API
    layer (middleware) handles authentication, X-Request-ID, error body
    mapping and request logging without payloads.
-   Controllers contain no business logic; they validate shape, call one
    service and return the DTO.

## 3. ML Service

  ------------------------------------------------------------------------------------------------------------------------------------------------------------
  Item                                Definition
  ----------------------------------- ------------------------------------------------------------------------------------------------------------------------
  POST /predict request               Named JSON object with the ten features exactly as in the feature table. Header X-API-Key and X-Request-ID.

  POST /predict response              `{ "risk_level": "Low" \| "Medium" \| "High", "model_version": "<string from the model artifact, read at startup>" }`.
                                      No probabilities.

  Preprocessing                       Clamps study_hours_per_day to 0--14 and sleep_hours to 3--10. Any scaler or encoder is inside the model artifact; raw
                                      values are sent.

  Validation                          Strict Pydantic schema from the feature table; a mismatch returns 422, which the API maps to 502.

  GET /health                         Used only by the container orchestrator; the API does not call it before /predict.

  Network                             Private network only, no public port; every request needs X-API-Key.
  ------------------------------------------------------------------------------------------------------------------------------------------------------------

## 4. Feature Contract Ownership

The ten features are: `stress_level`, `anxiety_score`,
`depression_score`, `exam_pressure`, `study_hours_per_day`,
`sleep_hours`, `social_support`, `financial_stress`,
`family_expectation`, `physical_activity`.

The ML Service schema is the source of truth (SRS 5.2). The API
validation and the Flutter constants must equal it; a contract test
compares the three. The database stores the ten inputs plus `risk_level`
and `model_version` on each Assessment row. Profile fields never enter
the contract.

## 5. Data and Control Flow

### 5.1 Assessment (control flow)

Flutter → API middleware (auth, request id) → AssessmentService →
idempotency check → daily limit check → validation → MlClient → ML
Service → AssessmentService (transaction: Assessments +
AssessmentDailyAttempts + IdempotencyKeys) → AlertService →
GuidanceService → response to Flutter.

### 5.2 Dashboard and alerts

Flutter → DashboardService (or alerts controller) → AlertService
(evaluate, write if needed) → reads of Assessments and CheckIns →
response. A failure in AlertService returns a null alert instead of an
error.

### 5.3 Check-in

Flutter → CheckInService (upsert) → AlertService (supersede today's
daily_log, evaluate) → response with active_alert.

### 5.4 Data ownership matrix

  --------------------------------------------------------------------------
  Data                       Written by              Read by
  -------------------------- ----------------------- -----------------------
  Users, RefreshTokens       AuthService,            AuthService,
                             ProfileService (profile ProfileService, all
                             fields)                 services for the
                                                     timezone

  Assessments,               AssessmentService;      AlertService,
  AssessmentDailyAttempts,   HistoryService deletes  DashboardService,
  IdempotencyKeys            (not attempts)          HistoryService,
                                                     GuidanceService via
                                                     level

  CheckIns                   CheckInService;         AlertService,
                             HistoryService deletes  DashboardService,
                                                     HistoryService

  Alerts                     AlertService only;      AlertService,
                             HistoryService deletes  DashboardService

  Guidance                   Migration seed only     GuidanceService
  --------------------------------------------------------------------------

## 6. Cross-Boundary Rules

  -----------------------------------------------------------------------
  Boundary                            Rule
  ----------------------------------- -----------------------------------
  Flutter ↔ API                       HTTPS, JWT bearer access token,
                                      standard error body,
                                      Idempotency-Key on POST
                                      /assessments, device timezone sent
                                      only at registration and profile
                                      edit, client dates ignored

  API ↔ ML Service                    Private network, X-API-Key,
                                      X-Request-ID, 5 s timeout, no
                                      retries, status mapping 422/invalid
                                      label/mismatch → 502 and
                                      timeout/unreachable → 503

  API ↔ Database                      Atomic transactions for assessment
                                      save, delete-all and token
                                      rotation; unique constraints on
                                      dedupe_key, (student, local_date)
                                      for attempts and check-ins,
                                      (student, key) for idempotency

  Authorization                       Student id comes only from the
                                      token; every query is filtered by
                                      it; cross-student access returns
                                      404

  Secrets and logs                    JWT secret, ML key and database URL
                                      from environment or secret manager;
                                      logs hold request_id,
                                      model_version, status and error
                                      code only
  -----------------------------------------------------------------------

## 7. Database Tables

  -----------------------------------------------------------------------
  Table                               Key columns and constraints
  ----------------------------------- -----------------------------------
  Users                               id, email unique, password_hash,
                                      name, age, gender, academic_year,
                                      timezone (default UTC),
                                      consent_accepted, consent_given_at,
                                      policy_version

  RefreshTokens                       id, student_id, token_hash,
                                      family_id, expires_at, revoked_at

  Assessments                         id, student_id, local_date, ten
                                      feature columns, risk_level,
                                      model_version, created_at

  AssessmentDailyAttempts             student_id + local_date unique,
                                      created_at (no health data)

  IdempotencyKeys                     student_id + idempotency_key
                                      unique, request_hash,
                                      response_body, status_code,
                                      expires_at

  CheckIns                            student_id + local_date unique,
                                      mood, sleep_hours, study_hours,
                                      stress_level, tasks_count, notes

  Alerts                              id, student_id, type, severity,
                                      message, source_record, status
                                      (unread/read/superseded),
                                      dedupe_key unique, created_at

  Guidance                            id, level, category, title, body,
                                      sort_order
  -----------------------------------------------------------------------
