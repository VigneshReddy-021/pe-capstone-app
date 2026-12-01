# Stage 1: Builder
FROM python:3.12-slim AS builder

WORKDIR /build

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN python -m venv /opt/venv

ENV PATH="/opt/venv/bin:$PATH"

COPY app/requirements.txt .

RUN pip install --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt


# Stage 2: Runtime
FROM python:3.12-slim AS runtime

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH" \
    PORT=5000

RUN groupadd --gid 10001 appgroup && \
    useradd --uid 10001 \
            --gid appgroup \
            --shell /sbin/nologin \
            --create-home \
            appuser

COPY --from=builder /opt/venv /opt/venv

COPY --chown=appuser:appgroup app/ /app/

USER appuser

EXPOSE 5000

HEALTHCHECK --interval=15s \
            --timeout=3s \
            --start-period=5s \
            --retries=3 \
            CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/healthz')" || exit 1

CMD ["gunicorn", "--workers", "2", "--worker-tmp-dir", "/dev/shm", "--bind", "0.0.0.0:5000", "app:app"]
