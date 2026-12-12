# ReVive ML Service — API Contract

Base URL (local): `http://127.0.0.1:8000`

All requests and responses are JSON (`Content-Type: application/json`). The
service has no authentication and is intended for the internal backend network
only.

## `POST /predict`

Returns the predicted burnout risk level and the model version that produced it.

### Request body

Exactly ten required properties. Property names are case-sensitive
`snake_case`; unknown properties, missing properties, `NaN`, `Infinity`, and
out-of-range values are rejected with `422`.

| Property | Type | Required | Range |
|---|---|---:|---:|
| `stress_level` | number | yes | 0-10 |
| `anxiety_score` | number | yes | 0-10 |
| `depression_score` | number | yes | 0-10 |
| `exam_pressure` | number | yes | 0-10 |
| `study_hours_per_day` | number | yes | 0-24 |
| `sleep_hours` | number | yes | 0-24 |
| `social_support` | number | yes | 0-10 |
| `financial_stress` | number | yes | 0-10 |
| `family_expectation` | number | yes | 0-10 |
| `physical_activity` | number | yes | 0-10 |

> **Note on training range:** While the API accepts `0–24` for `sleep_hours` and
> `study_hours_per_day`, the v1.0.0 training data is narrower (`sleep_hours`
> roughly `3–10`, `study_hours_per_day` roughly `0–14`), so predictions outside
> that range are less reliable. For `physical_activity` (a `0-10` activity score),
> the model's split thresholds only span about `0–7`, which is a known limitation
> to check against the training data.

Example:

```json
{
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
}
```

### Success response — `200 OK`

| Property | Type | Description |
|---|---|---|
| `risk_level` | string enum | `Low`, `Medium`, or `High` |
| `model_version` | string | Version from `models/model_metadata.json` |

```json
{
  "risk_level": "Medium",
  "model_version": "1.0.0"
}
```

The predicted class comes from the highest class probability. The model's real
class order is read from `model.classes_`; the metadata maps class IDs to
labels (`0 = Low`, `1 = Medium`, `2 = High`).

### Machine-readable schemas

- Request: [`../schemas/predict_request.schema.json`](../schemas/predict_request.schema.json)
- Response: [`../schemas/predict_response.schema.json`](../schemas/predict_response.schema.json)
- Errors: [`../schemas/error_response.schema.json`](../schemas/error_response.schema.json)

## `GET /health`

Returns `200` when the model is loaded and `503` when it is not.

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

| Property | Type | Description |
|---|---|---|
| `status` | `"ok"` or `"degraded"` | Service state |
| `service` | string | Service name |
| `version` | string | FastAPI service version |
| `model.loaded` | boolean | Whether artifacts are loaded |
| `model.family` | string or null | Model family |
| `model.version` | string or null | Model artifact version |
| `model.feature_count` | integer or null | Number of input features |
| `model.classes` | string[] | Ordered risk labels |

## Errors

### `422 Unprocessable Entity` — request validation failed

Returned for malformed JSON, missing fields, wrong types, unknown fields,
non-finite numbers, and range violations.

```json
{
  "error": "validation_error",
  "detail": "Request validation failed",
  "fields": [
    {
      "field": "stress_level",
      "message": "Input should be less than or equal to 10",
      "type": "less_than_equal"
    }
  ]
}
```

### `500 Internal Server Error` — inference failed

```json
{
  "error": "inference_error",
  "detail": "Prediction failed. Please retry or contact the ML service owner."
}
```

### `503 Service Unavailable` — artifacts not loaded

```json
{
  "error": "service_unavailable",
  "detail": "Model artifacts are not loaded"
}
```

Startup normally prevents this state: if the artifact is missing or invalid, the
process exits instead of serving traffic.

## ASP.NET Core client notes

The `MlClient` in this repository serializes with
`JsonNamingPolicy.SnakeCaseLower`, so its PascalCase request properties become
the exact `snake_case` names above. It deserializes the response into:

```csharp
public class MlPredictResponse
{
    public string RiskLevel { get; set; } = string.Empty;
    public string? ModelVersion { get; set; }
}
```

Compatibility rules:

- Send exactly the ten request properties.
- Send finite `double` values.
- Expect `risk_level` and `model_version` in the response.
- Treat `422` as a client bug (do not retry).
- Treat `500`/`503` as transient; the backend may retry or return
  `503 ml_service_unavailable`.

## Versioning

- `model_version` is the artifact version from
  `models/model_metadata.json`.
- `GET /health` also exposes the service version and model version separately.
- Retraining requires replacing the artifact and metadata, then restarting the
  service. The startup check prevents a model/metadata mismatch.
