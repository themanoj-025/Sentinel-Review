# ── Frontend build stage ───────────────────────────────────────────────
FROM node:26-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33 AS frontend

WORKDIR /build

COPY frontend/package.json frontend/package-lock.json* ./
# Build stage: install ALL deps (incl. devDependencies — esbuild/tailwind
# are required to build the static bundle). --only=production would skip
# them and fail with "esbuild binary not found for linux-x64".
RUN npm ci 2>/dev/null || npm install

COPY frontend/ ./
RUN npm run build

# ── Python runtime stage ───────────────────────────────────────────────
FROM python:3.15-slim@sha256:0f67aa500f18586fe4e9bb124c4431661e28e5254fddab76027fc8b8fc751b8a

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

# Install system deps. libzstd1 is listed explicitly so apt upgrades the copy
# inherited from the base image: python:3.15-slim ships 1.5.7+dfsg-1, which
# Trivy flags as CVE-2026-124851 (HIGH, fixed in 1.5.7+dfsg-1+deb13u1).
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc libpq-dev curl libzstd1 login.defs passwd && \
    rm -rf /var/lib/apt/lists/*

# Install Python deps
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy project
COPY backend/ /app/
COPY scripts/ /app/scripts/

# Copy compiled frontend assets (no Node.js runtime)
COPY --from=frontend /build/static/ /app/static/

# Collect static files
RUN python manage.py collectstatic --noinput 2>/dev/null || true

# Create non-root user
RUN addgroup --system app && adduser --system --ingroup app app \
    && chown -R app:app /app

USER app

EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

STOPSIGNAL SIGTERM
CMD ["gunicorn", "sentinel_review.wsgi:application", "--bind", "0.0.0.0:8000", "--workers", "4", "--threads", "2", "--timeout", "60"]
