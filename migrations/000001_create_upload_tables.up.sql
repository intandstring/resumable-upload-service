-- An upload session is one file being sent in chunks.
CREATE TABLE upload_session (
    id               UUID PRIMARY KEY,
    file_name        TEXT        NOT NULL,
    content_type     TEXT        NOT NULL DEFAULT 'application/octet-stream',
    total_size       BIGINT      NOT NULL CHECK (total_size > 0),
    chunk_size       BIGINT      NOT NULL CHECK (chunk_size > 0),
    total_chunks     INTEGER     NOT NULL CHECK (total_chunks > 0),
    sha256           TEXT,                         -- expected whole-file checksum, if the client sent one
    object_key       TEXT        NOT NULL UNIQUE,  -- where the file lands in the bucket
    s3_upload_id     TEXT,                         -- the multipart upload id from object storage
    status           TEXT        NOT NULL DEFAULT 'in_progress'
                     CHECK (status IN ('in_progress', 'completed', 'failed', 'expired')),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at       TIMESTAMPTZ NOT NULL
);

-- Finds abandoned sessions for the cleanup job without scanning finished ones.
CREATE INDEX upload_session_expiry_idx ON upload_session (expires_at)
    WHERE status = 'in_progress';

-- One row per chunk received. The primary key makes a retried chunk an upsert, not a duplicate.
CREATE TABLE upload_chunk (
    session_id   UUID        NOT NULL REFERENCES upload_session (id) ON DELETE CASCADE,
    chunk_number INTEGER     NOT NULL CHECK (chunk_number >= 1),
    size         BIGINT      NOT NULL CHECK (size > 0),
    sha256       TEXT        NOT NULL,
    etag         TEXT        NOT NULL,  -- part ETag, needed to complete the multipart upload
    received_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (session_id, chunk_number)
);
