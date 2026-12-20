# Resumable Upload Service

A Go service for uploading multi-gigabyte files over unreliable connections. Clients send a file in chunks; if the connection drops, they ask which chunks arrived and resume from there. Each chunk is checksummed, the file is streamed straight to S3-compatible object storage without being buffered in memory, and a `file.ready` event is published once the whole file is verified.

**Stack:** Go, standard library `net/http`, PostgreSQL 16 (pgx), MinIO / S3 (minio-go), golang-migrate, Docker Compose, GitHub Actions

> **Status:** week 1 of 4. The skeleton (server, health checks, schema, CI) is in place; the upload endpoints land next. See [docs/ROADMAP.md](docs/ROADMAP.md).

## How it will work

```mermaid
sequenceDiagram
    participant C as Client
    participant API as Upload service
    participant DB as PostgreSQL
    participant S3 as Object storage
    participant Q as Event bus

    C->>API: POST /uploads (name, size, sha256)
    API->>S3: start multipart upload
    API->>DB: insert upload_session
    API-->>C: upload id, chunk size
    loop each chunk (retry-safe)
        C->>API: PUT /uploads/{id}/chunks/{n}
        API->>S3: stream part, hash on the fly
        API->>DB: upsert upload_chunk (sha256, etag)
    end
    Note over C,API: connection drops? GET /uploads/{id} lists received chunks
    API->>S3: complete multipart upload
    API->>DB: status = completed, outbox row
    API->>Q: publish file.ready
```

## Design choices

- **Stream, never buffer.** A chunk goes from the request body to object storage through an `io.Reader` pipeline, hashed with SHA-256 on the way. Memory use stays flat whatever the file size.
- **Retries are safe.** `upload_chunk` is keyed by `(session_id, chunk_number)`, so resending a chunk after a timeout overwrites it instead of duplicating it.
- **The database is the source of truth for progress.** Resuming is a query, not guesswork, and the multipart part ETags needed to finish the upload are stored with each chunk.
- **Abandoned uploads expire.** Every session has an `expires_at`; a partial index keeps the cleanup query cheap.
- **Liveness and readiness are separate.** `/healthz` says the process is up; `/readyz` checks PostgreSQL and object storage, so an orchestrator only sends traffic when both answer.

## Running it

You need Docker. Go 1.26+ only if you want to run it outside Docker.

```bash
cp .env.example .env    # then change the passwords
docker compose up --build
```

Compose starts PostgreSQL, MinIO, runs the migrations, then starts the service on http://localhost:8080. The MinIO console is at http://localhost:9001.

```bash
curl localhost:8080/healthz   # {"status":"ok"}
curl localhost:8080/readyz    # {"checks":{"database":"ok","storage":"ok"}}
```

## Development

```bash
make test    # go test -race ./...
make lint    # go vet + golangci-lint
```

| Path | What's there |
| --- | --- |
| `cmd/server` | Entry point: config, wiring, graceful shutdown |
| `internal/config` | Environment-based configuration |
| `internal/httpapi` | Routes and handlers |
| `internal/database` | PostgreSQL pool |
| `internal/storage` | S3 / MinIO client |
| `migrations` | golang-migrate SQL files, each with a down migration |

## License

MIT
