# ReVive — Student Burnout Assessment & Wellness Platform

**ReVive** is a full-stack student burnout assessment, daily wellness tracking, and early-warning platform. It combines a **Flutter** mobile application, an **ASP.NET Core (.NET 10)** REST API backed by **SQL Server**, and an internal **Python / FastAPI** machine learning service.

> **Disclaimer:** ReVive is designed for student burnout awareness and educational support only. It is not a medical diagnostic tool.

---

## Architecture Overview

```mermaid
flowchart LR
    A["Flutter Mobile App<br/>Dart, Riverpod, GoRouter, Dio"] -->|"HTTPS / JWT"| B["ASP.NET Core Backend<br/>.NET 10, EF Core"]
    B -->|"EF Core / T-SQL"| C[("SQL Server<br/>ReViveDB")]
    B -->|"HTTP POST /predict"| D["ML Inference Service<br/>FastAPI, ANN Classifier"]
```

- **Flutter** communicates exclusively with the **ASP.NET Core** backend (never directly with the ML service).
- **ASP.NET Core** handles authentication (JWT), business rules (e.g., 7-day assessment cooldown, daily check-ins, alert evaluation, personalized guidance), and persistence in **SQL Server**.
- **FastAPI ML Service** loads the serialized `joblib` pipeline at startup and maps 10 numeric assessment features to burnout risk levels (`Low`, `Medium`, `High`).

---

## Repository Structure

```text
Revive/
├── Analysis/                  # SRS, API design, Data Dictionary, ERD, Use Case, State & Workflow diagrams
├── Backend/                   # ASP.NET Core (.NET 10) Web API, EF Core migrations, tests & docs
├── Flutter/                   # Cross-platform mobile app (Android, iOS, Web)
├── ML/                        # FastAPI inference service, trained LightGBM artifact & EDA/modeling notebooks
├── ReVive Proposal.pdf        # Project proposal document
├── ReVive presentation.pdf    # Project presentation slides
└── Revive.slnx                # Visual Studio / .NET solution file
```

---

## Stage 1: UI / UX Design

The product interface, user flows, and component system were designed in **Figma** prior to implementation.

- **Figma Design File:** [ReVive Figma Workspace](https://www.figma.com/design/RS5IDqjLDml7EXoPh4GYxe/ReVive?node-id=0-1&t=M53lTtoHlrtLRyeH-1)

**Core User Flows Designed:**
- Onboarding, Registration, Login, and Profile Setup
- Weekly Burnout Assessment (10-question input) & Risk Result View
- Daily Wellness Check-in (sleep, study hours, stress, tasks)
- Dashboard Overview, Progress History, Alerts, and Actionable Guidance

---

## Stage 2: EDA & Modeling (`ML/`)

The machine learning research, exploratory analysis, and inference service live under [`ML/`](ML/).

### 1. Exploratory Data Analysis ([`ML/notebooks/eda.ipynb`](ML/notebooks/eda.ipynb))
- **Dataset:** `1,000,000` student records across `20` columns with **`0` missing values** and **`0` duplicate rows**.
- **Target & Class Imbalance:** `risk_level` is heavily imbalanced across the `200,000`-sample test set (`Low`: `153,329` / `76.7%`, `Medium`: `43,655` / `21.8%`, `High`: `3,016` / `1.5%`), which motivated stratified splitting and class-balanced training.
- **Leakage Prevention:** Outcome-related columns (`burnout_score`, `mental_health_index`, `dropout_risk`) were excluded from input features so the model only uses the **10 self-reported assessment features**:
  `stress_level`, `anxiety_score`, `depression_score`, `exam_pressure`, `study_hours_per_day`, `sleep_hours`, `social_support`, `financial_stress`, `family_expectation`, and `physical_activity`.
- **Key Drivers:** `stress_level`, `anxiety_score`, `depression_score`, and `exam_pressure` show the strongest positive correlation with burnout, while `sleep_hours` and `social_support` show clear negative correlation.

| Class & Demographic Distributions | Full Feature Correlation Heatmap |
|---|---|
| ![Class and Demographic Distribution](ML/notebooks/eda_class_distribution.png) | ![Correlation Heatmap](ML/notebooks/eda_correlation_heatmap.png) |

#### Feature Correlation with `burnout_score`
![Correlation with burnout_score](ML/notebooks/burnout_correlation.png)

### 2. Modeling & Classification vs. Regression ([`ML/notebooks/modeling.ipynb`](ML/notebooks/modeling.ipynb))
- **Pre-processing & Split:**
  - Applied `StandardScaler` inside scikit-learn `Pipeline` for linear, distance-based (KNN), and neural (ANN) models.
  - **80% / 20% Stratified Split:** `800,000` training rows / `200,000` test rows (`test_size=0.2`, `stratify=y_class`, `random_state=42`).
- **Two Approaches Compared:**
  1. **Direct Classification (`risk_level`):** Trained Logistic Regression, KNN, LightGBM, ANN (MLP), and XGBoost.
  2. **Thresholded Regression (`burnout_score` → risk tier):** Trained Linear Regression (`R² = 0.7240`, `MAE = 0.6640`) and KNN Regressor (`R² = 0.7117`, `MAE = 0.6799`).
- **Benchmark Results (Test Set — `200,000` samples):**

| Approach | Model Family | Accuracy | Macro F1 | High-Risk Recall |
|---|---|---:|---:|---:|
| Classification | Logistic / Linear | `0.8060` | `0.6326` | `0.8481` |
| Classification | KNN | `0.8562` | `0.6246` | `0.1983` |
| Classification | LightGBM | `0.8038` | `0.6387` | `0.8233` |
| **Classification** | **ANN (Selected)** | **`0.7927`** | **`0.6138`** | **`0.8760`** |
| Classification | XGBoost | `0.8025` | `0.6361` | `0.8259` |
| Regression | Logistic / Linear | `0.8655` | `0.5965` | `0.1078` |
| Regression | KNN | `0.8594` | `0.6221` | `0.1807` |

- **Why Classification Won:** Because `High` risk represents only `1.5%` of students, regression models achieved higher overall accuracy (`~86–87%`) by favoring the majority `Low` class while missing most `High`-risk cases (`10.8%–18.1%` recall). Direct classification with class balancing raised High-risk recall to **`82.3%–87.6%`**.
- **Why We Selected ANN (MLP Classifier):** In a burnout early-warning system, missing a genuinely `High`-risk student (false negative) is far riskier than a false alarm. While LightGBM (`0.6387`) and XGBoost (`0.6361`) scored slightly higher on Macro F1, **ANN achieved the highest High-Risk Recall (`87.6%` / `0.8760`)** across all evaluated models while maintaining `79.27%` overall accuracy—making it the safest choice for identifying at-risk students.
- **Hyperparameter Tuning:** Tuned top classifiers with `GridSearchCV` (Logistic Regression, best CV Macro F1 `0.633`) and `RandomizedSearchCV` (`n_iter=8`, LightGBM best CV Macro F1 `0.6813`, XGBoost) using 3-fold `StratifiedKFold` (`random_state=42`).

#### Macro F1 & High-Risk Recall Comparison
![Model Comparison](ML/notebooks/model_comparison.png)

#### Confusion Matrices Across All Evaluated Models
![Confusion Matrices](ML/notebooks/confusion_matrices.png)

### 3. Selected Model & FastAPI Inference Service
- **Selected Production Model:** **ANN (MLP Classifier)** — chosen for achieving the highest **High-risk recall (`87.6%`)** with `79.27%` accuracy and `0.6138` Macro F1, minimizing missed high-risk burnout cases.
- **Service Contract:** Built with **FastAPI**, **Uvicorn**, and **Pydantic** (`extra="forbid"`, `allow_inf_nan=False`, strict range validation):
  - `GET /health` — Model readiness & metadata check
  - `POST /predict` — Returns `risk_level` (`Low` / `Medium` / `High`), class probabilities, and `model_version`

---

## Stage 3: System Analysis & Backend (`Analysis/` & `Backend/`)

### System & Database Analysis
Full software requirements, API specifications, and UML/database diagrams are documented in [`Analysis/`](Analysis/).

#### Entity Relationship Diagram (ERD)
![ReVive ERD](Analysis/Database_Design/ERD.png)

#### System Use Case & State Diagrams
| Use Case Diagram | State Diagram |
|---|---|
| ![Use Case Diagram](Analysis/System_Design/Use_Case/Use_Case.png) | ![State Diagram](Analysis/System_Design/State/State.png) |

#### Core Workflows
| Flow A: Authentication | Flow B: Assessment & Prediction |
|---|---|
| ![Flow A Authentication](Analysis/System_Design/Workflow/Flow%20A_%20Authenticationo.png) | ![Flow B Assessment](Analysis/System_Design/Workflow/Flow%20B_%20Assessment%20and%20prediction.png) |

| Flow C: Daily Monitoring | Flow D: Progress |
|---|---|
| ![Flow C Daily Monitoring](Analysis/System_Design/Workflow/Flow%20C_%20Daily%20monitoring.png) | ![Flow D Progress](Analysis/System_Design/Workflow/Flow%20D_%20Progress.png) |

> Additional specifications: [`Analysis/SRS.md`](Analysis/SRS.md), [`Analysis/API_Design.md`](Analysis/API_Design.md), [`Analysis/Database_Design/Data_Dictionary.md`](Analysis/Database_Design/Data_Dictionary.md), and [`Analysis/System_Design/Component_Responsibilities.md`](Analysis/System_Design/Component_Responsibilities.md).

### ASP.NET Core Backend (`Backend/`)
- **Framework:** ASP.NET Core (`.NET 10`), C#, Entity Framework Core, Microsoft SQL Server
- **Authentication & Security:** JWT Bearer authentication (`Jwt:SigningKey`), per-user data isolation, strict JSON validation (`JsonUnmappedMemberHandling.Disallow`)
- **API Controllers ([`Backend/Controllers/`](Backend/Controllers/)):**
  - `AuthController` — Register, login, token handling
  - `ProfileController` — User profile & timezone settings
  - `AssessmentsController` — 10-feature burnout assessment submission (with 7-day cooldown enforcement & transactional `UPDLOCK, HOLDLOCK` guard)
  - `DailyLogsController` — Daily sleep, study, stress, and task check-ins
  - `DashboardController` — Aggregated status, active alerts, and recent trends
  - `GuidanceController` — Risk-tailored wellness guidance
  - `AlertsController` — Burnout alert evaluation & read state

---

## Stage 4: Mobile Application (`Flutter/`)

The cross-platform mobile client is built with **Flutter** and **Dart** using a feature-first architecture under [`Flutter/lib/`](Flutter/lib/).

- **State Management:** `flutter_riverpod`
- **Navigation:** `go_router`
- **Networking & Storage:** `dio`, `flutter_secure_storage` (JWT tokens), `shared_preferences`, `flutter_timezone`
- **Feature Modules ([`Flutter/lib/features/`](Flutter/lib/features/)):**
  - `onboarding` & `auth`
  - `dashboard`
  - `assessment`
  - `check_in`
  - `progress`
  - `guidance`
  - `alerts`
  - `profile`

---

## How to Run the Project

### Prerequisites
- **Python 3.10+**
- **.NET 10 SDK** & **SQL Server** (or SQL Server LocalDB)
- **Flutter SDK** (Dart `^3.12.2`)

### 1. Start the ML Inference Service
```bash
cd ML
python3 -m venv .venv
source .venv/bin/activate        # On Windows: .venv\Scripts\activate
pip install --upgrade pip
pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```
Verify it is running at `http://127.0.0.1:8000/health` (or run via Docker using `ML/Dockerfile`).

### 2. Start the ASP.NET Core Backend
```bash
cd Backend
dotnet restore
dotnet user-secrets set "Jwt:SigningKey" "<your-32-plus-character-secret-key>"
dotnet ef database update
dotnet run --launch-profile http
```
- Swagger UI is available in Development mode.
- The backend expects the ML service at `http://127.0.0.1:8000` (configured in `Backend/appsettings.json` under `Ml:BaseUrl`).

### 3. Run the Flutter App
```bash
cd Flutter
flutter pub get
flutter run
```

---

## Documentation & Testing

- **ML API Contract:** [`ML/docs/API.md`](ML/docs/API.md) & [`ML/README.md`](ML/README.md)
- **Backend Handoff & Integration:** [`Backend/Documentation/BACKEND_HANDOFF.md`](Backend/Documentation/BACKEND_HANDOFF.md) & [`Backend/Documentation/Flutter-API-Integration.md`](Backend/Documentation/Flutter-API-Integration.md)
- **API Testing Report:** [`Backend/API-Testing-Report.md`](Backend/API-Testing-Report.md)
