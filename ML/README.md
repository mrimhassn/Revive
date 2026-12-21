# ReVive ML Service

Internal FastAPI service for the ReVive burnout classifier. It loads the trained
`joblib` pipeline once at startup and exposes a small HTTP contract used by the
ASP.NET Core backend.

> This service is internal. Flutter clients call the ASP.NET API, never this
> service directly.

## Contents

```text
ML/
├── app/
│   ├── artifacts.py        # load, validate, and run the model
│   ├── config.py           # environment and path configuration
│   ├── main.py             # FastAPI application and endpoints
│   └── schemas.py          # Pydantic request/response models
├── models/
│   ├── burnout_classifier.joblib
│   └── model_metadata.json # model version, feature order, class mapping
├── schemas/
│   ├── predict_request.schema.json
│   ├── predict_response.schema.json
│   └── error_response.schema.json
├── docs/
│   └── API.md              # human-readable API contract
├── requirements.txt
└── README.md
```

## Model

| Item | Value |
|---|---|
| Artifact | `models/burnout_classifier.joblib` |
| Model family | ANN (`MLPClassifier` with `StandardScaler` inside a scikit-learn pipeline) |
| Model version | `2.0.0` (from `models/model_metadata.json`) |
| Classes | `0 = Low`, `1 = Medium`, `2 = High` |
| Features | 10 numeric features, in the exact order below |

The service validates the feature order against `PredictRequest` at startup and
fails fast if the model artifact, metadata, class mapping, or feature order is
inconsistent. The response `model_version` is read from the metadata on every
request, so retraining with a new metadata version immediately changes the
returned value.

### Input features

All fields are required finite JSON numbers (`double` in the ASP.NET client).
Integers are accepted and converted to `float`. Extra properties are rejected
with `422`.

| # | Field | Type | Range | Meaning |
|---:|---|---|---:|---|
| 1 | `stress_level` | number | 0-10 | Self-reported stress level |
| 2 | `anxiety_score` | number | 0-10 | Self-reported anxiety score |
| 3 | `depression_score` | number | 0-10 | Self-reported depression score |
| 4 | `exam_pressure` | number | 0-10 | Self-reported exam pressure |
| 5 | `study_hours_per_day` | number | 0-24 | Average study hours per day |
| 6 | `sleep_hours` | number | 0-24 | Average sleep hours per day |
| 7 | `social_support` | number | 0-10 | Self-reported social support |
| 8 | `financial_stress` | number | 0-10 | Self-reported financial stress |
| 9 | `family_expectation` | number | 0-10 | Family expectation pressure |
| 10 | `physical_activity` | number | 0-10 | 0-10 activity score |

These ranges are API guardrails. The ASP.NET backend validates its own configured
limits before calling this service. Note that the v1.0.0 training data is
narrower for the hour fields (`sleep_hours` roughly `3–10`,
`study_hours_per_day` roughly `0–14`), so predictions outside that range are
less reliable. In addition, the model's split thresholds for `physical_activity`
only span about `0–7`, so this is a known limitation to check against the
training data.

## Expected base URL

When running locally, the service listens on:

```text
http://127.0.0.1:8000
```

The ASP.NET Core backend should use:

```json
{
  "Ml": {
    "BaseUrl": "http://127.0.0.1:8000",
    "TimeoutSeconds": 10
  }
}
```

`MlClient` joins `BaseUrl` with `predict` and `health`, so the effective
endpoints are:

- `POST http://127.0.0.1:8000/predict`
- `GET  http://127.0.0.1:8000/health`

## Setup and run locally

Requires Python 3.10+ (the tested environment is Python 3.10 and 3.11).

```bash
cd ML

python3 -m venv .venv
source .venv/bin/activate

python -m pip install --upgrade pip
python -m pip install -r requirements.txt

python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Alternative entry point:

```bash
cd ML
python -m app.main
```

Both commands load the model once and serve on `http://127.0.0.1:8000`.

Swagger UI is available at `http://127.0.0.1:8000/docs` and the OpenAPI
document at `http://127.0.0.1:8000/openapi.json`.

### Health check

```bash
curl -sS http://127.0.0.1:8000/health
```

```json
{
  "status": "ok",
  "service": "revive-ml-service",
  "version": "1.0.0",
  "model": {
    "loaded": true,
    "family": "LightGBM",
    "version": "1.0.0",
    "feature_count": 10,
    "classes": ["Low", "Medium", "High"]
  }
}
```

### Predict

```bash
curl -sS -X POST http://127.0.0.1:8000/predict \
  -H "Content-Type: application/json" \
  -d '{
    "stress_level": 5.5,
    "anxiety_score": 5.0,
    "depression_score": 4.0,
    "exam_pressure": 6.0,
    "study_hours_per_day": 6.0,
    "sleep_hours": 6.0,
    "social_support": 4.0,
    "financial_stress": 5.0,
    "family_expectation": 6.0,
    "physical_activity": 2.0
  }'
```

```json
{
  "risk_level": "Medium",
  "model_version": "1.0.0"
}
```

## ASP.NET Core compatibility

The active `MlClient` in this repository uses:

- `PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower`
- request DTO `MlPredictRequest` with ten `double` properties
- response DTO `MlPredictResponse` with `risk_level` and `model_version`

This service matches that contract exactly:

- Request property names are the ten `snake_case` names in the table above.
- Every feature is a floating-point JSON number.
- `risk_level` is one of `Low`, `Medium`, `High`.
- `model_version` is a non-empty string (kept under 50 characters, matching the
  backend's stored column limit).
- Successful responses contain only these two required fields. The backend
  ignores unknown fields, but no extra fields are needed.

A payload with an unknown property, a missing field, a non-numeric value, or an
out-of-range value returns `422`, so the backend maps it to
`502 ml_service_error` rather than storing an invalid assessment.

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `HOST` | `0.0.0.0` | Bind address when using `python -m app.main` |
| `PORT` | `8000` | Listen port when using `python -m app.main` |
| `LOG_LEVEL` | `INFO` | `CRITICAL`, `ERROR`, `WARNING`, `INFO`, or `DEBUG` |
| `MODEL_DIR` | `ML/models` | Directory containing the model and metadata |
| `MODEL_PATH` | `<MODEL_DIR>/burnout_classifier.joblib` | Explicit model path override |
| `METADATA_PATH` | `<MODEL_DIR>/model_metadata.json` | Explicit metadata path override |

Relative `MODEL_DIR`, `MODEL_PATH`, and `METADATA_PATH` values resolve against
the `ML/` directory, not the current working directory.

## Updating the model version

1. Replace `models/burnout_classifier.joblib` with the retrained artifact.
2. Update `model_version`, `metrics`, and other fields in
   `models/model_metadata.json`.
3. Keep `feature_names` in the same order as `PredictRequest` in
   `app/schemas.py`.
4. Restart the service. Startup fails if the metadata and model disagree.

Because `/predict` returns `model_version` on every call, the backend stores the
version with each assessment, keeping historical predictions traceable.

## Docker

The build context is the `ML/` directory:

```bash
cd ML
docker build -t revive-ml-service .
docker run --rm -p 8000:8000 revive-ml-service
```

The image installs `libgomp1` (required by LightGBM), runs as a non-root user,
and includes a `/health` health check.

## API documentation

- Human-readable contract: [`docs/API.md`](docs/API.md)
- JSON Schema: [`schemas/`](schemas/)
- Live OpenAPI: `http://127.0.0.1:8000/openapi.json`
- Live Swagger UI: `http://127.0.0.1:8000/docs`
