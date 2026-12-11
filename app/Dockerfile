FROM python:3.13-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 DADOS=/dados
WORKDIR /srv/app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY *.py ./
# argon2_params.json é gerado pelo benchmark (etapa 6)
COPY argon2_params.json ./
RUN useradd -r -u 10001 app && mkdir -p /dados && chown app /dados
USER app
EXPOSE 5000
# 2 workers: cada login usa até 192 MiB (Argon2id), então poucos workers bastam no lab
CMD ["gunicorn", "-b", "0.0.0.0:5000", "-w", "2", "--timeout", "30", "app:app"]
