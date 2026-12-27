# File: app.py
# Purpose: Start the Gurufit web app. Nothing else lives here.
#
#   source venv/bin/activate
#   python app.py           then open http://127.0.0.1:8050
#
# It listens on the local network (no login), so keep it to a network you trust.
# Debug mode stays off: Flask's debugger would let anyone on the network run code.
# The app does restart itself when a Python file changes (so it never runs old code).

import os
import sys

from bikefit.db import check_connection
from routes import HOST, PORT, create_app
from routes import auth
from routes.network import lan_address


def main():
    problem = check_connection()
    if problem:
        sys.exit(problem)
    if os.environ.get("WERKZEUG_RUN_MAIN") != "true":      # the reloader runs this twice: say it once
        print("Gurufit is running (Ctrl+C to stop). Open:")
        print(f"  on this Mac:      http://127.0.0.1:{PORT}")
        lan = lan_address()
        if lan:
            print(f"  on the same Wi-Fi: http://{lan}:{PORT}")
        if auth.enabled():
            print("Login is on (APP_PASSWORD_HASH is set in .env).")
        else:
            print("There is no login: anyone on this network can open it.")
    # use_reloader restarts the app when a Python file changes; it does not turn the debugger on.
    create_app().run(host=HOST, port=PORT, debug=False, use_reloader=True)


if __name__ == "__main__":
    main()
