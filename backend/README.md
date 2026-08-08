# KISANAI auth module (register / login)

Your uploaded `backend__1_.zip` only contained the `api/` and `services/`
folders — it was missing `main.py`, `database/`, `models/`, and
`requirements.txt` (the existing code even imports `from database.crud
import ...`, confirming those live elsewhere in your real project). So
this couldn't be wired directly into your live backend — instead it's a
drop-in module built to match the patterns already visible in your code
(FastAPI `APIRouter`s in `api/`, a `database` package for persistence).

## Files
- `database/auth_db.py` — SQLite table `users(id, name, email, phone, password_hash, created_at)`
- `models/user_schema.py` — Pydantic request/response models
- `api/auth.py` — `POST /auth/register`, `POST /auth/login`

## How to install into your real backend

1. Copy `database/auth_db.py`, `models/user_schema.py`, and `api/auth.py`
   into the matching folders of your actual backend project (the one that
   also has `database/crud.py`, `models/scheme_request.py`, `main.py`, etc).
   - If you already have a `database/db.py` with a shared `get_connection()`,
     merge the `CREATE TABLE users (...)` statement from `auth_db.py`'s
     `init_auth_db()` into your existing init function instead of keeping
     a second connection helper.
2. Install the two extra dependencies:
   ```
   pip install "passlib[bcrypt]" email-validator
   ```
   (add them to `requirements.txt` too)
3. In `main.py`, register the router next to your other routers:
   ```python
   from api import auth
   app.include_router(auth.router)
   ```
4. Restart the backend. Test with:
   ```
   curl -X POST http://127.0.0.1:8000/auth/register \
     -H "Content-Type: application/json" \
     -d '{"name":"Ravi Kumar","email":"ravi@example.com","phone":"9876543210","password":"secret123"}'

   curl -X POST http://127.0.0.1:8000/auth/login \
     -H "Content-Type: application/json" \
     -d '{"email":"ravi@example.com","password":"secret123"}'
   ```

## Security notes
- Passwords are hashed with **bcrypt** (via `passlib`) before hitting the
  database — the plaintext password is never stored or logged.
- Emails are stored lower-cased and are unique, so duplicate signups are
  rejected with a 400.
- Login returns the same "Invalid email or password" error whether the
  email doesn't exist or the password is wrong, so the endpoint can't be
  used to enumerate registered emails.
- This module returns the user's row on success but does **not** issue a
  session token/JWT — the Flutter app currently just remembers "logged
  in" locally (see `lib/services/auth_service.dart`). If you need the
  backend to authenticate later requests, add a token (e.g. `python-jose`
  JWT) issued at login and required on protected routes — happy to add
  that if you want it.
