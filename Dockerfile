FROM alpine:3.22 AS pdfjs

ARG PDFJS_VERSION=6.1.200

RUN apk add --no-cache ca-certificates curl unzip \
    && curl -fL --retry 3 \
        "https://github.com/mozilla/pdf.js/releases/download/v${PDFJS_VERSION}/pdfjs-${PDFJS_VERSION}-dist.zip" \
        -o /tmp/pdfjs.zip \
    && mkdir /pdfjs \
    && unzip -q /tmp/pdfjs.zip -d /pdfjs \
    && test -f /pdfjs/web/viewer.html \
    && test -f /pdfjs/build/pdf.mjs

FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN groupadd --system app \
    && useradd --system --gid app --create-home app \
    && install -d -o app -g app /app

WORKDIR /app

COPY requirements.txt ./
RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential \
    && pip install \
    --no-cache-dir \
    --disable-pip-version-check \
    -r requirements.txt \
    && apt-get purge -y --auto-remove build-essential \
    && rm -rf /var/lib/apt/lists/*

COPY --chown=app:app . .
COPY --from=pdfjs --chown=app:app /pdfjs/ /app/static/pdfjs/
USER app

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
