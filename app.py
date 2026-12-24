# File: app.py
# Purpose: Start the Gurufit web app. Nothing else lives here.
#
#   source venv/bin/activate
#   python app.py           then open http://127.0.0.1:5050
#
# It listens on this computer only (127.0.0.1) because it shows riders' personal data.

import sys

from bikefit.db import check_connection
from routes import HOST, PORT, create_app


def main():
    problem = check_connection()
    if problem:
        sys.exit(problem)
    print(f"Gurufit is running. Open http://{HOST}:{PORT} in your browser (Ctrl+C to stop).")
    create_app().run(host=HOST, port=PORT, debug=False)


if __name__ == "__main__":
    main()
