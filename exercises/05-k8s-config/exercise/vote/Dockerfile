# Exercício 02: vote sem root e sem segredos.
# Build (da raiz): docker build -t vote:2.0 --build-arg APP_VERSION=2.0 exercises/02-image-security/exercise/vote

FROM python:3.14-slim

WORKDIR /app

# 1) Dependências primeiro: esta layer só é refeita quando requirements.txt muda.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Tarefa 1: utilizador sem privilégios, com UID/GID fixos.
RUN groupadd --gid 10001 app \
 && useradd --uid 10001 --gid 10001 --no-create-home --shell /usr/sbin/nologin app

# 2) Código depois, pertencente a root e só de leitura para o utilizador da app.
COPY vote/ ./vote/

ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

EXPOSE 8080

# Numérico (não "app"): o Kubernetes só valida runAsNonRoot com um UID numérico.
USER 10001

CMD ["uvicorn", "vote.main:app", "--host", "0.0.0.0", "--port", "8080"]
