# File: app.py
# Purpose: Start the Gurufit web app. Nothing else lives here.
#
#   source venv/bin/activate
#   python app.py           then open http://127.0.0.1:8050
#
# It listens on the local network (no login), so keep it to a network you trust.
# Debug mode stays off: Flask's debugger would let anyone on the network run code.

import sys

from bikefit.db import check_connection
from routes import HOST, PORT, create_app
from routes.network import lan_address


def main():
    problem = check_connection()
    if problem:
        sys.exit(problem)
    print("Gurufit is running (Ctrl+C to stop). Open:")
    print(f"  on this Mac:      http://127.0.0.1:{PORT}")
    lan = lan_address()
    if lan:
        print(f"  on the same Wi-Fi: http://{lan}:{PORT}")
    print("There is no login: anyone on this network can open it.")
    create_app().run(host=HOST, port=PORT, debug=False)


if __name__ == "__main__":
    main()
