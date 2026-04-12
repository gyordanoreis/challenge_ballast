# Challenge Book — Library API

Rails **API-only** service for a small library: books, borrowings (loans), members, librarians, bearer-token sessions, and JSON dashboards.

## Documentation

| Document | Description |
|----------|-------------|
| **[docs/API.md](docs/API.md)** | HTTP reference: routes, auth, request/response shapes, status codes, examples. |
| **[docs/decisions.md](docs/decisions.md)** | Architecture and product decisions (auth, Pundit, borrowing rules, onboarding, testing). |

---

## Prerequisites

- **Ruby** — version in [`.ruby-version`](.ruby-version) (e.g. **3.4.9**). Use **rbenv**, **asdf**, **mise**, or your system Ruby manager.
- **PostgreSQL** — running locally and reachable with the credentials in [`config/database.yml`](config/database.yml) (defaults are suitable for Docker/dev containers; adjust `ENV` if needed).
- **Bundler** — `gem install bundler` if you do not have it.

---

## Development containers (optional)

This repo includes a **[Dev Container](https://containers.dev/)** configuration under [`.devcontainer/`](.devcontainer/) for **VS Code** or **Cursor** (and compatible tools).

| File | Role |
|------|------|
| [`.devcontainer/devcontainer.json`](.devcontainer/devcontainer.json) | Compose-based dev container: service **`rails-app`**, workspace mount, forwarded ports, env (e.g. **`DB_HOST=postgres`**). |
| [`.devcontainer/compose.yaml`](.devcontainer/compose.yaml) | **`rails-app`** (Ruby app image), **`postgres`** (**16.1**, user/password **`postgres`**), **`selenium/standalone-chromium`** (for stack parity; this API project does not require it for default specs). |
| [`.devcontainer/Dockerfile`](.devcontainer/Dockerfile) | Ruby image aligned with [`.ruby-version`](.ruby-version); **`BINDING=0.0.0.0`** so Rails is reachable from the host. |

**How to use it**

1. Install [Docker](https://docs.docker.com/get-docker/) (and, on Windows, [WSL 2](https://learn.microsoft.com/windows/wsl/) if you use that workflow).
2. Open the folder in **VS Code** or **Cursor**, run **“Dev Containers: Reopen in Container”** (or equivalent).
3. After the container is created, **`postCreateCommand`** runs **`BUNDLE_JOBS=1 bin/setup --skip-server`**, which installs gems and runs **`bin/rails db:prepare`** against the Compose **Postgres** service.

**Ports:** **3000** (Rails) and **5432** (Postgres) are forwarded to your machine by default (`forwardPorts` in `devcontainer.json`).

From there, use the same commands as below (**`db:seed`**, **`bin/rails server`**, **`bin/rspec`**, etc.) inside the integrated terminal.

---

## Local development setup

From the repository root (or from the dev container workspace):

```bash
bundle install
bin/rails db:prepare
```

Create the database (if needed), run migrations, and load the schema.

### Optional: sample data (development only)

```bash
bin/rails db:seed
```

Seeds add Faker-backed books (toward **100** titles), demo users (`seed-librarian-*@example.dev`, `seed-member-*@example.dev`), and sample borrowings. The seed task prints the shared demo password (see [`db/seeds.rb`](db/seeds.rb)).

### First librarian (no seed librarian yet)

If you need a librarian outside the seed emails:

```bash
FIRST_LIBRARIAN_EMAIL=you@example.com FIRST_LIBRARIAN_PASSWORD='your-password-here' bin/rails librarian:bootstrap_first
```

Password must be at least **8** characters.

### Run the API

```bash
bin/rails server
```

By default the app listens on **port 3000** (see Puma / `config/puma.rb`). Health check: **`GET /up`** (no `/api` prefix).

### Environment variables (common)

| Variable | Purpose |
|----------|---------|
| **`BORROWING_LOAN_PERIOD_DAYS`** | Loan length in calendar days (default **14**). |
| **`CORS_ORIGINS`** | Development: comma-separated allowed `Origin` values for browser clients; see [`config/initializers/cors.rb`](config/initializers/cors.rb). |

Details appear in [docs/API.md](docs/API.md) and [docs/decisions.md](docs/decisions.md).

---

## Tests and CI

```bash
bin/rspec
```

Project style and checks (see [`config/ci.rb`](config/ci.rb)):

```bash
bin/ci
```

---

## License / challenge context

This repository is structured as a challenge or exercise project. Adjust licensing or deployment notes as needed.
