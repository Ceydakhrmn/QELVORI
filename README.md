# QELVORI

AI-powered personal knowledge management platform that combines Markdown note-taking, contextual AI assistance, semantic retrieval, RAG and web research.

> Status: **Note Management.** The Notes CRUD API is implemented. Authentication, folders, tags, search and AI come in later phases.

## Tech stack (backend)

Java 25 · Spring Boot 4 · Spring Data JPA · PostgreSQL 17 · Flyway · Jakarta Validation · Maven · JUnit 5 + Testcontainers

## Local setup

```bash
cp .env.example .env            # optional, defaults work for local dev
docker compose up -d            # PostgreSQL 17 on localhost:5433
cd backend
./mvnw spring-boot:run          # API on http://localhost:8080
```

Health check: `curl http://localhost:8080/actuator/health`

### Environment variables

| Variable | Default |
|---|---|
| `DATABASE_URL` | `jdbc:postgresql://localhost:5433/qelvori` |
| `DATABASE_USERNAME` | `qelvori` |
| `DATABASE_PASSWORD` | `qelvori` |

## Notes API

| HTTP | Endpoint | Description | Success |
|---|---|---|---|
| POST | `/api/v1/notes` | Create a note | `201 Created` + `Location` |
| GET | `/api/v1/notes?page=0&size=20&sort=updatedAt,desc` | Paged list (max size 100) | `200 OK` |
| GET | `/api/v1/notes/{id}` | Note detail | `200 OK` |
| PUT | `/api/v1/notes/{id}` | Replace title and content | `200 OK` |
| DELETE | `/api/v1/notes/{id}` | Delete a note | `204 No Content` |

Sortable fields: `title`, `createdAt`, `updatedAt` (default `updatedAt,desc`).

Errors are returned as RFC 9457 Problem Details: `400` for validation errors, invalid UUIDs, malformed JSON or unknown sort fields; `404` for missing notes.

```bash
curl -X POST http://localhost:8080/api/v1/notes \
  -H 'Content-Type: application/json' \
  -d '{"title":"Redis","content":"# Redis\n\nIn-memory data store."}'

curl "http://localhost:8080/api/v1/notes?page=0&size=10&sort=title,asc"
curl http://localhost:8080/api/v1/notes/{id}

curl -X PUT http://localhost:8080/api/v1/notes/{id} \
  -H 'Content-Type: application/json' \
  -d '{"title":"Redis Cache","content":"Updated content"}'

curl -X DELETE http://localhost:8080/api/v1/notes/{id}
```

## Testing

```bash
cd backend
./mvnw clean test
```

Tests start a disposable **PostgreSQL 17 container via Testcontainers**, so they never touch your dev/prod database. A running Docker daemon is required.
