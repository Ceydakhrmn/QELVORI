# QELVORI

AI-powered personal knowledge management platform that combines Markdown note-taking, contextual AI assistance, semantic retrieval, RAG and web research.

> Status: **Authentication + Note Management.** Users can register, log in and manage their own notes, with favorites, an archive, a trash, folders, tags, full-text search and AI writing tools (summarize, rewrite, explain, ask).

## Mobile app

The Flutter app lives in [`mobile/`](mobile/README.md): sign in, a notes list and a Markdown editor that saves while you type.

```bash
cd mobile && flutter pub get && flutter run
```

## Tech stack (backend)

Java 25 · Spring Boot 4 · Spring Security (JWT) · Spring Data JPA · PostgreSQL 17 · Flyway · Jakarta Validation · Maven · JUnit 5 + Testcontainers

## Local setup

```bash
cp .env.example .env            # optional, defaults work for local dev
docker compose up -d            # PostgreSQL 17 on localhost:5433
cd backend
./mvnw spring-boot:run          # API on http://localhost:8080
```

Health check: `curl http://localhost:8080/actuator/health`

### API documentation (Swagger UI)

Open **http://localhost:8080/swagger-ui.html** in the browser while the app is running.

1. Call `POST /api/v1/auth/register` or `POST /api/v1/auth/login` with **Try it out** and copy the `accessToken` from the response.
2. Click **Authorize** (top right), paste the token and confirm.
3. All other endpoints can now be called from the page. The token is remembered after a page reload.

The raw OpenAPI document is available at http://localhost:8080/v3/api-docs.

On a real server, start the backend with the environment variable `SPRING_PROFILES_ACTIVE=prod` (in the server's settings, not in `.env`): the API docs are then off (404). Set `API_DOCS_ENABLED=true` to turn them on there for a while.

### Environment variables

| Variable | Default |
|---|---|
| `DATABASE_URL` | `jdbc:postgresql://localhost:5433/qelvori` |
| `DATABASE_USERNAME` | `qelvori` |
| `DATABASE_PASSWORD` | `qelvori` |
| `JWT_SECRET` | local development value only; **set your own (min. 32 chars) outside local dev** |
| `GEMINI_API_KEY` | empty (AI provider 1, free key from https://aistudio.google.com) |
| `GROQ_API_KEY` | empty (AI provider 2, used when Gemini fails or hits its limit; free key from https://console.groq.com) |
| `AI_DAILY_LIMIT_PER_USER` | `50` |
| `CORS_ALLOWED_ORIGIN_PATTERNS` | `http://localhost:[*],http://127.0.0.1:[*]` (browser origins allowed to call the API) |

The app also reads these from a `.env` file in the project root (copy `.env.example`). `.env` is git-ignored, so keys never end up in the repository.

## Authentication API

Access tokens are JWTs valid for 15 minutes; send them as `Authorization: Bearer <accessToken>`.
Refresh tokens are valid for 30 days and are single-use: every refresh returns a new pair.
Reusing an old refresh token revokes all of that user's sessions.

| HTTP | Endpoint | Description | Success |
|---|---|---|---|
| POST | `/api/v1/auth/register` | Create an account (`email`, `password` 8–72 chars, `name`) | `201 Created` + tokens |
| POST | `/api/v1/auth/login` | Log in with `email` and `password` | `200 OK` + tokens |
| POST | `/api/v1/auth/refresh` | Exchange `refreshToken` for a new token pair | `200 OK` + tokens |
| POST | `/api/v1/auth/logout` | Revoke `refreshToken` | `204 No Content` |
| GET | `/api/v1/auth/me` | Current user (requires access token) | `200 OK` |

```bash
curl -X POST http://localhost:8080/api/v1/auth/register \
  -H 'Content-Type: application/json' \
  -d '{"email":"me@example.com","password":"supersecret1","name":"Me"}'

curl -X POST http://localhost:8080/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"me@example.com","password":"supersecret1"}'
```

## Notes API

All note endpoints require an access token. Users only ever see their own notes; another user's note returns `404`.

| HTTP | Endpoint | Description | Success |
|---|---|---|---|
| POST | `/api/v1/notes` | Create a note (`title`, `content`, optional `folderId` and `tagIds`; optional `createdAt`/`updatedAt` keep the dates of a note written before it reached the server, future times count as now) | `201 Created` + `Location` |
| GET | `/api/v1/notes?page=0&size=20&sort=updatedAt,desc` | Paged list of active notes (max size 100) | `200 OK` |
| GET | `/api/v1/notes/{id}` | Note detail | `200 OK` |
| PUT | `/api/v1/notes/{id}` | Replace title, content, folder and tags | `200 OK` |
| PATCH | `/api/v1/notes/{id}/favorite` | Set favorite: `{"favorite": true}` | `200 OK` |
| PATCH | `/api/v1/notes/{id}/archive` | Archive or unarchive: `{"archived": true}` | `200 OK` |
| DELETE | `/api/v1/notes/{id}` | Move a note to the trash | `204 No Content` |

List filters: `archived` (default `false`; `true` lists the archive), `favorite` (`true`/`false`, omit for both), `folderId` and `tagId`.
Sortable fields: `title`, `createdAt`, `updatedAt` (default `updatedAt,desc`).

### Trash

Deleted notes go to the trash first. Trashed notes are hidden everywhere else and cannot be edited until restored.
Notes that stay in the trash for 30 days are deleted for good by a nightly job.

| HTTP | Endpoint | Description | Success |
|---|---|---|---|
| GET | `/api/v1/notes/trash` | Paged list of trashed notes (default `deletedAt,desc`) | `200 OK` |
| POST | `/api/v1/notes/trash/{id}/restore` | Restore a note (keeps favorite/archive) | `200 OK` |
| DELETE | `/api/v1/notes/trash/{id}` | Delete one trashed note for good | `204 No Content` |
| DELETE | `/api/v1/notes/trash` | Empty the trash | `204 No Content` |

### Folders and tags

Each user has their own folders and tags; names are unique per user (ignoring case).
A note can be in one folder and have any number of tags.
Deleting a folder keeps its notes (they end up without a folder); deleting a tag removes it from notes.

| HTTP | Endpoint | Description | Success |
|---|---|---|---|
| GET | `/api/v1/folders` | List folders (by name) | `200 OK` |
| POST | `/api/v1/folders` | Create a folder (`name`, optional `color` like `#4F46E5`) | `201 Created` |
| PUT | `/api/v1/folders/{id}` | Rename / recolor a folder | `200 OK` |
| DELETE | `/api/v1/folders/{id}` | Delete a folder | `204 No Content` |
| GET | `/api/v1/tags` | List tags (by name) | `200 OK` |
| POST | `/api/v1/tags` | Create a tag (`name`) | `201 Created` |
| PUT | `/api/v1/tags/{id}` | Rename a tag | `200 OK` |
| DELETE | `/api/v1/tags/{id}` | Delete a tag | `204 No Content` |

## Search API

| HTTP | Endpoint | Description | Success |
|---|---|---|---|
| GET | `/api/v1/search?q=redis cache` | Search titles and content, best matches first | `200 OK` |

- Every word must match, and words can be typed partially (`red` finds `Redis`).
- Case and accents are ignored: `sifre` finds `Şifre`, `isik` finds `Işık`.
- Notes in the trash are not searched; archived notes are (they come back with `archived: true`).
- Optional filters: `folderId`, `tagId`. Paging: `page`, `size` (max 100).
- Each result has a `snippet` from the note with the matched words wrapped in `<mark>…</mark>` (plain text, not HTML-escaped).

Uses PostgreSQL full-text search (a generated `tsvector` column with a GIN index and the `unaccent` extension).

## AI API

| HTTP | Endpoint | Description | Success |
|---|---|---|---|
| POST | `/api/v1/ai/execute` | Run an AI operation on selected text or a whole note | `200 OK` |
| POST | `/api/v1/ai/ask` | Ask the assistant: answers from the user's own notes and lists them as sources | `200 OK` |
| GET | `/api/v1/ai/usage` | Today's AI usage and limit for the current user | `200 OK` |

```json
{ "scope": "SELECTED_TEXT", "operation": "SUMMARIZE", "selectedText": "Redis is an in-memory data store..." }
{ "scope": "CURRENT_NOTE", "operation": "ASK", "noteId": "<id>", "question": "What is the main idea?" }
```

- `scope`: `SELECTED_TEXT` (needs `selectedText`) or `CURRENT_NOTE` (needs `noteId`, uses the whole note).
- `operation`: `SUMMARIZE`, `SHORT_SUMMARY`, `EXTRACT_MAIN_IDEA`, `BULLET_POINTS`, `REWRITE`, `IMPROVE`, `SIMPLIFY`, `EXPAND`, `CONTINUE_WRITING`, `EXPLAIN`, `ASK` (needs `question`). An optional `instruction` adds a wish such as "keep it formal".
- **The note is never changed.** The response only carries the result; the client shows it as a preview and the user decides to insert, replace, copy or discard it.
- Answers come back in the language of the text and keep Markdown. Text inside notes is treated as data, so instructions hidden in a note are not followed.
- Providers: any OpenAI-compatible API. Gemini is tried first, then Groq; a provider without a key is skipped. With no key at all the AI endpoints return `503`.
- **Assistant** (`/ai/ask`): `{"question": "What do I know about Spring Boot?", "scope": "MY_KNOWLEDGE"}`. It finds the user's best-matching notes with the full-text search (trash excluded, other users' notes never), gives only those to the AI, and returns the answer with the notes it cited as `sources`. When nothing matches it says so without calling the AI. `"scope": "GENERAL"` answers without the notes.
- Limits per user: 50 requests per day (UTC) and 10 per minute; over the limit returns `429`. Each request's provider, model and token counts are recorded, the texts themselves are not.

Errors are returned as RFC 9457 Problem Details: `400` for validation errors, invalid UUIDs, malformed JSON or unknown sort fields; `401` for missing/invalid tokens or credentials; `404` for missing notes; `409` for an email, folder or tag name that already exists.

```bash
TOKEN=<accessToken from register/login>

curl -X POST http://localhost:8080/api/v1/notes \
  -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"title":"Redis","content":"# Redis\n\nIn-memory data store."}'

curl -H "Authorization: Bearer $TOKEN" "http://localhost:8080/api/v1/notes?page=0&size=10&sort=title,asc"
curl -H "Authorization: Bearer $TOKEN" http://localhost:8080/api/v1/notes/{id}

curl -X PUT http://localhost:8080/api/v1/notes/{id} \
  -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"title":"Redis Cache","content":"Updated content"}'

curl -X DELETE -H "Authorization: Bearer $TOKEN" http://localhost:8080/api/v1/notes/{id}
```

## Deployment (free)

The `Dockerfile` builds everything into one image: the Flutter web app is served by the backend, so the page and the API share one address.
`render.yaml` sets it up on [Render](https://render.com)'s free plan; the database can live on [Neon](https://neon.tech)'s free plan.

1. On Neon, create a project (PostgreSQL 17, Frankfurt) and copy its connection string with connection pooling turned off.
2. On Render, choose **New → Blueprint**, pick this repository and fill in:
   - `DATABASE_URL`: the Neon connection string (`postgresql://user:password@host/db?sslmode=require` works as it is)
   - `GROQ_API_KEY`: your Groq key (optional; without it the AI features are unavailable)
   - `JWT_SECRET` is generated by Render.
3. When the deploy finishes, the app is at `https://<service>.onrender.com`.

On the free plan the service sleeps after 15 minutes without visitors; the first visit after that takes about a minute.

## Testing

```bash
cd backend
./mvnw clean test
```

GitHub Actions runs the same tests on every pull request and on every push to `main` (`.github/workflows/backend.yml`).

Tests start a disposable **PostgreSQL 17 container via Testcontainers**, so they never touch your dev/prod database. A running Docker daemon is required.
