package config

import (
	"strings"
	"testing"
	"time"
)

func env(m map[string]string) func(string) string {
	return func(k string) string { return m[k] }
}

func validEnv() map[string]string {
	return map[string]string{
		"DATABASE_URL":  "postgres://u:p@localhost:5432/uploads",
		"S3_ENDPOINT":   "localhost:9000",
		"S3_ACCESS_KEY": "minio",
		"S3_SECRET_KEY": "minio-secret",
	}
}

func TestLoadAppliesDefaults(t *testing.T) {
	cfg, err := load(env(validEnv()))
	if err != nil {
		t.Fatalf("load: %v", err)
	}
	if cfg.HTTPAddr != ":8080" {
		t.Errorf("HTTPAddr = %q, want :8080", cfg.HTTPAddr)
	}
	if cfg.ShutdownTimeout != 15*time.Second {
		t.Errorf("ShutdownTimeout = %v, want 15s", cfg.ShutdownTimeout)
	}
	if cfg.S3Bucket != "uploads" {
		t.Errorf("S3Bucket = %q, want uploads", cfg.S3Bucket)
	}
	if cfg.S3UseSSL {
		t.Error("S3UseSSL = true, want false")
	}
}

func TestLoadRequiresSettings(t *testing.T) {
	for _, name := range []string{"DATABASE_URL", "S3_ENDPOINT", "S3_ACCESS_KEY", "S3_SECRET_KEY"} {
		t.Run(name, func(t *testing.T) {
			e := validEnv()
			delete(e, name)
			_, err := load(env(e))
			if err == nil || !strings.Contains(err.Error(), name) {
				t.Fatalf("err = %v, want it to name %s", err, name)
			}
		})
	}
}

func TestLoadRejectsBadValues(t *testing.T) {
	for name, value := range map[string]string{"SHUTDOWN_TIMEOUT": "soon", "S3_USE_SSL": "maybe"} {
		t.Run(name, func(t *testing.T) {
			e := validEnv()
			e[name] = value
			if _, err := load(env(e)); err == nil {
				t.Fatalf("expected an error for %s=%q", name, value)
			}
		})
	}
}
