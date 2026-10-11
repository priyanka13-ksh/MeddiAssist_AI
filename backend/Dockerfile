# Production Dockerfile for MediAssist AI / MedVision AI FastAPI Backend
FROM python:3.13-slim

# Prevent Python from writing .pyc files and enable unbuffered logging
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8000

WORKDIR /app

# Install system libraries needed by OpenCV and ReportLab
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 \
    libglib2.0-0 \
    libgomp1 \
    && rm -rf /var/lib/apt/lists/*

# Upgrade pip
RUN pip install --no-cache-dir --upgrade pip

# Install CPU-optimized PyTorch and Torchvision (saves ~2GB vs default CUDA wheels)
RUN pip install --no-cache-dir torch==2.13.0 torchvision==0.28.0 --index-url https://download.pytorch.org/whl/cpu

# Install remaining backend dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy source code, ML models, and data
COPY app/ ./app/
COPY models/ ./models/
COPY data/ ./data/

# Create runtime directories for uploads, heatmaps, and reports
RUN mkdir -p uploads heatmaps reports

EXPOSE 8000

# Start Uvicorn bound to dynamic PORT environment variable (supports Render/Railway/Heroku/Fly.io)
CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
