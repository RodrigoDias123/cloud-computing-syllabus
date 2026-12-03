# Exercício 02: worker sem root.
# Build (da raiz): docker build -t worker:2.0 exercises/02-image-security/exercise/worker

FROM golang:1.26 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /worker ./cmd/worker

# Variante :nonroot da distroless, que já traz o utilizador 65532.
FROM gcr.io/distroless/static-debian13:nonroot
COPY --from=build /worker /worker
# Tarefa 1: UID numérico (distroless não tem `id`; prova com docker image inspect).
USER 65532
ENTRYPOINT ["/worker"]
