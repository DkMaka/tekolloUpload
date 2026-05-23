FROM mcr.microsoft.com/playwright/python:v1.30.0-focal

WORKDIR /app

# --- SYSTEM DEPENDENCIES ---
# We must install the 'whois' tool at the Linux level for the age check to work.
RUN apt-get update && apt-get install -y \
    whois \
    && rm -rf /var/lib/apt/lists/*

COPY ./requirements.txt /app/requirements.txt

RUN pip install --no-cache-dir -r requirements.txt

COPY ./app /app/app

EXPOSE 8080

CMD ["gunicorn", "-k", "uvicorn.workers.UvicornWorker", "-w", "4", "-b", "0.0.0.0:8080", "app.main:app"]