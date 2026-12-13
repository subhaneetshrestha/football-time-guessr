# Production image for Koyeb (see docs/deploy-koyeb.md).
# Build context is apps/api: Koyeb's work directory is set to apps/api.
#   docker build -t ftg-api apps/api

# Keep in step with the go directive in go.mod.
FROM golang:1.27-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/api ./cmd/api

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/api /api
ENV PORT=8000
EXPOSE 8000
USER nonroot:nonroot
ENTRYPOINT ["/api"]
