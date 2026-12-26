"""HTTP client for the Personal OS backend API.

The MCP server never touches the database directly; every tool call is
an authenticated API request carrying the caller's personal access
token, so owner isolation and scopes are enforced by the backend.
"""
import json
import urllib.error
import urllib.parse
import urllib.request


class ApiError(RuntimeError):
    def __init__(self, status, detail):
        super().__init__(f"Personal OS API error {status}: {detail}")
        self.status = status
        self.detail = detail


class PersonalOsClient:
    def __init__(self, base_url: str, token: str, timeout: float = 30.0):
        self.base_url = base_url.rstrip("/")
        self._token = token
        self.timeout = timeout

    def request(self, method, path, params=None, body=None):
        url = f"{self.base_url}/api/v1{path}"
        if params:
            clean = {k: v for k, v in params.items() if v is not None}
            if clean:
                url += "?" + urllib.parse.urlencode(clean, doseq=True)
        data = None
        headers = {
            "Authorization": f"Bearer {self._token}",
            "Accept": "application/json",
        }
        if body is not None:
            data = json.dumps(body).encode("utf-8")
            headers["Content-Type"] = "application/json"
        request = urllib.request.Request(url, data=data, headers=headers, method=method)
        try:
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                raw = response.read()
                if not raw:
                    return {"status": response.status}
                try:
                    return json.loads(raw)
                except ValueError:
                    return {"content_type": response.headers.get_content_type(),
                            "content": raw.decode("utf-8", "replace")}
        except urllib.error.HTTPError as error:
            raw = error.read().decode("utf-8", "replace")
            try:
                detail = json.loads(raw)
            except ValueError:
                detail = raw[:300]
            raise ApiError(error.code, detail) from None
        except (urllib.error.URLError, TimeoutError, OSError) as error:
            raise ApiError(0, f"backend unreachable: {error}") from None

    def get(self, path, params=None):
        return self.request("GET", path, params=params)

    def post(self, path, body=None):
        return self.request("POST", path, body=body or {})

    def patch(self, path, body):
        return self.request("PATCH", path, body=body)

    def put(self, path, body):
        return self.request("PUT", path, body=body)

    def delete(self, path):
        return self.request("DELETE", path)

    def get_raw(self, path, params=None):
        url = f"{self.base_url}/api/v1{path}"
        if params:
            clean = {k: v for k, v in params.items() if v is not None}
            if clean:
                url += "?" + urllib.parse.urlencode(clean, doseq=True)
        request = urllib.request.Request(
            url, headers={"Authorization": f"Bearer {self._token}"}, method="GET")
        try:
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                return response.read(), response.headers.get_content_type()
        except urllib.error.HTTPError as error:
            raise ApiError(error.code, error.read().decode("utf-8", "replace")[:300]) from None

    def post_multipart(self, path, fields, filename, content, content_type):
        import uuid as _uuid
        boundary = "----personal-os-" + _uuid.uuid4().hex
        parts = []
        for key, value in (fields or {}).items():
            if value is None:
                continue
            parts.append(
                f"--{boundary}\r\nContent-Disposition: form-data; "
                f'name="{key}"\r\n\r\n{value}\r\n'.encode())
        parts.append(
            f"--{boundary}\r\nContent-Disposition: form-data; "
            f'name="file"; filename="{filename}"\r\n'
            f"Content-Type: {content_type}\r\n\r\n".encode() + content + b"\r\n")
        parts.append(f"--{boundary}--\r\n".encode())
        request = urllib.request.Request(
            f"{self.base_url}/api/v1{path}", data=b"".join(parts), method="POST",
            headers={"Authorization": f"Bearer {self._token}",
                     "Content-Type": f"multipart/form-data; boundary={boundary}",
                     "Accept": "application/json"})
        try:
            with urllib.request.urlopen(request, timeout=self.timeout) as response:
                raw = response.read()
                return json.loads(raw) if raw else {"status": response.status}
        except urllib.error.HTTPError as error:
            raw = error.read().decode("utf-8", "replace")
            try:
                detail = json.loads(raw)
            except ValueError:
                detail = raw[:300]
            raise ApiError(error.code, detail) from None


def rows(payload):
    """Normalize DRF list/paginated payloads to a plain list."""
    if isinstance(payload, dict):
        for key in ("results", "items", "data"):
            if isinstance(payload.get(key), list):
                return payload[key]
        return [payload]
    return payload if isinstance(payload, list) else []
