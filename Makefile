.PHONY: build test lint run up down

build:
	go build -o bin/server ./cmd/server

test:
	go test -race ./...

lint:
	go vet ./...
	golangci-lint run

up:
	docker compose up --build

down:
	docker compose down
