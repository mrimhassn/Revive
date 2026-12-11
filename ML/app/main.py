"""ReVive ML service.

Internal FastAPI service that loads the burnout classifier once at startup and
exposes it to the ASP.NET Core backend over HTTP.

The service is intentionally small: the backend owns users, assessments,
guidance, and alerts. This service only maps the 10 assessment features to a
risk level and returns the model version that produced it.
"""

from __future__ import annotations

import logging
import os
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request, Response
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.artifacts import (
    InferenceError,
    ModelArtifacts,
    load_artifacts,
    predict,
)
from app.config import LOG_LEVEL, SERVICE_NAME, SERVICE_VERSION
from app.schemas import HealthResponse, ModelStatus, PredictRequest, PredictResponse

logging.basicConfig(
    level=getattr(logging, LOG_LEVEL),
    format="%(asctime)s %(levelname)s %(name)s %(message)s",
)
logger = logging.getLogger("revive.ml_service")

PREDICTION_ERROR_DETAIL = (
    "Prediction failed. Please retry or contact the ML service owner."
)


class ServiceUnavailableError(RuntimeError):
    """Raised when model artifacts are not available."""


@asynccontextmanager
async def lifespan(app: FastAPI):
    artifacts = load_artifacts()
    app.state.artifacts = artifacts
    logger.info(
        "Loaded model version=%s family=%s features=%d artifact=%s",
        artifacts.model_version,
        artifacts.model_family,
        len(artifacts.feature_names),
        artifacts.artifact_name,
    )
    try:
        yield
    finally:
        app.state.artifacts = None


app = FastAPI(
    title="ReVive ML Service",
    description=(
        "Internal burnout risk prediction service. "
        "This service is called by the ASP.NET Core backend, not directly by clients."
    ),
    version=SERVICE_VERSION,
    lifespan=lifespan,
)


@app.exception_handler(RequestValidationError)
async def handle_request_validation_error(
    _request: Request,
    exc: RequestValidationError,
) -> JSONResponse:
    fields: list[dict[str, str]] = []
    for error in exc.errors():
        if error.get("type") == "json_invalid":
            fields.append(
                {
                    "field": "body",
                    "message": "Request body must be valid JSON",
                    "type": "json_invalid",
                }
            )
            continue

        location = [str(part) for part in error.get("loc", ())]
        if location and location[0] in {"body", "query", "path", "header", "cookie"}:
            location = location[1:]

        fields.append(
            {
                "field": ".".join(location) if location else "body",
                "message": error.get("msg", "Invalid value"),
                "type": error.get("type", "value_error"),
            }
        )

    return JSONResponse(
        status_code=422,
        content={
            "error": "validation_error",
            "detail": "Request validation failed",
            "fields": fields,
        },
    )


@app.exception_handler(InferenceError)
async def handle_inference_error(
    request: Request,
    exc: InferenceError,
) -> JSONResponse:
    logger.error(
        "Inference failed for %s %s",
        request.method,
        request.url.path,
        exc_info=(type(exc), exc, exc.__traceback__),
    )
    return JSONResponse(
        status_code=500,
        content={
            "error": "inference_error",
            "detail": PREDICTION_ERROR_DETAIL,
        },
    )


@app.exception_handler(ServiceUnavailableError)
async def handle_service_unavailable(
    request: Request,
    exc: ServiceUnavailableError,
) -> JSONResponse:
    logger.error(
        "Service unavailable for %s %s: %s",
        request.method,
        request.url.path,
        exc,
    )
    return JSONResponse(
        status_code=503,
        content={
            "error": "service_unavailable",
            "detail": "Model artifacts are not loaded",
        },
    )


@app.exception_handler(Exception)
async def handle_unexpected_error(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    logger.error(
        "Unhandled error for %s %s",
        request.method,
        request.url.path,
        exc_info=(type(exc), exc, exc.__traceback__),
    )
    return JSONResponse(
        status_code=500,
        content={
            "error": "inference_error",
            "detail": PREDICTION_ERROR_DETAIL,
        },
    )


@app.get("/health", response_model=HealthResponse, tags=["system"])
def health(response: Response) -> HealthResponse:
    artifacts: ModelArtifacts | None = getattr(app.state, "artifacts", None)
    if artifacts is None:
        response.status_code = 503
        return HealthResponse(
            status="degraded",
            service=SERVICE_NAME,
            version=SERVICE_VERSION,
            model=ModelStatus(loaded=False),
        )

    return HealthResponse(
        status="ok",
        service=SERVICE_NAME,
        version=SERVICE_VERSION,
        model=ModelStatus(
            loaded=True,
            family=artifacts.model_family,
            version=artifacts.model_version,
            feature_count=len(artifacts.feature_names),
            classes=[
                artifacts.class_mapping[str(int(class_id))]
                for class_id in artifacts.model.classes_
            ],
        ),
    )


@app.post(
    "/predict",
    response_model=PredictResponse,
    tags=["prediction"],
    responses={
        422: {"description": "Request validation failed"},
        500: {"description": "Inference failed"},
        503: {"description": "Model artifacts are not loaded"},
    },
)
def predict_endpoint(payload: PredictRequest) -> PredictResponse:
    artifacts: ModelArtifacts | None = getattr(app.state, "artifacts", None)
    if artifacts is None:
        raise ServiceUnavailableError("Model artifacts are not loaded")

    return predict(artifacts, payload)


def _env_int(name: str, default: int, minimum: int = 1) -> int:
    raw = os.getenv(name)
    if raw is None or not raw.strip():
        return default

    try:
        value = int(raw)
    except ValueError as exc:
        raise RuntimeError(f"{name} must be an integer, got {raw!r}") from exc

    if value < minimum:
        raise RuntimeError(f"{name} must be >= {minimum}, got {value}")

    return value


if __name__ == "__main__":
    import uvicorn

    host = os.getenv("HOST", "0.0.0.0") or "0.0.0.0"
    port = _env_int("PORT", 8000)
    uvicorn.run(app, host=host, port=port, log_level=LOG_LEVEL.lower())
