# Roadmap

Each item is meant to be one small commit or pull request. Once the repo is on GitHub, these become issues.

## Week 1: skeleton (done)

- [x] Server with `/healthz` and `/readyz`, graceful shutdown
- [x] Docker Compose: PostgreSQL, MinIO, migrations, app
- [x] Schema for `upload_session` and `upload_chunk`
- [x] CI: vet, golangci-lint, race tests, Docker build

## Week 2: chunked upload

- [ ] `POST /uploads` starts a session and returns an upload id and chunk size
- [ ] `PUT /uploads/{id}/chunks/{n}` streams the body to MinIO as a multipart part
- [ ] testcontainers-go integration test with a 200 MB generated file
- [ ] `GET /uploads/{id}` reports received chunks so a client can resume

## Week 3: reliability

- [ ] Per-chunk SHA-256 while streaming (`io.TeeReader`), retry-safe chunk PUT
- [ ] Complete the multipart upload and verify the whole-file checksum
- [ ] Background goroutine expiring abandoned sessions, stopped through `context`
- [ ] Test: cut the connection mid-upload, resume, confirm the file matches

## Week 4: events and polish

- [ ] Publish `file.ready` to NATS through a transactional outbox table
- [ ] Example consumer that logs the event
- [ ] curl walkthrough in the README
- [ ] Pin the repo and add it to the portfolio site

## Later

- Go CLI client that resumes uploads with parallel chunks
- OpenTelemetry traces
- Per-client rate limiting
- Azure Blob storage adapter beside MinIO
