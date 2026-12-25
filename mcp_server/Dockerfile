FROM python:3.12-slim
WORKDIR /srv
COPY mcp_server/pyproject.toml ./pyproject.toml
COPY mcp_server ./mcp_server
RUN pip install --no-cache-dir . && useradd --create-home appuser
USER appuser
ENV MCP_HOST=0.0.0.0 MCP_PORT=8765
EXPOSE 8765
HEALTHCHECK --interval=15s --timeout=5s --retries=5 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8765/healthz')"
CMD ["python", "-m", "mcp_server", "--http"]
