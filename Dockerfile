FROM python:3.12-slim
WORKDIR /app
ENV HOST=0.0.0.0 PYTHONDONTWRITEBYTECODE=1
RUN apt-get update && apt-get install -y --no-install-recommends libgomp1 && rm -rf /var/lib/apt/lists/*
COPY requirements*.txt ./
RUN pip install --no-cache-dir -r requirements-vision.txt
COPY emotion/data/model.keras emotion/data/
COPY recommend/data/music_tag.csv recommend/data/
COPY recommend/data/demo recommend/data/demo
COPY recommend/web recommend/web
COPY recommend/server.py recommend/recommend.py recommend/vision.py recommend/
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 CMD ["python", "-c", "from urllib.request import urlopen; urlopen('http://127.0.0.1:8080/api/health', timeout=3).close()"]
CMD ["python","recommend/server.py"]
