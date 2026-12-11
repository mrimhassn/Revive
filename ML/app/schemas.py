"""Pydantic request and response schemas for the ReVive ML service.

The field names and order in ``PredictRequest`` are part of the contract with
the ASP.NET Core ML client. They must match ``feature_names`` in
``models/model_metadata.json`` exactly.
"""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

RiskLevel = Literal["Low", "Medium", "High"]


class PredictRequest(BaseModel):
    """The ten assessment features sent by the ASP.NET Core backend."""

    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    stress_level: float = Field(
        ...,
        ge=0,
        le=10,
        description="Self-reported stress level.",
        examples=[5.5],
    )
    anxiety_score: float = Field(
        ...,
        ge=0,
        le=10,
        description="Self-reported anxiety score.",
        examples=[5.0],
    )
    depression_score: float = Field(
        ...,
        ge=0,
        le=10,
        description="Self-reported depression score.",
        examples=[4.0],
    )
    exam_pressure: float = Field(
        ...,
        ge=0,
        le=10,
        description="Self-reported exam pressure.",
        examples=[6.0],
    )
    study_hours_per_day: float = Field(
        ...,
        ge=0,
        le=24,
        description="Average study hours per day.",
        examples=[6.0],
    )
    sleep_hours: float = Field(
        ...,
        ge=0,
        le=24,
        description="Average sleep hours per day.",
        examples=[6.0],
    )
    social_support: float = Field(
        ...,
        ge=0,
        le=10,
        description="Self-reported level of social support.",
        examples=[4.0],
    )
    financial_stress: float = Field(
        ...,
        ge=0,
        le=10,
        description="Self-reported financial stress.",
        examples=[5.0],
    )
    family_expectation: float = Field(
        ...,
        ge=0,
        le=10,
        description="Self-reported family expectation pressure.",
        examples=[6.0],
    )
    physical_activity: float = Field(
        ...,
        ge=0,
        le=10,
        description="Physical activity level (days per week).",
        examples=[2.0],
    )


class PredictResponse(BaseModel):
    """The minimal prediction contract used by the ASP.NET Core backend."""

    risk_level: RiskLevel = Field(
        ...,
        description="Predicted burnout risk level.",
        examples=["Medium"],
    )
    model_version: str = Field(
        ...,
        description="Version of the loaded model artifact.",
        examples=["1.0.0"],
    )


class ModelStatus(BaseModel):
    loaded: bool
    family: str | None = None
    version: str | None = None
    feature_count: int | None = None
    classes: list[RiskLevel] = Field(default_factory=list)


class HealthResponse(BaseModel):
    status: Literal["ok", "degraded"]
    service: str
    version: str
    model: ModelStatus
