# KISANAI auth module v2 — Postgres/SQLAlchemy version

This replaces the earlier SQLite-based auth module. Your real backend
uses PostgreSQL via SQLAlchemy (`database/database.py` exporting
`engine`, `Base`, `check_db_connection`), so this version stores users
in the same Postgres database as everything else — not a local SQLite
file, which would have been wiped on every Render redeploy/restart.

## Files
- `database/user_model.py` — SQLAlchemy `User` model (table: `users`)
- `models/user_schema.py` — Pydantic request/response schemas (unchanged from before)
- `api/auth.py` — `POST /auth/register`, `POST /auth/login`, using a per-request DB session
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

## Install steps

1. Copy these files into your real backend project, matching the folder
   structure:
   - `database/user_model.py`
   - `models/user_schema.py`
   - `api/auth.py`
   - replace `main.py` with the updated one above (or just add the two
     lines shown into your existing `main.py`)

2. Install dependencies:
   ```
   pip install "passlib[bcrypt]" email-validator
   ```
   Add both to `requirements.txt` too — Render builds from that file, so
   without this the deploy will fail on `ImportError` and Render will
   silently keep serving your last working (pre-auth) build.

3. Commit and push to whatever branch Render auto-deploys from:
   ```
   git add .
   git commit -m "Add farmer auth (register/login)"
   git push
   ```

4. Watch the deploy in the Render dashboard → **Logs** tab. Confirm it
   says the build/deploy succeeded, not failed.

5. Once deployed, verify at:
   ```
   https://kisanai-adno.onrender.com/docs
   ```
   `/auth/register` and `/auth/login` should now be listed. Try
   `POST /auth/register` directly from that Swagger page first — if it
   works there, the Flutter register screen will work as-is with no
   further changes needed.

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
