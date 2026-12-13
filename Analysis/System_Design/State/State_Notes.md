# ReVive: State Notes

## 1. Student session

```mermaid
stateDiagram-v2
    [*] --> LoggedOut
    LoggedOut --> LoggedIn : register or login
    LoggedIn --> LoggedOut : logout or token expires (24 h)
```

## 2. Assessment

```mermaid
stateDiagram-v2
    [*] --> Form
    Form --> Submitting : submit
    Submitting --> Result : success
    Submitting --> Form : invalid data or ML error
    Submitting --> AlreadyDone : already assessed today
    Result --> [*]
    AlreadyDone --> [*]
```

A failed assessment is not saved, so the student can try again.

## 3. Daily check-in

```mermaid
stateDiagram-v2
    [*] --> NotCheckedIn
    NotCheckedIn --> CheckedIn : submit
    CheckedIn --> CheckedIn : update same day
    CheckedIn --> NotCheckedIn : new day
```

## 4. Alert

```mermaid
stateDiagram-v2
    [*] --> Unread
    Unread --> Read : student opens it
    Unread --> Resolved : required action done
    Read --> Resolved : required action done
    Resolved --> [*]
```

The required action is a check-in or an assessment, matching the alert type. Resolved alerts are not shown.
