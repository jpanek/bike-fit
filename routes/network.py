# File: routes/network.py
# Purpose: Find this computer's address on the local network (the Wi-Fi one).

import socket


def lan_address():
    """This computer's address on the local network, or None if there isn't one."""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("10.255.255.255", 1))     # sends nothing; only picks the network interface
        return s.getsockname()[0]
    except OSError:
        return None
    finally:
        s.close()
