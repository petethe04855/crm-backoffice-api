# syntax=docker/dockerfile:1
# Build context must be the repository root so crm-core/ is available:
#   docker build -f backoffice-api/Dockerfile -t backoffice-api .

FROM golang:1.26-alpine AS builder
WORKDIR /src

COPY crm-core/go.mod crm-core/go.sum ./crm-core/
COPY backoffice-api/go.mod backoffice-api/go.sum ./backoffice-api/

WORKDIR /src/backoffice-api
RUN go mod download

WORKDIR /src
COPY crm-core/ ./crm-core/
COPY backoffice-api/ ./backoffice-api/

WORKDIR /src/backoffice-api
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -o /out/backoffice-api ./cmd/api

FROM alpine:3.21 AS runner
RUN apk add --no-cache ca-certificates tzdata \
    && addgroup -S app -g 1001 \
    && adduser -S app -u 1001 -G app

WORKDIR /app
COPY --from=builder --chown=app:app /out/backoffice-api ./backoffice-api
RUN mkdir -p /app/uploads && chown app:app /app/uploads

USER app
EXPOSE 8090
CMD ["./backoffice-api"]
