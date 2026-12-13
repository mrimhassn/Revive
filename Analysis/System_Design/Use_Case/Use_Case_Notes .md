\[ReVive_Use_Case_Notes.md\](https://github.com/user-attachments/files/36271621/ReVive_Use_Case_Notes.md)  
\# ReVive: Use Case Notes  
   
Based on SRS v1.1, updated to match Implementation Reference v1.3.  
ReVive is a burnout screening and support tool, not a medical diagnosis system.  
   
\## 1. Actors  
   
| Actor | Type | Description |  
| --- | --- | --- |  
| Student | Primary | Registers, takes assessments, checks in daily, views guidance and alerts |  
| ML Service | Secondary (external system) | Receives the 10 model features and returns the risk level |  
   
The backend is part of the system, so it is not drawn as an actor.  
   
\## 2. Use case summary  
   
| ID | Use case | Actor | SRS ref |  
| --- | --- | --- | --- |  
| UC-01 | Register account | Student | FR-01 |  
| UC-02 | Log in | Student | FR-02 |  
| UC-03 | View / edit profile | Student | FR-03 |  
| UC-04 | Submit burnout assessment | Student, ML Service | FR-04, FR-05 |  
| UC-05 | View prediction result | Student | FR-06 |  
| UC-06 | View personalized guidance | Student | FR-07 |  
| UC-07 | Submit daily check-in | Student | FR-08 |  
| UC-08 | View progress and history | Student | FR-09, FR-06 |  
| UC-09 | View alerts / mark as read | Student | FR-10 |  
| UC-10 | View home dashboard | Student | FR-11 |  
| UC-11 | Generate alerts (automatic) | System | FR-10, BR-06 |  
   
\## 3. Relationships  
   
\- UC-04 \*\*includes\*\* "Validate assessment data", "Call ML service" and "Store prediction".  
\- UC-05 and UC-06 \*\*extend\*\* UC-04, since they need a prediction.  
\- UC-09 and UC-10 \*\*include\*\* UC-11.  
\- UC-03 to UC-10 \*\*require\*\* a logged-in student (UC-02).  
   
\## 4. Detailed use cases  
   
\### UC-01: Register account  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student has no account.  
\- \*\*Main flow:\*\*  
  1. The student enters full name, email, password, age, gender and academic year.  
  2. The app sends the data and the device time zone to \`POST /api/auth/register\`.  
  3. The backend validates the data and checks that the email is unique.  
  4. The backend hashes the password and creates the user.  
  5. The backend returns 201 with a JWT.  
\- \*\*Alternative flows:\*\* Invalid data (400). Email already exists (409).  
\- \*\*Postcondition:\*\* The account exists and the student is logged in.  
   
\### UC-02: Log in  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is registered.  
\- \*\*Main flow:\*\*  
  1. The student enters email and password.  
  2. The app calls \`POST /api/auth/login\`.  
  3. The backend verifies the credentials against the stored hash.  
  4. The backend issues a JWT valid for 24 hours.  
  5. The app stores the token and sends it on later requests.  
\- \*\*Alternative flows:\*\* Invalid data (400). Wrong email or password (401).  
\- \*\*Postcondition:\*\* The student is authenticated.  
   
\### UC-03: View / edit profile  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is logged in.  
\- \*\*Main flow:\*\*  
  1. The app calls \`GET /api/profile\` and shows the profile.  
  2. The student edits full name, age, gender or academic year.  
  3. The app sends the changes with the time zone to \`PUT /api/profile\`.  
  4. The backend validates, saves and returns the updated profile.  
\- \*\*Alternative flows:\*\* Invalid data (400). Email and password cannot be changed.  
\- \*\*Postcondition:\*\* The profile is up to date.  
   
\### UC-04: Submit burnout assessment  
   
\- \*\*Actors:\*\* Student, ML Service  
\- \*\*Precondition:\*\* The student is logged in and has no assessment today.  
\- \*\*Main flow:\*\*  
  1. The student fills in the 10 features: \`stress_level\`, \`anxiety_score\`, \`depression_score\`, \`exam_pressure\`, \`study_hours_per_day\`, \`sleep_hours\`, \`social_support\`, \`financial_stress\`, \`family_expectation\`, \`physical_activity\`.  
  2. The app calls \`POST /api/assessments\`.  
  3. The backend validates the data and checks the daily limit.  
  4. The backend sends the 10 features to the ML service (\`POST /predict\`). No profile data is sent.  
  5. The ML service returns Low, Medium or High.  
  6. The backend checks the daily limit again, saves the assessment and resolves \`re_assessment\` alerts.  
  7. The backend returns the result and guidance.  
\- \*\*Alternative flows:\*\*  
  - Invalid data (400). Nothing is saved.  
  - Already assessed today (409).  
  - ML service down or timed out (503). Nothing is saved.  
  - ML response invalid (502). The error is logged and nothing is saved.  
\- \*\*Postcondition:\*\* The assessment and its prediction are saved.  
   
\### UC-05: View prediction result  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is logged in.  
\- \*\*Main flow:\*\*  
  1. The app calls \`GET /api/assessments/latest\`.  
  2. The backend returns the latest risk level and its guidance.  
  3. The app shows the result with a screening-only notice.  
\- \*\*Alternative flow:\*\* No assessment yet (404). The app asks the student to take one.  
\- \*\*Postcondition:\*\* No data changes.  
   
\### UC-06: View personalized guidance  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is logged in.  
\- \*\*Main flow:\*\*  
  1. The app calls \`GET /api/guidance\`.  
  2. The backend selects guidance for the latest risk level.  
  3. The app shows the guidance in order.  
\- \*\*Alternative flow:\*\* No assessment yet (404).  
\- \*\*Postcondition:\*\* No data changes.  
   
\### UC-07: Submit daily check-in  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is logged in.  
\- \*\*Main flow:\*\*  
  1. The student enters mood (1-5), sleep hours, study hours, stress level (0-10), tasks count and optional notes.  
  2. The app calls \`POST /api/logs\`.  
  3. The backend validates and saves the check-in for today.  
  4. The backend resolves \`daily_log\` alerts.  
  5. The backend returns 201.  
\- \*\*Alternative flows:\*\* Invalid data (400). A check-in already exists today, so it is updated (200).  
\- \*\*Postcondition:\*\* One check-in exists for today.  
   
\### UC-08: View progress and history  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is logged in.  
\- \*\*Main flow:\*\*  
  1. The app calls \`GET /api/assessments\` and \`GET /api/logs\`.  
  2. The backend returns only this student's records, newest first.  
  3. The app shows a list or chart.  
\- \*\*Alternative flow:\*\* Invalid page or date filter (400).  
\- \*\*Postcondition:\*\* No data changes.  
   
\### UC-09: View alerts / mark as read  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is logged in.  
\- \*\*Main flow:\*\*  
  1. The app calls \`GET /api/alerts\`.  
  2. The backend runs UC-11 and returns unresolved alerts.  
  3. The student opens an alert.  
  4. The app calls \`PUT /api/alerts/{id}/read\`.  
\- \*\*Alternative flow:\*\* The alert is resolved or belongs to another student (404).  
\- \*\*Postcondition:\*\* The opened alert is marked as read.  
   
\### UC-10: View home dashboard  
   
\- \*\*Actor:\*\* Student  
\- \*\*Precondition:\*\* The student is logged in.  
\- \*\*Main flow:\*\*  
  1. The app calls \`GET /api/dashboard\`.  
  2. The backend runs UC-11.  
  3. The backend returns the name, latest assessment, unread alert count and today's status.  
  4. The app shows the home screen.  
\- \*\*Alternative flow:\*\* A new student has no latest assessment.  
\- \*\*Postcondition:\*\* Any due alerts are created.  
   
\### UC-11: Generate alerts (automatic)  
   
\- \*\*Trigger:\*\* The alerts list or dashboard is requested. There are no background jobs.  
\- \*\*Rules:\*\*  
   
| Alert type | Condition |  
| --- | --- |  
| \`daily_log\` | 24 hours since the last check-in, or since registration |  
| \`re_assessment\` | 72 hours after a High result, 168 hours after Low or Medium |  
   
\- \*\*Flow:\*\*  
  1. The backend checks both rules.  
  2. It creates an alert if a rule is met and no unresolved alert of that type was created in the last 24 hours.  
\- \*\*Postcondition:\*\* At most one new alert per type per evaluation.  
