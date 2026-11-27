FROM python:3.11-slim
WORKDIR /app
COPY requirements.txt /app/requirements.txt

# Install build dependencies for cryptography + curl for healthcheck (keep curl)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    gcc \
    libffi-dev \
    libssl-dev \
    python3-dev \
    build-essential \
    curl \
    && pip install --no-cache-dir -r /app/requirements.txt \
    && apt-get purge -y --auto-remove \
    gcc \
    libffi-dev \
    libssl-dev \
    python3-dev \
    build-essential

COPY app.py /app/app.py
CMD ["python", "app.py"]
