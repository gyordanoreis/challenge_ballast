# Challenge Book — Library API

Rails **API-only** backend for a small library: **books**, **loans (borrowings)**, **librarians**, **members**, **sessions**, and **dashboards**.

**Docs discipline:** keep **`docs/API.md`** aligned with **`config/routes.rb`** and API controllers whenever routes or actions change. Update this **`docs/decisions.md`** file when you change an architectural or authorization decision recorded here.

---

## Quick links

- **[API usage (endpoints, auth, examples)](API.md)** — how to call the HTTP API.
- **[Local setup & entry points](../README.md)** — install, database, seeds, run server.
- **Loan duration:** set **`BORROWING_LOAN_PERIOD_DAYS`** (optional; default `14`) for new borrowings.
- **Run tests:** `bin/rspec`
- **Local CI script:** `bin/ci` (style, security scans, RSpec, seeds)

---

## Stack

| Choice | Rationale |
|--------|-----------|
| **Rails ~> 8.1**, **PostgreSQL** | Default Rails 8 API stack with a relational model for books, users, and loans. |
| **Pundit** | Explicit policy objects per resource (`BookPolicy`, `BorrowingPolicy`, etc.) instead of ad hoc `if` checks in controllers. |
| **`bcrypt` + `has_secure_password`** | Passwords stored as `password_digest`; |
| **Jbuilder** | JSON bodies are built in **`app/views/**/*.json.jbuilder`** (and shared partials under **`app/views/api/shared/`**) so response shapes stay in one place; controllers set instance variables and call **`render`** / **`render partial:`**. Empty responses still use **`head`**. |

---

## Authentication and identity

| Decision | Detail |
|----------|--------|
| **No browser cookies** | Sessions are **database-backed** (`Session` belongs to `User`). |
| **Bearer token** | After sign-in or member registration, the client receives an opaque **`token`** produced by **`SessionToken`** (Rails message verifier over the session id). Clients send `Authorization: Bearer <token>`. |
| **Polymorphic profile** | `User` belongs to **`profile`** (`Librarian` or **`Member`**). Role is reflected in JSON as `profile_type` / `profile_id` so clients can branch UI without extra round-trips. |
| **Rate limits** | Applied to sign-in, sign-out, and password-reset **request** actions to reduce brute-force noise. |
| **Password length** | **`User`** validates **`password`** minimum **8** characters (`allow_blank` so unchanged passwords on update are fine). Applies to registration, password reset, and the **`librarian:bootstrap_first`** rake task. |

Sign-in: `POST /api/session`. Sign-out: `DELETE /api/session` with the Bearer token.

---

## Who can do what (authorization)

| Area | Rule |
|------|------|
| **Books** | Librarians: create, read-for-edit (`GET /api/books/:id/edit`), update, destroy. **Any signed-in user**: **list** (`GET /api/books`) and **search** (`GET /api/books/search?q=…`) return **`{ "books": [...], "meta": { page, per_page, total_count, total_pages } }`** with optional **`page`** / **`per_page`** query params; **show** (`GET /api/books/:id`). |
| **Borrowings** | **Members** create loans (`POST /api/borrowings`). **Librarians** mark returns (`PATCH /api/borrowings/:id/mark_returned`). **Any signed-in user** may **list borrowings for a book** (`GET /api/books/:book_id/borrowings`) with the same **`meta`** pagination pattern; librarians see all loans for that book, members only their own. Optional **`scope`** (`active`, `overdue`, `due_today`) filters the list; implemented by **`BookBorrowingsIndexService`**. |
| **Librarian invites** | Only **librarians** may `POST /api/librarian_invites`. |

Forbidden actions return **403** with JSON `{ "error": "Forbidden" }` where applicable; missing/invalid session returns **401**.

---

## Borrowing model

| Decision | Detail |
|----------|--------|
| **Loan length** | **`BORROWING_LOAN_PERIOD_DAYS`** (default **14**): **calendar** days from the **date** of `borrowed_at` (in the app time zone) to the due **date**. **`due_date`** is always stored as **end of that due day** (`23:59:59.999…` in the zone via `end_of_day`), not “exactly N×24 hours after checkout,” so loans are not sensitive to the time of day the book was borrowed. Invalid or non-positive `BORROWING_LOAN_PERIOD_DAYS` falls back to **14**. |
| **Availability** | A member may borrow only if active loans for that book are **strictly less than** `Book#total_copies`. |
| **One active loan per member per book** | Enforced with a **partial unique index** on `(member_id, book_id)` where `returned_at` IS NULL. |
| **Return processing** | **`returned_at`** is set when a librarian marks the loan returned; **`librarian_id`** records which librarian processed the return. Already-returned loans are not updated again (**404** on mark-returned). |

---

## Onboarding:

| Decision | Detail |
|----------|--------|
| **Members self-register** | `POST /api/members/register` is **public**; creates `Member` + `User` and returns a **session token** immediately (same convenience as sign-in). |
| **Librarians are invited** | A signed-in librarian **`POST /api/librarian_invites`** with an email creates a new **`Librarian`** (with `invited_by`) + **`User`** with a **random password**, then sends **`PasswordsMailer`** so the invitee completes setup via the **password reset** flow (`PATCH /api/passwords/:token`). |
| **Duplicate emails** | Normalized (strip/downcase); registration and invites reject duplicates with **422** and a stable error message where specified in controllers. |

---

## Password reset

| Decision | Detail |
|----------|--------|
| **Request** | `POST /api/passwords` with `user[email]` — **always 202 Accepted** with an empty body, so the API does not confirm whether an email address exists. Avoids brute-force prying.  |
| **Deliver later** | Reset email is enqueued with **`deliver_later`**, async for better performance. |
| **Complete reset** | `PATCH /api/passwords/:token` with `user[password]` and `user[password_confirmation]`; on success, **all sessions for that user are destroyed** so old Bearer tokens stop working. |

---

## Dashboards (JSON)

| Audience | Route | Purpose |
|----------|-------|---------|
| **Librarian** | `GET /api/dashboard/librarian` | Totals: **`total_unique_books`** (distinct titles / `Book` count), **`total_books`** (sum of **`total_copies`**), count of **active** borrowings, loans **due today**, and **members with overdue** active loans. |
| **Member** | `GET /api/dashboard/member` | Active loans (**`borrowings`**), **`overdue_borrowings`**, and **`returned_borrowings`** (history, newest return first). Each row includes **`returned_at`** and **`is_overdue`**. |

“Due today” and “overdue” use server time and the `Borrowing` scopes (`due_today`, `overdue`, `active`).

---

## Books search

| Decision | Detail |
|----------|--------|
| **Implementation** | PostgreSQL **`ILIKE`** on title, author, and genre; blank query returns no rows. Uses sanitized method for security reasons. |
| **Response shape** | Search reuses the book **index** Jbuilder: **`books`** + **`meta`** pagination (same as **`GET /api/books`**). |

---

## Testing

| Decision | Detail |
|----------|--------|
| **RSpec** | The suite uses **RSpec** (`rspec-rails`). Request specs live under **`spec/requests/`**; model specs under **`spec/models/`**. |
| **Shared helpers** | **`spec/support/request_spec_helpers.rb`** provides **`bearer_headers_for`** for authenticated request examples. |
| **Time-sensitive behavior** | **`ActiveSupport::Testing::TimeHelpers`** (e.g. `travel_to`) for due dates and dashboards. |
| **Password reset mail** | Specs use **`ActiveJob::TestHelper`** + **`perform_enqueued_jobs`** because reset delivery is async. |

Run: **`bin/rspec`**. CI (`config/ci.rb` and GitHub Actions) runs **`bin/rspec`** after **`db:test:prepare`**.

---

## Generators

Rails generators are configured to use **RSpec** as the test framework (`config.application.config.generators`).

---

## Local setup (typical)

Prerequisites: **Ruby** (see **`.ruby-version`**), **PostgreSQL**, **Bundler**.

```bash
bundle install
bin/rails db:prepare
bin/rails db:seed   # development: Faker books + demo users/borrowings (see console output for emails / password)
bin/rails server
```

Use **`docs/API.md`** for HTTP paths, headers, and example payloads. After **`db:seed`** in **development**, sign in as **`seed-librarian-0@example.dev`** or **`seed-member-0@example.dev`** with password **`seed-demo!`** (see **`db/seeds.rb`** for the full list).

---

## Documentation split

| Document | Contents |
|----------|----------|
| **`README.md`** (this file) | Why the app is shaped this way: auth, roles, borrowing rules, onboarding, testing, CI. |
| **`docs/API.md`** | Operator-focused reference: every endpoint, status codes, and request/response shapes—must stay in sync with routes and public API behavior. |

---

## License / challenge context

This repository is structured as a **challenge** or exercise project. Adjust licensing or deployment notes here if you publish it.
