# File: tests/test_auth.py
# Purpose: Tests of the login. They need no database: every page must turn a visitor away
#          before it reaches any data.
#   python -m unittest tests.test_auth

import os
import re
import unittest
from unittest import mock

from werkzeug.security import generate_password_hash

PASSWORD = "a-made-up-test-password"
HASH = generate_password_hash(PASSWORD, method="scrypt")
ENV = {"APP_PASSWORD_HASH": HASH, "SECRET_KEY": "test-key", "PROXY_HOPS": ""}


class Login(unittest.TestCase):
    def setUp(self):
        patch = mock.patch.dict(os.environ, ENV)
        patch.start()
        self.addCleanup(patch.stop)
        from routes import auth, create_app
        auth._fails.clear()
        self.app = create_app()
        self.client = self.app.test_client()

    def token(self, client=None):
        with (client or self.client).session_transaction() as session:
            return session.setdefault("csrf", "test-token")

    def log_in(self, password=PASSWORD, client=None, **kw):
        client = client or self.client
        return client.post("/login", data={"password": password, "csrf": self.token(client)}, **kw)

    def test_every_route_is_closed_without_login(self):
        seen = 0
        for rule in self.app.url_map.iter_rules():
            if rule.endpoint in ("static", "auth.login"):
                continue
            url = re.sub(r"<(?:int:)?[^>]+>", lambda m: "1" if m.group(0).startswith("<int") else "x", rule.rule)
            for method in rule.methods - {"HEAD", "OPTIONS"}:
                r = self.client.open(url, method=method)
                self.assertEqual(r.status_code, 302, f"{method} {rule.rule} is open")
                self.assertIn("/login", r.location)
                htmx = self.client.open(url, method=method, headers={"HX-Request": "true"})
                self.assertEqual(htmx.status_code, 401, f"{method} {rule.rule} (htmx)")
                seen += 1
        self.assertGreater(seen, 15)

    def test_unknown_address_does_not_reveal_anything(self):
        self.assertEqual(self.client.get("/no-such-page").status_code, 302)

    def test_login_page_and_static_files_are_open(self):
        self.assertEqual(self.client.get("/login").status_code, 200)
        self.assertEqual(self.client.get("/static/css/app.css").status_code, 200)

    def test_wrong_password_is_refused_and_right_one_lets_in(self):
        self.assertEqual(self.log_in("wrong").status_code, 401)
        self.assertEqual(self.client.get("/no-such-page").status_code, 302)
        r = self.log_in()
        self.assertEqual(r.status_code, 302)
        self.assertEqual(self.client.get("/no-such-page").status_code, 404)    # past the login now

    def test_logout_closes_it_again(self):
        self.log_in()
        r = self.client.post("/logout", data={"csrf": self.token()})
        self.assertEqual(r.status_code, 302)
        self.assertEqual(self.client.get("/no-such-page").status_code, 302)

    def test_login_needs_the_form_token(self):
        self.assertEqual(self.client.post("/login", data={"password": PASSWORD}).status_code, 403)

    def test_next_only_goes_to_this_site(self):
        for bad in ("https://evil.example/x", "//evil.example/x", "/\\evil.example"):
            client = self.app.test_client()
            r = client.post("/login", data={"password": PASSWORD, "csrf": self.token(client), "next": bad})
            self.assertEqual(r.location, "/", bad)
        client = self.app.test_client()
        r = client.post("/login", data={"password": PASSWORD, "csrf": self.token(client), "next": "/fits/new"})
        self.assertEqual(r.location, "/fits/new")

    def test_repeated_wrong_passwords_lock_the_address_out(self):
        from routes import auth
        for _ in range(auth.MAX_FAILS):
            self.assertEqual(self.log_in("wrong").status_code, 401)
        self.assertEqual(self.log_in().status_code, 429)         # even the right password waits

    def test_session_cookie_is_http_only_and_lasts_long(self):
        cookie = self.log_in().headers["Set-Cookie"]
        self.assertIn("HttpOnly", cookie)
        self.assertIn("SameSite=Lax", cookie)
        self.assertIn("Expires=", cookie)
        self.assertNotIn("Secure", cookie)                      # plain http on the Mac

    def test_behind_nginx_cookie_is_secure_and_only_one_proxy_is_trusted(self):
        from routes import auth, create_app
        with mock.patch.dict(os.environ, {"PROXY_HOPS": "1"}):
            app = create_app()
        client, other = app.test_client(), app.test_client()
        r = self.log_in(client=client, headers={"X-Forwarded-For": "9.9.9.9, 5.5.5.5",
                                                "X-Forwarded-Proto": "https"})
        self.assertIn("Secure", r.headers["Set-Cookie"])
        self.log_in("wrong", client=other, headers={"X-Forwarded-For": "8.8.8.8, 5.5.5.5"})
        self.assertEqual(list(auth._fails), ["5.5.5.5"])        # the address Nginx saw, not the claimed one

    def test_no_password_hash_means_no_login(self):
        from routes import create_app
        with mock.patch.dict(os.environ, {"APP_PASSWORD_HASH": ""}):
            client = create_app().test_client()
            self.assertEqual(client.get("/no-such-page").status_code, 404)


class WsgiStart(unittest.TestCase):
    def run_wsgi(self, env):
        import importlib
        import sys
        sys.modules.pop("wsgi", None)
        keys = ("APP_PASSWORD_HASH", "SECRET_KEY", "DB_PASSWORD")
        base = {k: "" for k in keys}
        with mock.patch.dict(os.environ, {**base, **env}), \
             mock.patch("dotenv.load_dotenv", lambda *a, **k: None):
            try:
                importlib.import_module("wsgi")
            except SystemExit as stop:
                return str(stop)
            finally:
                sys.modules.pop("wsgi", None)

    def test_refuses_without_each_setting(self):
        full = {"APP_PASSWORD_HASH": HASH, "SECRET_KEY": "k", "DB_PASSWORD": "p"}
        for name in full:
            message = self.run_wsgi({k: v for k, v in full.items() if k != name})
            self.assertIn(name, message)
        self.assertIsNone(self.run_wsgi(full))


if __name__ == "__main__":
    unittest.main()
