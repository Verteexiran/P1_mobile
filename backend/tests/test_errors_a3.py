"""Error envelope and X-Request-ID behavior (ADR-0001)."""

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.errors import register_exception_handlers
from app.core.middleware import REQUEST_ID_HEADER, RequestIdMiddleware
from app.main import app

client = TestClient(app)


def test_unknown_route_returns_standard_error_envelope():
    response = client.get("/api/v1/does-not-exist", headers={REQUEST_ID_HEADER: "rid-404"})
    assert response.status_code == 404
    error = response.json()["error"]
    assert error["code"] == "not_found"
    assert isinstance(error["message"], str) and error["message"]
    assert error["request_id"] == "rid-404"
    assert response.headers[REQUEST_ID_HEADER] == "rid-404"


def test_validation_error_carries_field_details():
    response = client.post("/api/v1/auth/signup", json={"email": "not-an-email"})
    assert response.status_code == 422
    error = response.json()["error"]
    assert error["code"] == "validation_error"
    assert error["message"] == "Request validation failed."
    assert error["request_id"] == response.headers[REQUEST_ID_HEADER]
    fields = {detail["field"] for detail in error["details"]}
    assert {"email", "password"} <= fields
    for detail in error["details"]:
        assert detail["message"]
        assert detail["type"]


def test_missing_authorization_header_returns_401_envelope():
    response = client.get("/api/v1/profile")
    assert response.status_code == 401
    error = response.json()["error"]
    assert error["code"] == "unauthorized"
    assert "Authorization" in error["message"]
    assert error["request_id"] == response.headers[REQUEST_ID_HEADER]


def test_invalid_bearer_token_returns_401_envelope():
    """A4 supersedes the A3 placeholder: forged tokens are rejected, not 501."""
    response = client.get("/api/v1/profile", headers={"Authorization": "Bearer dummy"})
    assert response.status_code == 401
    error = response.json()["error"]
    assert error["code"] == "unauthorized"
    assert "Invalid or expired" in error["message"]


def test_request_id_is_generated_when_client_sends_none():
    response = client.get("/api/v1/profile")
    generated = response.headers[REQUEST_ID_HEADER]
    assert generated and len(generated) == 32  # uuid4().hex
    assert response.json()["error"]["request_id"] == generated


def test_long_client_request_id_is_truncated():
    long_id = "x" * 300
    response = client.get("/api/v1/profile", headers={REQUEST_ID_HEADER: long_id})
    assert len(response.headers[REQUEST_ID_HEADER]) == 128


def test_success_responses_carry_request_id_header():
    response = client.get("/api/v1/health")
    assert response.status_code == 200
    assert response.headers[REQUEST_ID_HEADER]


def test_unhandled_exception_returns_internal_error_envelope():
    """The generic handler formats 500s with the same envelope (ADR-0001)."""
    demo = FastAPI()
    demo.add_middleware(RequestIdMiddleware)
    register_exception_handlers(demo)

    @demo.get("/boom")
    def boom() -> None:
        raise RuntimeError("kaboom")

    test_client = TestClient(demo, raise_server_exceptions=False)
    response = test_client.get("/boom", headers={REQUEST_ID_HEADER: "rid-500"})
    assert response.status_code == 500
    error = response.json()["error"]
    assert error["code"] == "internal_error"
    assert error["request_id"] == "rid-500"


def test_wrong_method_returns_405():
    response = client.post("/api/v1/health")
    assert response.status_code == 405
    error = response.json()["error"]
    assert error["code"] == "method_not_allowed"
    assert error["request_id"] == response.headers[REQUEST_ID_HEADER]


def test_error_envelope_schema_is_stable():
    """Top-level envelope always has exactly the error key."""
    for response in (
        client.get("/api/v1/missing"),
        client.get("/api/v1/profile"),
        client.post("/api/v1/auth/login", json={}),
    ):
        assert response.status_code >= 400
        payload = response.json()
        assert set(payload) == {"error"}
        assert {"code", "message", "request_id"} <= set(payload["error"])
