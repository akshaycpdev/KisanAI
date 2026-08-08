# KISANAI auth module v2 — Postgres/SQLAlchemy version

This replaces the earlier SQLite-based auth module. Your real backend
uses PostgreSQL via SQLAlchemy (`database/database.py` exporting
`engine`, `Base`, `check_db_connection`), so this version stores users
in the same Postgres database as everything else — not a local SQLite
file, which would have been wiped on every Render redeploy/restart.

## Files
- `database/user_model.py` — SQLAlchemy `User` model (table: `users`), now also holding a hashed reset code + expiry for forgot-password
- `models/user_schema.py` — Pydantic request/response schemas
- `api/auth.py` — `POST /auth/register`, `POST /auth/login`, `POST /auth/forgot-password`, `POST /auth/reset-password`, using a per-request DB session
- `services/email_service.py` — SMTP sender used to email the reset code (see "Forgot password" below)
- `main.py` — your existing main.py with exactly two lines added:
  ```python
  from api.auth import router as auth_router
  ...
  app.include_router(auth_router)
  ```
  Diff against what you pasted: only those two lines changed, nothing else touched.

## ⚠️ One assumption to verify
`api/auth.py` imports `SessionLocal` from `database.database`:
```python
from database.database import SessionLocal
```
This assumes your `database/database.py` has the standard
`SessionLocal = sessionmaker(bind=engine)` alongside `engine`/`Base`/
`check_db_connection`. If it's exported under a different name, or you
use `Depends` on a differently-named session dependency elsewhere in
`database.crud`, send me `database/database.py` and I'll fix the one
import line.

## Forgot password

`POST /auth/forgot-password` takes `{ email }`, and if that email is
registered, generates a random 6-digit code, stores only its bcrypt hash
(with a 15-minute expiry) against the user, and emails the plaintext code
via `services/email_service.py`. It always returns the same generic
message either way, so the endpoint can't be used to check which emails
have accounts.

`POST /auth/reset-password` takes `{ email, code, new_password }`, checks
the code against the stored hash and expiry, and if valid, sets the new
password and clears the code so it can't be reused.

To actually send the email (rather than just log it), set these on Render
under your service's **Environment** tab:

| Env var         | Example                          |
|-----------------|-----------------------------------|
| `SMTP_HOST`     | `smtp.gmail.com`                  |
| `SMTP_PORT`     | `587`                             |
| `SMTP_USERNAME` | `yourapp@gmail.com`               |
| `SMTP_PASSWORD` | a 16-char Gmail **App Password**, not your normal password |
| `SMTP_FROM`     | `yourapp@gmail.com` (defaults to `SMTP_USERNAME`) |

Any SMTP-based provider works the same way (SendGrid, Mailgun, Postmark,
Amazon SES, etc.) — just point `SMTP_HOST`/`SMTP_PORT` at their relay and
use the credentials they give you. Until these are set, the backend logs
the email content instead of sending it, so the rest of the flow still
works in development.

## Install steps

1. Copy these files into your real backend project, matching the folder
   structure:
   - `database/user_model.py`
   - `models/user_schema.py`
   - `api/auth.py`
   - `services/email_service.py`
   - replace `main.py` with the updated one above (or just add the two
     lines shown into your existing `main.py`)

2. Install dependencies:
   ```
   pip install "passlib[bcrypt]" email-validator
   ```
   Add both to `requirements.txt` too — Render builds from that file, so
   without this the deploy will fail on `ImportError` and Render will
   silently keep serving your last working (pre-auth) build.
   (`services/email_service.py` only uses Python's built-in `smtplib` —
   no extra dependency needed for that part.)

3. Since `database/user_model.py` gained two new columns
   (`reset_code_hash`, `reset_code_expires_at`), if you already have a
   deployed `users` table from before this update, `create_all` will
   **not** retroactively add columns to an existing table — you'll need a
   migration (e.g. `ALTER TABLE users ADD COLUMN reset_code_hash VARCHAR,
   ADD COLUMN reset_code_expires_at TIMESTAMPTZ;`) or, if you don't have
   real users yet, just drop and let it recreate the table.

4. Set the `SMTP_*` environment variables from the table above on Render
   (skip this if you're fine with reset codes only showing up in logs for
   now).

5. Commit and push to whatever branch Render auto-deploys from:
   ```
   git add .
   git commit -m "Add forgot/reset password"
   git push
   ```

6. Watch the deploy in the Render dashboard → **Logs** tab. Confirm it
   says the build/deploy succeeded, not failed.

7. Once deployed, verify at:
   ```
   https://kisanai-adno.onrender.com/docs
   ```
   `/auth/register`, `/auth/login`, `/auth/forgot-password`, and
   `/auth/reset-password` should now be listed. Try `POST
   /auth/forgot-password` directly from that Swagger page first with
   your own email — if the code arrives (or shows up in the Render logs
   if SMTP isn't configured yet), the Flutter screens will work as-is.

## Why this table appears automatically
`Base.metadata.create_all(bind=engine)` already runs on every startup in
your `main.py`. Because `api/auth.py` imports `database.user_model`
(which defines `User(Base)`), and `main.py` imports `api.auth`, the
`users` table is registered on `Base` before `create_all` runs — so no
manual migration step is needed on a fresh deploy.

## Security notes (unchanged)
- Passwords are hashed with bcrypt before ever touching the database.
- Duplicate emails are rejected (400).
- Login returns the same generic error for "no such user" and "wrong
  password" so the endpoint can't be used to enumerate registered
  emails.
- No session token/JWT is issued yet — the Flutter app just remembers
  "logged in" locally after a successful call. Say the word if you want
  token-based auth added for protecting other routes later.
