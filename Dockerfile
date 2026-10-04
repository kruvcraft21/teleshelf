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

FROM python:3.12-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN groupadd --system app \
    && useradd --system --gid app --create-home app

COPY requirements.txt ./
RUN pip install \
    --no-cache-dir \
    --disable-pip-version-check \
    -r requirements.txt

COPY --chown=app:app . .
COPY --from=pdfjs --chown=app:app /pdfjs/ /app/static/pdfjs/
RUN chown -R app:app /app
USER app

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
