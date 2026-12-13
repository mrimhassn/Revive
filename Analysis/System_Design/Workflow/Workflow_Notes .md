# **ReVive: Flow Notes**  
Updated to match Implementation Reference v1.3.  
## **Overview**  
flowchart LR  
    S\[Student\] --> F\[Flutter app\] --> A\[ASP.NET Core API\]  
    A --> M\[FastAPI ML service\]  
    A --> D\[(SQL Server)\]  
Only the API talks to the ML service and the database.  
## **Flow A: Authentication**  
1. The student registers or logs in from Flutter.  
2. The API checks the data against the database.  
3. The API returns a JWT, valid for 24 hours.  
4. Flutter sends the JWT with all later requests.  
Errors: 400 invalid data, 401 wrong credentials, 409 email already exists.  
## **Flow B: Assessment and prediction**  
5. The student submits the 10 features.  
6. The API checks the JWT, the data and the one-per-day limit.  
7. The API sends the 10 features to the ML service.  
8. The ML service returns Low, Medium or High.  
9. The API checks the limit again and saves the assessment.  
10. The API resolves re_assessment alerts.  
11. The API returns the risk level and guidance.  
12. Flutter shows the result with a screening-only notice.  
Errors: 400 invalid data, 409 already assessed today, 503 ML unavailable, 502 invalid ML response. Nothing is saved on any error.  
## **Flow C: Daily check-in**  
13. The student submits a check-in.  
14. The API validates it.  
15. The API creates today's record (201) or updates it (200).  
16. The API resolves daily_log alerts.  
## **Flow D: Alerts**  
17. Flutter requests the dashboard or the alerts list.  
18. The API checks the two rules:  
  - daily_log: 24 hours since the last check-in or registration.  
  - re_assessment: 72 hours after a High result, 168 hours after Low or Medium.  
19. The API creates an alert if one is due, at most one new alert per type every 24 hours.  
20. The student opens an alert, and the API marks it as read.  
## **Flow E: Progress**  
21. Flutter requests past assessments and check-ins.  
22. The API returns only this student's records, newest first.  
23. Flutter shows a list or chart.  
   
