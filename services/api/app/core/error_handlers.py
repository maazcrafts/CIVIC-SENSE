from __future__ import annotations

import logging
from typing import Any

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError, OperationalError, SQLAlchemyError
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.core.exceptions import APIError

logger = logging.getLogger("civic_sense.api")


def _request_id(request: Request) -> str | None:
    return getattr(request.state, "request_id", None)


def _error_response(
    request: Request,
    *,
    status_code: int,
    code: str,
    message: str,
    details: Any | None = None,
    headers: dict[str, str] | None = None,
) -> JSONResponse:
    error: dict[str, Any] = {"code": code, "message": message}
    if details is not None:
        error["details"] = details
    request_id = _request_id(request)
    if request_id:
        error["request_id"] = request_id

    response_headers = dict(headers or {})
    if request_id:
        response_headers["X-Request-ID"] = request_id

    return JSONResponse(
        status_code=status_code,
        content={"error": error},
        headers=response_headers,
    )


def register_exception_handlers(app: FastAPI) -> None:
    @app.exception_handler(APIError)
    async def handle_api_error(request: Request, exc: APIError) -> JSONResponse:
        return _error_response(
            request,
            status_code=exc.status_code,
            code=exc.code,
            message=exc.message,
            details=exc.details,
        )

    @app.exception_handler(StarletteHTTPException)
    async def handle_http_error(
        request: Request, exc: StarletteHTTPException
    ) -> JSONResponse:
        detail = exc.detail
        if isinstance(detail, dict):
            code = str(detail.get("code", "HTTP_ERROR"))
            message = str(detail.get("message", "The request could not be completed."))
            details = detail.get("details")
        else:
            code = {
                400: "BAD_REQUEST",
                401: "UNAUTHENTICATED",
                403: "FORBIDDEN",
                404: "NOT_FOUND",
                405: "METHOD_NOT_ALLOWED",
                409: "CONFLICT",
                422: "VALIDATION_ERROR",
                429: "RATE_LIMITED",
            }.get(exc.status_code, "HTTP_ERROR")
            message = str(detail) if isinstance(detail, str) else "The request could not be completed."
            details = None
        return _error_response(
            request,
            status_code=exc.status_code,
            code=code,
            message=message,
            details=details,
            headers=exc.headers,
        )

    @app.exception_handler(RequestValidationError)
    async def handle_validation_error(
        request: Request, exc: RequestValidationError
    ) -> JSONResponse:
        # Deliberately omit rejected input values to avoid echoing credentials or PII.
        details = [
            {
                "field": ".".join(str(part) for part in item.get("loc", ())),
                "message": item.get("msg", "Invalid value."),
                "type": item.get("type", "value_error"),
            }
            for item in exc.errors()
        ]
        return _error_response(
            request,
            status_code=422,
            code="VALIDATION_ERROR",
            message="One or more request fields are invalid.",
            details=details,
        )

    @app.exception_handler(IntegrityError)
    async def handle_integrity_error(
        request: Request, exc: IntegrityError
    ) -> JSONResponse:
        logger.warning("Database integrity constraint failed", exc_info=exc)
        return _error_response(
            request,
            status_code=409,
            code="RESOURCE_CONFLICT",
            message="The request conflicts with an existing record.",
        )

    @app.exception_handler(OperationalError)
    async def handle_database_unavailable(
        request: Request, exc: OperationalError
    ) -> JSONResponse:
        logger.exception("Database operation unavailable")
        return _error_response(
            request,
            status_code=503,
            code="DATABASE_UNAVAILABLE",
            message="The service is temporarily unable to access the database. Please try again.",
        )

    @app.exception_handler(SQLAlchemyError)
    async def handle_database_error(
        request: Request, exc: SQLAlchemyError
    ) -> JSONResponse:
        logger.exception("Unhandled database error")
        return _error_response(
            request,
            status_code=500,
            code="DATABASE_ERROR",
            message="A database operation could not be completed.",
        )

    @app.exception_handler(Exception)
    async def handle_unexpected_error(
        request: Request, exc: Exception
    ) -> JSONResponse:
        logger.exception("Unhandled application exception")
        return _error_response(
            request,
            status_code=500,
            code="INTERNAL_SERVER_ERROR",
            message="An unexpected error occurred. Please try again later.",
        )
