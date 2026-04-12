# Library API — usage guide

This application is a **JSON-only HTTP API** (Rails API mode). There is no HTML UI for library operations; clients must send and parse JSON (except the health check, which returns a plain body). Response bodies are rendered with **Jbuilder** templates under `app/views/api/` (shared fragments under `app/views/api/shared/`).

**Keeping this file accurate:** whenever you add, remove, or change an API route or controller action, update this document (and **`README.md`** if it records a product or authorization decision) in the same change.

**Base URL:** use your deployed host (e.g. `https://api.example.com`) or local server (`http://localhost:3000`). All API paths below are rooted at `/api` unless noted.

**Content type:** send JSON with:

```http
Content-Type: application/json
Accept: application/json
```

### Configuration (environment)

| Variable | Default | Meaning |
|----------|---------|---------|
| **`BORROWING_LOAN_PERIOD_DAYS`** | `14` | **Calendar** days from the **date** of **`borrowed_at`** (app zone) to the due **date**; **`due_date`** is set to **end of that due day** (not N×24h from checkout time). Must be a **positive integer**; otherwise the app uses **14**. |

### Local frontend (development only)

In **`RAILS_ENV=development`**, **rack-cors** allows browser `fetch` when the request **`Origin`** is allowed by **`config/initializers/cors.rb`**: either listed in **`CORS_ORIGINS`** (comma-separated exact origins), or—if that variable is unset—**`http`/`https`** origins whose host is **`localhost`**, **`127.0.0.1`**, **`::1`**, or a **private IPv4** address (typical Docker/LAN dev). Override with **`CORS_ORIGINS`** when you need a strict allowlist.

**Puma** listens on **`0.0.0.0`** in development so another **Docker** container can reach the API on the published port (e.g. map **`3000:3000`**). **Host** checks are disabled in development (`config.hosts = nil`) so `Host` headers like a Compose service name still work.

---

## Authentication

### Bearer session token

After **sign-in** or **member registration**, the API returns a **`token`** string. Send it on every authenticated request:

```http
Authorization: Bearer <token>
```

The token encodes a server-side **session** record. It is **not** a JWT; treat it as an opaque secret.

**Password rules:** new passwords (**member registration**, **password reset**, and similar flows) must be at least **8** characters. Sign-in accepts whatever was stored for the account.

### When authentication is required

Most `/api/*` routes require a valid Bearer token. Endpoints that allow anonymous access are called out below.

### Sign out

**`DELETE /api/session`** with the same Bearer token destroys that session. The token cannot be reused afterward.

### Rate limits

Sign-in, sign-out, and password **request** endpoints are rate-limited (see Rails `rate_limit` in the sessions and passwords controllers).

---

## Roles

Each user has a **`profile_type`** of either **`Librarian`** or **`Member`** (see sign-in response). Some endpoints are restricted by role.

| Capability | Librarian | Member |
|------------|-----------|--------|
| Books: list all (`GET /api/books`) | Yes | Yes |
| Books: show one (`GET /api/books/:id`) | Yes | Yes |
| Books: create, read-for-edit, update, delete | Yes | No |
| Books: search | Yes | Yes |
| Borrow a book | No | Yes |
| List borrowings for a book (`GET /api/books/:book_id/borrowings`) | All loans for that book | Own loans for that book only |
| Mark borrowing returned | Yes | No |
| Librarian dashboard | Yes | No |
| Member dashboard | No | Yes |
| Invite librarian | Yes | No |
| Member self-registration | N/A (public) | N/A |

---

## Errors

Common JSON shapes:

| HTTP | Meaning | Typical body |
|------|---------|----------------|
| **401** | Missing or invalid Bearer token | `{ "error": "Unauthorized" }` |
| **403** | Signed in but not allowed (Pundit) | `{ "error": "Forbidden" }` |
| **404** | Resource not found (or empty body for some `head` responses) | — |
| **422** | Validation or business rule failure | `{ "errors": ["…"] }` or `{ "error": "…" }` |

Some failure responses use an empty body with **403** or **404** only (check status code).

---

## Endpoints

### Health (no `/api` prefix)

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| **GET** | `/up` | None | Load balancer / liveness. **200** if the app is healthy. |

---

### Session (sign in / sign out)

#### Sign in

```http
POST /api/session
Content-Type: application/json

{
  "user": {
    "email": "reader@example.com",
    "password": "your-password"
  }
}
```

**Responses**

- **201 Created** — success:

```json
{
  "token": "<opaque-bearer-token>",
  "user": {
    "id": 1,
    "email": "reader@example.com",
    "profile_type": "Member",
    "profile_id": 5
  }
}
```

- **401 Unauthorized** — `{ "error": "Invalid email or password." }`

#### Sign out

```http
DELETE /api/session
Authorization: Bearer <token>
```

**Responses**

- **204 No Content** — session destroyed.
- **401 Unauthorized** — missing/invalid token.

---

### Member registration (public)

Creates a **Member** profile and a **User**, then returns the same shape as sign-in (including **`token`**).

```http
POST /api/members/register
Content-Type: application/json

{
  "user": {
    "email": "new@example.com",
    "password": "choose-a-password",
    "password_confirmation": "choose-a-password"
  }
}
```

**Responses**

- **201 Created** — `{ "token": "…", "user": { "id", "email", "profile_type": "Member", "profile_id" } }`
- **422 Unprocessable Entity** — e.g. email already taken: `{ "error": "An account with this email already exists." }`, or `{ "errors": ["…"] }` for validation failures.

---

### Password reset (public)

#### Request reset email

Does **not** reveal whether the email exists (always same status).

```http
POST /api/passwords
Content-Type: application/json

{
  "user": {
    "email": "user@example.com"
  }
}
```

**Responses**

- **202 Accepted** — empty body. If the user exists, a reset email is enqueued.

#### Complete reset (token from email)

The email instructs the user to send **PATCH** with JSON (not a browser form). The **`:token`** path segment is the signed token from the link.

```http
PATCH /api/passwords/<token>
Content-Type: application/json

{
  "user": {
    "password": "new-password",
    "password_confirmation": "new-password"
  }
}
```

**Responses**

- **204 No Content** — password updated; **all** of that user’s sessions are revoked.
- **422 Unprocessable Entity** — invalid/expired token: `{ "error": "Invalid or expired password reset token." }`, or `{ "errors": ["…"] }` if passwords invalid.

After a successful reset, sign in again with **`POST /api/session`** to obtain a new **`token`**.

---

### Librarian invite (librarian only)

Creates a new **Librarian** + **User** with a random password and sends a **password reset** email so the invitee can set their password.

```http
POST /api/librarian_invites
Authorization: Bearer <librarian-token>
Content-Type: application/json

{
  "librarian_invite": {
    "email": "colleague@example.com"
  }
}
```

**Responses**

- **201 Created** — e.g. `{ "librarian_id", "user_id", "email", "invited_by_id", "message": "Password reset email sent." }`
- **403 Forbidden** — not a librarian.
- **422 Unprocessable Entity** — blank or duplicate email: `{ "error": "Invalid or email already taken." }` (or `errors` from validation).

---

### Books

#### List all (any authenticated user)

Returns books in **id** order, paginated. Each element uses the **book list** JSON shape (same keys as **Search** below — no **`available_copies`**).

Optional query **`page`** (default **1**, minimum **1**) and **`per_page`** (default **25**, maximum **100**).

```http
GET /api/books?page=1&per_page=25
Authorization: Bearer <token>
```

**Responses**

- **200 OK** — JSON object with **`books`** (array of **book list** objects) and **`meta`** (`page`, `per_page`, `total_count`, `total_pages`). See **Search** for the per-book field list.
- **401** if not signed in.

#### Show one (any authenticated user)

Returns a single book. Includes **`available_copies`**: **`total_copies`** minus the number of **active** borrowings (`returned_at` is null), never below zero. **List**, **search**, **create**, **update**, and **read-for-edit** responses use the **book list** shape and omit **`available_copies`**.

```http
GET /api/books/:id
Authorization: Bearer <token>
```

**Responses**

- **200 OK** — JSON object, for example:

```json
{
  "id": 1,
  "title": "Structure and Interpretation",
  "author": "Abelson et al.",
  "genre": "Computer Science",
  "isbn": "978-0262010771",
  "total_copies": 2,
  "created_at": "2026-04-11T12:00:00.000Z",
  "updated_at": "2026-04-11T12:00:00.000Z",
  "available_copies": 2
}
```

- **401** if not signed in.
- **404** if no book with that id.

#### Create (librarian only)

```http
POST /api/books
Authorization: Bearer <librarian-token>
Content-Type: application/json

{
  "book": {
    "title": "…",
    "author": "…",
    "genre": "…",
    "isbn": "…",
    "total_copies": 3
  }
}
```

**Responses:** **201 Created** — body matches **book list** shape (no **`available_copies`**); **403**; **422** `{ "errors": ["…"] }`.

#### Read payload for editing (librarian only)

```http
GET /api/books/:id/edit
Authorization: Bearer <librarian-token>
```

**Responses**

- **200 OK** — **book list** shape (no **`available_copies`**), for example:

```json
{
  "id": 1,
  "title": "Structure and Interpretation",
  "author": "Abelson et al.",
  "genre": "Computer Science",
  "isbn": "978-0262010771",
  "total_copies": 2,
  "created_at": "2026-04-11T12:00:00.000Z",
  "updated_at": "2026-04-11T12:00:00.000Z"
}
```

- **403** — not a librarian.
- **404** if id missing.

#### Update (librarian only)

```http
PATCH /api/books/:id
Authorization: Bearer <librarian-token>
Content-Type: application/json

{
  "book": {
    "title": "…",
    "total_copies": 5
  }
}
```

**Responses:** **200 OK** — body matches **book list** shape (no **`available_copies`**); **403**; **422** `{ "errors": ["…"] }`.

#### Delete (librarian only)

```http
DELETE /api/books/:id
Authorization: Bearer <librarian-token>
```

**Responses:** **204**; **403**; may **422** / error if borrowings prevent delete (ActiveRecord restriction).

#### Search (any authenticated user)

Case-insensitive match on **title**, **author**, or **genre** (PostgreSQL `ILIKE`). Same response envelope as **List all**: a **`books`** array plus **`meta`**. Each hit uses the **book list** shape (no **`available_copies`**). Supports **`page`** and **`per_page`** like list.

```http
GET /api/books/search?q=science&page=1&per_page=25
Authorization: Bearer <token>
```

**Responses**

- **200 OK** — JSON object:

```json
{
  "books": [
    {
      "id": 1,
      "title": "…",
      "author": "…",
      "genre": "…",
      "isbn": "…",
      "total_copies": 2,
      "created_at": "2026-04-11T12:00:00.000Z",
      "updated_at": "2026-04-11T12:00:00.000Z"
    }
  ],
  "meta": {
    "page": 1,
    "per_page": 25,
    "total_count": 1,
    "total_pages": 1
  }
}
```

- **200 OK** — **`q`** missing, empty, or only whitespace: **`"books": []`** with matching **`meta`** (`total_count` **0**).
- **401** if not signed in.

---

### Borrowings

#### List borrowings for a book (any authenticated user)

Returns loans for the given **`book_id`**, paginated, as **`borrowings`** plus **`meta`**. **Librarians** see every borrowing for that book; **members** see only borrowings where they are the borrower. Each row includes **`member_email`**, **`borrowed_at`**, and **`due_date`** (plus **`id`** and **`book_id`**).

Optional query **`scope`** (exactly one of): **`active`**, **`overdue`**, or **`due_today`**, matching the `Borrowing` model scopes (`active` = not returned; **`overdue`** = active and past **`due_date`**; **`due_today`** = active with **`due_date`** on the server’s current calendar day in the app time zone). Omit **`scope`** to return all borrowings allowed for your role (no extra filter).

Optional **`page`** (default **1**) and **`per_page`** (default **25**, max **100**), same semantics as book list.

```http
GET /api/books/1/borrowings?page=1&per_page=25
Authorization: Bearer <token>

GET /api/books/1/borrowings?scope=overdue
Authorization: Bearer <token>
```

**Responses**

- **200 OK** — JSON object, e.g.:

```json
{
  "borrowings": [
    {
      "id": 10,
      "book_id": 1,
      "member_email": "reader@example.com",
      "borrowed_at": "2026-04-11T12:00:00.000Z",
      "due_date": "2026-04-25T12:00:00.000Z"
    }
  ],
  "meta": {
    "page": 1,
    "per_page": 25,
    "total_count": 1,
    "total_pages": 1
  }
}
```

- **401** if not signed in.
- **404** if **`book_id`** does not exist (empty body).
- **400 Bad Request** — unknown **`scope`**: `{ "error": "Invalid scope." }`.

#### Create loan (member only)

Checks out a copy for the **current member**. **`due_date`** defaults to **end of the calendar day** that is **`BORROWING_LOAN_PERIOD_DAYS`** (default **14**) **calendar days after** the **date** of **`borrowed_at`** in the server time zone (checkout time of day does not shift the due instant).

```http
POST /api/borrowings
Authorization: Bearer <member-token>
Content-Type: application/json

{
  "borrowing": {
    "book_id": 1
  }
}
```

**Responses**

- **201 Created** — borrowing JSON:

```json
{
  "id": 10,
  "book_id": 1,
  "member_id": 2,
  "librarian_id": null,
  "borrowed_at": "2026-04-11T12:00:00.000Z",
  "due_date": "2026-04-25T23:59:59.999Z",
  "returned_at": null,
  "created_at": "…",
  "updated_at": "…"
}
```

- **403** — not a member.
- **404** — unknown `book_id` (empty body).
- **422** — e.g. no copies left, or member already has an active loan for that book: `{ "errors": ["…"] }`.

#### Mark returned (librarian only)

Only **active** loans (`returned_at` null). Sets **`returned_at`** and records which librarian processed the return.

```http
PATCH /api/borrowings/:id/mark_returned
Authorization: Bearer <librarian-token>
```

**Responses**

- **200 OK** — borrowing JSON (with **`returned_at`** and **`librarian_id`** set).
- **403** — not a librarian.
- **404** — no active borrowing with that id (empty body).

---

### Dashboards

#### Librarian dashboard

```http
GET /api/dashboard/librarian
Authorization: Bearer <librarian-token>
```

**200 OK** — example shape. **`total_unique_books`** is the number of catalog rows (`Book` count). **`total_books`** is the sum of **`total_copies`** across all books (physical copies in the catalog).

```json
{
  "total_unique_books": 120,
  "total_books": 450,
  "total_borrowed_books": 15,
  "books_due_today": [
    {
      "borrowing_id": 1,
      "book_id": 2,
      "book_title": "…",
      "member_id": 3,
      "member_email": "member@example.com",
      "due_date": "2026-04-11T23:59:59.999Z"
    }
  ],
  "members_with_overdue_books": [
    {
      "member_id": 3,
      "member_email": "member@example.com",
      "overdue_count": 1,
      "overdue_borrowings": [
        {
          "borrowing_id": 1,
          "book_id": 2,
          "book_title": "…",
          "due_date": "2026-04-01T12:00:00.000Z"
        }
      ]
    }
  ]
}
```

**403** if the user is not a librarian.

#### Member dashboard

```http
GET /api/dashboard/member
Authorization: Bearer <member-token>
```

**200 OK:**

```json
{
  "borrowings": [
    {
      "borrowing_id": 1,
      "book_id": 2,
      "book_title": "…",
      "borrowed_at": "…",
      "due_date": "…",
      "returned_at": null,
      "is_overdue": false
    }
  ],
  "overdue_borrowings": [],
  "returned_borrowings": [
    {
      "borrowing_id": 2,
      "book_id": 3,
      "book_title": "…",
      "borrowed_at": "…",
      "due_date": "…",
      "returned_at": "2026-04-10T15:00:00.000Z",
      "is_overdue": false
    }
  ]
}
```

**`borrowings`:** active loans (`returned_at` null), ordered by **`due_date`**. Each row includes **`returned_at`** (always **`null`** here) and **`is_overdue`** (true when still out and **`due_date`** is before the current server time).

**`overdue_borrowings`:** subset of **`borrowings`** that are overdue.

**`returned_borrowings`:** past loans for this member (`returned_at` set), most recently returned first. **`is_overdue`** is always **`false`**.

**403** if not a member.

---

## Business rules (borrowings)

- **Active loan:** `returned_at` is null.
- **One active loan per member per book** (enforced in the database).
- **Availability:** a new loan is allowed only if active loans for that book are **strictly less than** **`total_copies`**.
- **Default loan length:** **`BORROWING_LOAN_PERIOD_DAYS`** **calendar** days (default **14**) from the borrow **date** to the due **date**, with **`due_date`** at **end of that due day**; unless you set dates explicitly when creating the record outside the normal API path.

---

## Example: curl

Replace host, emails, and tokens.

```bash
# Sign in
curl -sS -X POST http://localhost:3000/api/session \
  -H "Content-Type: application/json" \
  -d '{"user":{"email":"member@example.com","password":"my-secret"}}'

# Search (use token from previous response; body has "books" and "meta")
curl -sS "http://localhost:3000/api/books/search?q=fiction&page=1&per_page=25" \
  -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  -H "Accept: application/json"
```

---

## Running the test suite

Integration behavior is covered by **RSpec** request specs (`spec/requests/`). From the project root:

```bash
bin/rspec
```
