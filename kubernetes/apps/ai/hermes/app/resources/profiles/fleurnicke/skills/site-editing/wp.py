#!/usr/bin/env python3
"""WordPress REST helper with an out-of-band approval gate for live writes.

Usage:
  wp.py <staging|live> <GET|POST|PUT|DELETE> <path> [json-file|-]
  wp.py <staging|live> upload <file>
  wp.py live-request "<summary>"      sends Fleur a one-time code on Telegram; prints only the change id
  wp.py live-approve <id> <code>      the code Fleur sent back; unlocks live writes for 15 minutes
Writes to live fail without an approval; the code is never printed here."""
import base64
import hashlib
import hmac
import json
import mimetypes
import os
import secrets
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

PROFILE = os.environ.get("FLEUR_PROFILE_DIR", "/opt/data/profiles/fleurnicke")
STATE = f"{PROFILE}/workspace/.approvals.json"
ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"


def load_env_file():
    values = {}
    try:
        with open(f"{PROFILE}/.env") as fh:
            for line in fh:
                if "=" in line and not line.startswith("#"):
                    key, _, value = line.rstrip("\n").partition("=")
                    values[key] = value
    except OSError:
        pass
    return values


ENVFILE = load_env_file()


def setting(name):
    return os.environ.get(name) or ENVFILE.get(name) or sys.exit(f"{name} is not set")


def read_state():
    try:
        with open(STATE) as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return {"requests": {}, "grant_until": 0}


def write_state(state):
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w") as fh:
        json.dump(state, fh)
    os.chmod(STATE, 0o600)


def digest(code, salt):
    return hashlib.scrypt(code.encode(), salt=salt, n=2**14, r=8, p=1).hex()


def telegram(text):
    token, chat = setting("TELEGRAM_BOT_TOKEN"), setting("TELEGRAM_HOME_CHANNEL")
    data = urllib.parse.urlencode({"chat_id": chat, "text": text}).encode()
    api = os.environ.get("TELEGRAM_API", "https://api.telegram.org")
    urllib.request.urlopen(f"{api}/bot{token}/sendMessage", data, timeout=30)


def live_request(summary):
    code = "".join(secrets.choice(ALPHABET) for _ in range(6))
    salt = secrets.token_bytes(16)
    change_id = secrets.token_hex(3)
    state = read_state()
    state["requests"][change_id] = {
        "salt": salt.hex(), "hash": digest(code, salt), "expires": time.time() + 3600, "tries": 0,
    }
    write_state(state)
    telegram(f"Wil je dit live zetten?\n{summary}\n\nTyp dit woord om het te publiceren: {code}\n(Doe niets als je het niet wilt.)")
    print(change_id)


def live_approve(change_id, code):
    state = read_state()
    req = state["requests"].get(change_id)
    code = code.upper().replace("PUBLICEER", "").replace(" ", "")
    if not req or time.time() > req["expires"] or req["tries"] >= 5:
        sys.exit("approval request unknown, expired or locked")
    req["tries"] += 1
    ok = hmac.compare_digest(digest(code, bytes.fromhex(req["salt"])), req["hash"])
    if ok:
        del state["requests"][change_id]
        state["grant_until"] = time.time() + 900
    write_state(state)
    if not ok:
        sys.exit("wrong code")
    print("approved for 15 minutes")


BASES = {"staging": os.environ.get("WP_STAGING_URL") or ENVFILE.get("WP_STAGING_URL"),
         "live": os.environ.get("WP_LIVE_URL") or ENVFILE.get("WP_LIVE_URL")}


def auth():
    pair = f"{setting('WP_USER')}:{setting('WP_APP_PASSWORD')}"
    return "Basic " + base64.b64encode(pair.encode()).decode()


def call(env, method, path, body=None, headers=None):
    if env == "live" and method != "GET" and read_state()["grant_until"] < time.time():
        sys.exit("live write blocked: no approval from Fleur (use live-request, then live-approve with her code)")
    req = urllib.request.Request(
        f"{BASES[env]}/wp-json{path}", data=body, method=method,
        headers={"Authorization": auth(), **(headers or {})},
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return resp.read().decode()
    except urllib.error.HTTPError as err:
        sys.exit(f"HTTP {err.code}: {err.read().decode()[:500]}")


if sys.argv[1] == "live-request":
    live_request(sys.argv[2])
elif sys.argv[1] == "live-approve":
    live_approve(sys.argv[2], sys.argv[3])
else:
    env, action = sys.argv[1], sys.argv[2]
    if env not in BASES:
        sys.exit("environment must be staging or live")
    if action == "upload":
        path = sys.argv[3]
        ctype = mimetypes.guess_type(path)[0] or "application/octet-stream"
        with open(path, "rb") as fh:
            data = fh.read()
        headers = {"Content-Type": ctype, "Content-Disposition": f'attachment; filename="{os.path.basename(path)}"'}
        out = json.loads(call(env, "POST", "/wp/v2/media", data, headers))
        print(json.dumps({"id": out["id"], "url": out["source_url"]}))
    else:
        body = None
        if len(sys.argv) > 4:
            body = (sys.stdin.read() if sys.argv[4] == "-" else open(sys.argv[4]).read()).encode()
        print(call(env, action.upper(), sys.argv[3], body, {"Content-Type": "application/json"}))
