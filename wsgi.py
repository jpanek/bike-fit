# File: wsgi.py
# Purpose: Start file for gunicorn on a server:  gunicorn --bind <address>:<port> wsgi:app
#          It refuses to start unless the login password, the cookie key and the database
#          password are all set, so the app can never go online open by mistake.

import os

from dotenv import load_dotenv

load_dotenv()

REQUIRED = {
    "APP_PASSWORD_HASH": "run: python scripts/set_password.py",
    "SECRET_KEY": "run: python scripts/set_password.py --secret-key",
    "DB_PASSWORD": "set it in .env (it must match the database)",
}
missing = [f"  {name}: {hint}" for name, hint in REQUIRED.items() if not os.getenv(name)]
if missing:
    raise SystemExit("Refusing to start: not set in .env\n" + "\n".join(missing))

from routes import create_app  # noqa: E402  (after the check on purpose)

app = create_app()
