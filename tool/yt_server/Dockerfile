FROM python:3.12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir -U yt-dlp

WORKDIR /app
COPY tool/yt_download_server.py /app/yt_download_server.py

# Render injects $PORT (default 10000); Hugging Face Spaces expects 7860.
ENV PORT=7860
EXPOSE 7860

CMD ["python3", "/app/yt_download_server.py"]
