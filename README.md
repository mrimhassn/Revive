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
├── ML/                        # FastAPI inference service, trained ANN(MLP) artifact & EDA/modeling notebooks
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

| Screen 1 | Screen 2 |
|---|---|
| ![ReVive UI Screen 1](docs/ui/ui_1.png) | ![ReVive UI Screen 2](docs/ui/ui_2.png) |

---

## Stage 2: EDA & Modeling (`ML/`)

The machine learning research, exploratory analysis, and inference service live under [`ML/`](ML/).

### Dataset
- **Source:** [Student Mental Health and Burnout Dataset (Kaggle)](https://www.kaggle.com/datasets/sharmajicoder/student-mental-health-and-burnout)
- **Overview:** A privacy-safe, synthetic CSV dataset of **`1,000,000` student records** and **`20` features** (`0` missing values, `0` duplicates) modeling realistic relationships between academic pressure, lifestyle habits, environmental stressors, and psychological well-being (`burnout_score`, `risk_level`: `Low` / `Medium` / `High`).

### 1. Exploratory Data Analysis ([`ML/notebooks/eda.ipynb`](ML/notebooks/eda.ipynb))
- **Target & Class Imbalance:** `risk_level` is heavily imbalanced across the `200,000`-sample test set (`Low`: `153,329` / `76.7%`, `Medium`: `43,655` / `21.8%`, `High`: `3,016` / `1.5%`), which motivated stratified splitting and class-balanced training.
- **Leakage Prevention:** Outcome-related columns (`burnout_score`, `mental_health_index`, `dropout_risk`) were excluded from input features so the model only uses the **10 self-reported assessment features**:
  `stress_level`, `anxiety_score`, `depression_score`, `exam_pressure`, `study_hours_per_day`, `sleep_hours`, `social_support`, `financial_stress`, `family_expectation`, and `physical_activity`.
- **Key Drivers:** `stress_level`, `anxiety_score`, `depression_score`, and `exam_pressure` show the strongest positive correlation with burnout, while `sleep_hours` and `social_support` show clear negative correlation.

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

#### Use Case Diagram
Illustrates the primary interactions between the Student actor and the ReVive system across authentication, profile management, burnout assessments, daily check-ins, alerts, progress history, and wellness guidance.

![Use Case Diagram](Analysis/System_Design/Use_Case/Use_Case.png)

#### State Diagram
Models the lifecycle and state transitions of core system entities—such as assessment cooldowns, risk evaluation states, and alert read/active statuses—from creation to resolution.

![State Diagram](Analysis/System_Design/State/State.png)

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

> **Startup Order:** Start the **ML Service** first, then the **ASP.NET Core Backend**, and finally the **Flutter App**.

### Prerequisites
- **Git**
- **Python 3.10+** (and optionally **Conda** for running the Jupyter notebooks)
- **.NET 10 SDK** & **SQL Server** (SQL Server LocalDB on Windows, or SQL Server / Docker on Linux)
- **Flutter SDK** (Dart `^3.12.2`) + Android Studio / Xcode / Chrome

---

### 1. Start the ML Inference Service (`ML/`)

#### Linux / macOS (Bash)
```bash
cd ML
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

#### Windows (PowerShell)
```powershell
cd ML
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

#### Optional: Run ML Service with Docker
```bash
cd ML
docker build -t revive-ml .
docker run -d -p 8000:8000 --name revive-ml revive-ml
```

- Verify health check: `http://127.0.0.1:8000/health`
- **To run the EDA & Modeling notebooks (`ML/notebooks/`):**
  ```bash
  conda activate ml
  jupyter notebook ML/notebooks/
  ```

---

### 2. Start the ASP.NET Core Backend (`Backend/`)

> Make sure SQL Server is running and `ConnectionStrings:DefaultConnection` in `Backend/appsettings.json` matches your environment (defaults to SQL Server LocalDB on Windows; on Linux, update it to your SQL Server instance).

#### Linux / macOS (Bash)
```bash
cd Backend
dotnet restore
dotnet tool install --global dotnet-ef   # skip if already installed
dotnet user-secrets set "Jwt:SigningKey" "<your-32-plus-character-secret-key>"
dotnet ef database update
dotnet run --launch-profile http
```

#### Windows (PowerShell)
```powershell
cd Backend
dotnet restore
dotnet tool install --global dotnet-ef   # skip if already installed
dotnet user-secrets set "Jwt:SigningKey" "<your-32-plus-character-secret-key>"
dotnet ef database update
dotnet run --launch-profile http
```

- Swagger UI is available in Development mode (check the terminal output for the exact port).
- The backend expects the ML service at `http://127.0.0.1:8000` (configured in `Backend/appsettings.json` under `Ml:BaseUrl`).

---

### 3. Run the Flutter App (`Flutter/`)

#### Linux / macOS (Bash)
```bash
cd Flutter
flutter pub get
flutter devices          # list available emulators / devices
flutter run
```

#### Windows (PowerShell)
```powershell
cd Flutter
flutter pub get
flutter devices          # list available emulators / devices
flutter run
```

---

## Documentation & Testing

- **ML API Contract:** [`ML/docs/API.md`](ML/docs/API.md) & [`ML/README.md`](ML/README.md)
- **Backend Handoff & Integration:** [`Backend/Documentation/BACKEND_HANDOFF.md`](Backend/Documentation/BACKEND_HANDOFF.md) & [`Backend/Documentation/Flutter-API-Integration.md`](Backend/Documentation/Flutter-API-Integration.md)
- **API Testing Report:** [`Backend/API-Testing-Report.md`](Backend/API-Testing-Report.md)
