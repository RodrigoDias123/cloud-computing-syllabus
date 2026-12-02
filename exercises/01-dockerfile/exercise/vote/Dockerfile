# Exercício 01, tarefa 1: Dockerfile do vote (Python / FastAPI), instalado com pip.
# Build (da raiz): docker build -t vote:1.0 --build-arg APP_VERSION=1.0 exercises/01-dockerfile/exercise/vote

FROM python:3.14-slim

WORKDIR /app

# 1) Dependências primeiro: esta layer só é refeita quando requirements.txt muda.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 2) Código depois: mudar vote/main.py só invalida a partir daqui.
COPY vote/ ./vote/

# Versão passada no build (--build-arg APP_VERSION=1.0), visível na página.
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

EXPOSE 8080

CMD ["uvicorn", "vote.main:app", "--host", "0.0.0.0", "--port", "8080"]
