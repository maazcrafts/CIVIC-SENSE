# API error response contract

All API errors use the same JSON envelope:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "One or more request fields are invalid.",
    "details": [
      {
        "field": "body.title",
        "message": "String should have at least 5 characters",
        "type": "string_too_short"
      }
    ],
    "request_id": "request-correlation-id"
  }
}
```

- `code` is a stable machine-readable identifier.
- `message` is safe to display or log.
- `details` is optional and contains field-level validation information when applicable.
- `request_id` correlates the response with server logs. The same value is returned in the `X-Request-ID` response header.
- Rejected input values, credentials, stack traces, SQL statements, and internal exception messages are not returned to clients.

## Error mapping

| HTTP status | Error code | Meaning |
|---|---|---|
| 400 | `BAD_REQUEST` | Request cannot be processed |
| 401 | `UNAUTHENTICATED` | Authentication is required or invalid |
| 403 | `FORBIDDEN` | Caller is not permitted to perform the action |
| 404 | `NOT_FOUND` / `COMPLAINT_NOT_FOUND` | Resource does not exist |
| 405 | `METHOD_NOT_ALLOWED` | HTTP method is unsupported |
| 409 | `RESOURCE_CONFLICT` | Database uniqueness or integrity conflict |
| 422 | `VALIDATION_ERROR` | Request validation failed |
| 429 | `RATE_LIMITED` | Request rate limit exceeded |
| 503 | `DATABASE_UNAVAILABLE` | Database is temporarily unavailable |
| 500 | `DATABASE_ERROR` | Database operation failed unexpectedly |
| 500 | `INTERNAL_SERVER_ERROR` | Unexpected server-side failure |

The handlers also preserve the original HTTP status and headers for framework-generated HTTP errors.

## Operational notes

- The server logs unexpected exceptions; clients receive only a generic safe message.
- Validation responses intentionally omit rejected values to reduce accidental exposure of personal data and credentials.
- Clients should retain the request ID when reporting a failure to support.
- These handlers standardize error responses; they do not replace authentication, authorization, rate limiting, database constraints, or input validation.
